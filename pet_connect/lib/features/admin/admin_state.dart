import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';

final allUsersProvider = StreamProvider.autoDispose<List<AppUser>>(
  (ref) => ref.watch(databaseServiceProvider).watchAllUsers(),
);

final allProvidersProvider = StreamProvider.autoDispose<List<ProviderProfile>>(
  (ref) => ref.watch(databaseServiceProvider).watchAllProviders(),
);

final allBookingsProvider = StreamProvider.autoDispose<List<Booking>>(
  (ref) => ref.watch(databaseServiceProvider).watchAllBookings(),
);
