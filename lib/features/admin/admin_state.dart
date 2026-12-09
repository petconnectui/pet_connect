import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

/// "Forgot email" requests from people who can't find their account.
class HelpRequest {
  const HelpRequest({
    required this.id,
    required this.name,
    required this.phone,
    required this.message,
    required this.open,
    this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String message;
  final bool open;
  final DateTime? createdAt;

  factory HelpRequest.fromMap(Map<String, dynamic> m) => HelpRequest(
        id: m['id'] as String,
        name: (m['name'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        message: (m['message'] as String?) ?? '',
        open: m['status'] != 'done',
        createdAt: DateTime.tryParse((m['created_at'] as String?) ?? ''),
      );
}

final helpRequestsProvider = StreamProvider.autoDispose<List<HelpRequest>>(
  (ref) => Supabase.instance.client
      .from('account_help_requests')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(HelpRequest.fromMap).toList()),
);

Future<void> setHelpRequestDone(String id, bool done) => Supabase.instance.client
    .from('account_help_requests')
    .update({'status': done ? 'done' : 'open'}).eq('id', id);
