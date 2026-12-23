import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/utils/device_prefs.dart';
import '../../models/pet.dart';
import '../../models/pet_service.dart';
import '../../models/pet_type.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

// ------------------------------------------------------------------ location

/// Why there is no location, in words the user can act on.
enum LocationProblem {
  off('Location is off on this device. Turn it on to see how far each provider is.'),
  denied('Allow location to see where you are and how far each provider is.'),
  blocked('Location is blocked for Pet Connect. Allow it in your settings, then try again.'),
  unavailable('Could not find your location. Try again in a moment.');

  const LocationProblem(this.message);

  final String message;
}

/// Either a [position] or the [problem].
class LocationResult {
  const LocationResult.found(Position this.position) : problem = null;
  const LocationResult.failed(LocationProblem this.problem) : position = null;

  final Position? position;
  final LocationProblem? problem;
}

/// False until the user asks for places nearby, so no pop-up covers the home page.
final mayAskLocationProvider = StateProvider<bool>((ref) => false);

/// Reads the location, asking for permission first when that is allowed. Invalidate it to try again.
final locationProvider = FutureProvider<LocationResult>((ref) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return const LocationResult.failed(LocationProblem.off);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ref.read(mayAskLocationProvider)) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) return const LocationResult.failed(LocationProblem.denied);
    if (permission == LocationPermission.deniedForever) return const LocationResult.failed(LocationProblem.blocked);
    try {
      return LocationResult.found(await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      ));
    } catch (_) {
      // No fresh fix (indoors, weak signal): the last one is still useful. Not available on the web.
      final last = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      if (last != null) return LocationResult.found(last);
    }
  } catch (_) {}
  return const LocationResult.failed(LocationProblem.unavailable);
});

/// Just the location, or null when there is none.
final myLocationProvider =
    FutureProvider<Position?>((ref) async => (await ref.watch(locationProvider.future)).position);

/// Distance in meters from the user to a provider, or null if unknown.
double? distanceTo(Position? me, ProviderProfile p) {
  if (me == null || !p.hasLocation) return null;
  return Geolocator.distanceBetween(me.latitude, me.longitude, p.lat, p.lng);
}

/// Nearest first. Providers without a map location go last, in their old order.
List<ProviderProfile> nearestFirst(List<ProviderProfile> list, Position? me) {
  if (me == null) return list;
  final far = {for (final p in list) p.id: distanceTo(me, p)};
  return [
    ...list.where((p) => far[p.id] != null).toList()..sort((a, b) => far[a.id]!.compareTo(far[b.id]!)),
    ...list.where((p) => far[p.id] == null),
  ];
}

// ------------------------------------------------------------------ filters

class ProviderFilter {
  const ProviderFilter({
    this.category,
    this.maxKm = 25,
    this.minRating = 0,
    this.availableToday = false,
    this.favouritesOnly = false,
    this.petType,
    this.specialistsOnly = false,
    this.search = '',
  });

  final String? category; // null = All
  final double maxKm;
  final double minRating;
  final bool availableToday;
  final bool favouritesOnly;
  final PetType? petType; // null = any pet
  final bool specialistsOnly;
  final String search;

  ProviderFilter copyWith({
    String? Function()? category,
    double? maxKm,
    double? minRating,
    bool? availableToday,
    bool? favouritesOnly,
    PetType? Function()? petType,
    bool? specialistsOnly,
    String? search,
  }) =>
      ProviderFilter(
        category: category != null ? category() : this.category,
        maxKm: maxKm ?? this.maxKm,
        minRating: minRating ?? this.minRating,
        availableToday: availableToday ?? this.availableToday,
        favouritesOnly: favouritesOnly ?? this.favouritesOnly,
        petType: petType != null ? petType() : this.petType,
        specialistsOnly: specialistsOnly ?? this.specialistsOnly,
        search: search ?? this.search,
      );

  bool get isDefault =>
      category == null && petType == null && !specialistsOnly && maxKm >= 25 && minRating == 0 && !availableToday;

  /// True when [p] specialises in the chosen pet (or in any pet when none is chosen).
  bool isSpecialist(ProviderProfile p) =>
      petType == null ? p.specialistFor.isNotEmpty : p.specialistFor.contains(petType);

  List<ProviderProfile> apply(List<ProviderProfile> list, Position? me) {
    final q = search.trim().toLowerCase();
    return list.where((p) {
      if (category != null && p.category != category) return false;
      if (petType != null && !p.petTypes.contains(petType)) return false;
      if (specialistsOnly && !isSpecialist(p)) return false;
      if (p.rating < minRating) return false;
      if (availableToday && !p.acceptingBookings) return false;
      if (q.isNotEmpty &&
          !p.businessName.toLowerCase().contains(q) &&
          !p.description.toLowerCase().contains(q) &&
          !p.address.toLowerCase().contains(q)) {
        return false;
      }
      final d = distanceTo(me, p);
      if (d != null && maxKm < 25 && d / 1000 > maxKm) return false;
      return true;
    }).toList();
  }
}

final providerFilterProvider = StateProvider<ProviderFilter>((ref) => const ProviderFilter());

/// Verified providers after search + filters, nearest first when the location is known.
/// When a pet is chosen, its specialists come before the others.
final filteredProvidersProvider = Provider.autoDispose<AsyncValue<List<ProviderProfile>>>((ref) {
  final providers = ref.watch(verifiedProvidersProvider);
  final filter = ref.watch(providerFilterProvider);
  final favourites = filter.favouritesOnly ? ref.watch(favouritesProvider) : null;
  final me = ref.watch(myLocationProvider).valueOrNull;
  return providers.whenData((list) {
    final shown = filter.apply(list, me);
    final sorted =
        nearestFirst(favourites == null ? shown : shown.where((p) => favourites.contains(p.id)).toList(), me);
    if (filter.petType == null) return sorted;
    return [...sorted.where(filter.isSpecialist), ...sorted.where((p) => !filter.isSpecialist(p))];
  });
});

// ------------------------------------------------------------------ booking draft (11 -> 14)

class BookingDraft {
  const BookingDraft({
    this.provider,
    this.service,
    this.pet,
    this.date,
    this.time,
    this.note = '',
    this.createdBookingId,
    this.continueAfterSignIn = false,
  });

  final ProviderProfile? provider;
  final PetService? service;
  final Pet? pet;
  final DateTime? date;
  final String? time;
  final String note;
  final String? createdBookingId; // set after Confirm, read by Success

  /// A visitor chose a service and time, then went to create an account or log in.
  final bool continueAfterSignIn;

  bool get readyForReview => provider != null && service != null && pet != null && date != null && time != null;

  BookingDraft copyWith({
    ProviderProfile? provider,
    PetService? service,
    Pet? pet,
    DateTime? date,
    String? Function()? time,
    String? note,
    String? createdBookingId,
    bool? continueAfterSignIn,
  }) =>
      BookingDraft(
        provider: provider ?? this.provider,
        service: service ?? this.service,
        pet: pet ?? this.pet,
        date: date ?? this.date,
        time: time != null ? time() : this.time,
        note: note ?? this.note,
        createdBookingId: createdBookingId ?? this.createdBookingId,
        continueAfterSignIn: continueAfterSignIn ?? this.continueAfterSignIn,
      );
}

final bookingDraftProvider = StateProvider<BookingDraft>((ref) => const BookingDraft());
