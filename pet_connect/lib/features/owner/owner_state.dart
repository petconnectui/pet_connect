import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/pet.dart';
import '../../models/pet_service.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

// ------------------------------------------------------------------ location

/// The phone's location, or null if permission was refused / GPS is off.
final myLocationProvider = FutureProvider<Position?>((ref) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return null;
    }
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
    );
  } catch (_) {
    return null;
  }
});

/// Distance in meters from the user to a provider, or null if unknown.
double? distanceTo(Position? me, ProviderProfile p) {
  if (me == null || !p.hasLocation) return null;
  return Geolocator.distanceBetween(me.latitude, me.longitude, p.lat, p.lng);
}

// ------------------------------------------------------------------ filters (screen 09)

class ProviderFilter {
  const ProviderFilter({
    this.category,
    this.maxKm = 25,
    this.minRating = 0,
    this.availableToday = false,
    this.search = '',
  });

  final String? category; // null = All
  final double maxKm;
  final double minRating;
  final bool availableToday;
  final String search;

  ProviderFilter copyWith({
    String? Function()? category,
    double? maxKm,
    double? minRating,
    bool? availableToday,
    String? search,
  }) =>
      ProviderFilter(
        category: category != null ? category() : this.category,
        maxKm: maxKm ?? this.maxKm,
        minRating: minRating ?? this.minRating,
        availableToday: availableToday ?? this.availableToday,
        search: search ?? this.search,
      );

  bool get isDefault =>
      category == null && maxKm >= 25 && minRating == 0 && !availableToday;

  List<ProviderProfile> apply(List<ProviderProfile> list, Position? me) {
    final q = search.trim().toLowerCase();
    return list.where((p) {
      if (category != null && p.category != category) return false;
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

/// Verified providers after search + filters.
final filteredProvidersProvider = Provider.autoDispose<AsyncValue<List<ProviderProfile>>>((ref) {
  final providers = ref.watch(verifiedProvidersProvider);
  final filter = ref.watch(providerFilterProvider);
  final me = ref.watch(myLocationProvider).valueOrNull;
  return providers.whenData((list) => filter.apply(list, me));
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
  });

  final ProviderProfile? provider;
  final PetService? service;
  final Pet? pet;
  final DateTime? date;
  final String? time;
  final String note;
  final String? createdBookingId; // set after Confirm, read by Success

  bool get readyForReview =>
      provider != null && service != null && pet != null && date != null && time != null;

  BookingDraft copyWith({
    ProviderProfile? provider,
    PetService? service,
    Pet? pet,
    DateTime? date,
    String? Function()? time,
    String? note,
    String? createdBookingId,
  }) =>
      BookingDraft(
        provider: provider ?? this.provider,
        service: service ?? this.service,
        pet: pet ?? this.pet,
        date: date ?? this.date,
        time: time != null ? time() : this.time,
        note: note ?? this.note,
        createdBookingId: createdBookingId ?? this.createdBookingId,
      );
}

final bookingDraftProvider = StateProvider<BookingDraft>((ref) => const BookingDraft());
