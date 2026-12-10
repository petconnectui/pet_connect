import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';

class _Customer {
  _Customer(this.ownerId, this.name);

  final String ownerId;
  final String name;
  final Set<String> pets = {};
  int sessions = 0;
  int spent = 0;
  DateTime last = DateTime(2000);
}

/// Screen 22: Customers (built from this provider's bookings).
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  int _tab = 0;
  String _search = '';
  bool _searching = false;

  List<_Customer> _group(List<Booking> bookings) {
    final map = <String, _Customer>{};
    for (final b in bookings) {
      if (b.status == BookingStatus.cancelled || b.status == BookingStatus.declined) continue;
      final c = map.putIfAbsent(b.ownerId, () => _Customer(b.ownerId, b.ownerName));
      c.pets.add(b.petName);
      if (b.status == BookingStatus.completed) {
        c.sessions++;
        c.spent += b.price;
      }
      if (b.date.isAfter(c.last)) c.last = b.date;
    }
    return map.values.toList()..sort((a, b) => b.last.compareTo(a.last));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration:
                    const InputDecoration(hintText: 'Search customers', border: InputBorder.none, filled: false),
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
              )
            : const Text('Customers'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search customers',
            icon: Icon(_searching ? PhosphorIconsRegular.x : PhosphorIconsRegular.magnifyingGlass),
            onPressed: () => setState(() {
              _searching = !_searching;
              _search = '';
            }),
          ),
        ],
      ),
      body: ProviderGate(
        builder: (p) => AsyncView(
          value: ref.watch(providerBookingsProvider(p.id)),
          onRetry: () => ref.invalidate(providerBookingsProvider(p.id)),
          builder: (bookings) {
            final all = _group(bookings);
            final monthAgo = DateTime.now().subtract(const Duration(days: 30));
            var list = switch (_tab) {
              1 => all.where((c) => c.sessions >= 3).toList(),
              2 => all.where((c) => c.last.isAfter(monthAgo)).toList(),
              _ => all,
            };
            if (_search.isNotEmpty) {
              list = list
                  .where((c) =>
                      c.name.toLowerCase().contains(_search) ||
                      c.pets.any((pet) => pet.toLowerCase().contains(_search)))
                  .toList();
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: PillTabs(
                    labels: ['All ${all.length}', 'Regular', 'Recent'],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? EmptyState(
                          icon: PhosphorIconsRegular.users,
                          title: all.isEmpty ? 'No customers yet' : 'No customers here',
                          message: all.isEmpty
                              ? 'People who book with you show up here.'
                              : _tab == 1 && _search.isEmpty
                                  ? 'Regulars have three or more completed visits.'
                                  : 'Try another search or tab.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final c = list[i];
                            return AppCard(
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      InitialAvatar(name: c.name),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                            Text(c.pets.join(', '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text('${c.sessions} completed ${c.sessions == 1 ? 'visit' : 'visits'}',
                                            style: const TextStyle(fontSize: 13)),
                                      ),
                                      Text('${Fmt.tk(c.spent)} spent',
                                          style: const TextStyle(fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
