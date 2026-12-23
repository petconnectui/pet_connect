import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/pet.dart';
import '../models/pet_service.dart';
import '../models/provider_profile.dart';
import 'auth_service.dart';
import 'database_service.dart';
import 'storage_service.dart';

// Riverpod providers. In a screen:
//   ref.read(databaseServiceProvider).addPet(...)   -> do something once
//   ref.watch(myPetsProvider)                       -> live data that rebuilds the UI

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final databaseServiceProvider = Provider<DatabaseService>((ref) => DatabaseService());
final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

/// The signed-in user's profile (null when signed out). The router listens to this.
final appUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authServiceProvider).watchAppUser(),
);

final signedInProvider = Provider<bool>((ref) => ref.watch(appUserProvider.select((u) => u.valueOrNull != null)));

// ---------------------------------------------------------------- owner

final verifiedProvidersProvider = StreamProvider.autoDispose<List<ProviderProfile>>(
  (ref) {
    ref.watch(signedInProvider); // visitors and members read different columns
    return ref.watch(databaseServiceProvider).watchVerifiedProviders();
  },
);

final providerByIdProvider = StreamProvider.autoDispose.family<ProviderProfile?, String>(
  (ref, id) {
    ref.watch(signedInProvider);
    return ref.watch(databaseServiceProvider).watchProvider(id);
  },
);

/// Active services of a provider, as owners see them.
final activeServicesProvider = StreamProvider.autoDispose.family<List<PetService>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchServices(providerId, activeOnly: true),
);

/// All services of a provider, including switched-off ones.
final allServicesProvider = StreamProvider.autoDispose.family<List<PetService>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchServices(providerId),
);

final myPetsProvider = StreamProvider.autoDispose<List<Pet>>(
  (ref) => ref.watch(signedInProvider) ? ref.watch(databaseServiceProvider).watchMyPets() : Stream.value(const []),
);

final myBookingsProvider = StreamProvider.autoDispose<List<Booking>>(
  (ref) => ref.watch(signedInProvider) ? ref.watch(databaseServiceProvider).watchMyBookings() : Stream.value(const []),
);

// ---------------------------------------------------------------- notifications (all roles)

final myNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final userId = ref.watch(appUserProvider.select((user) => user.valueOrNull?.id));
  if (userId == null) return Stream.value(const []);
  return ref.watch(databaseServiceProvider).watchMyNotifications();
});

final unreadCountProvider = Provider<int>(
  (ref) => (ref.watch(myNotificationsProvider).valueOrNull ?? const []).where((n) => !n.isRead).length,
);

// ---------------------------------------------------------------- provider

/// The logged-in provider's business (null until they register it).
final myProviderProvider = StreamProvider.autoDispose<ProviderProfile?>(
  (ref) => ref.watch(databaseServiceProvider).watchMyProvider(),
);

final providerBookingsProvider = StreamProvider.autoDispose.family<List<Booking>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchProviderBookings(providerId),
);
