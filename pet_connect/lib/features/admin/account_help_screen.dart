import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/status_chip.dart';
import 'admin_state.dart';

/// Admin: people who forgot their email and asked for help.
/// Find them in the Users tab (search by name / phone), then call them.
class AccountHelpScreen extends ConsumerStatefulWidget {
  const AccountHelpScreen({super.key});

  @override
  ConsumerState<AccountHelpScreen> createState() => _AccountHelpScreenState();
}

class _AccountHelpScreenState extends ConsumerState<AccountHelpScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account help')),
      body: AsyncView(
        value: ref.watch(helpRequestsProvider),
        onRetry: () => ref.invalidate(helpRequestsProvider),
        builder: (all) {
          final list = all.where((r) => _tab == 0 ? r.open : !r.open).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              PillTabs(
                labels: ['Open (${all.where((r) => r.open).length})', 'Done'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                EmptyState(
                  icon: PhosphorIconsRegular.headset,
                  title: _tab == 0 ? 'No open requests' : 'Nothing here yet',
                  message: 'People who forget their email can ask for help from the login screen.',
                ),
              for (final r in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            ),
                            r.open ? StatusChip.warning('Open') : StatusChip.success('Done'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(r.phone, style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (r.message.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.message, style: const TextStyle(color: AppColors.textMuted)),
                        ],
                        if (r.createdAt != null) ...[
                          const SizedBox(height: 6),
                          Text(DateFormat('d MMM, h:mm a').format(r.createdAt!.toLocal()),
                              style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                              onPressed: () => launchUrl(Uri(scheme: 'tel', path: r.phone.replaceAll(' ', ''))),
                              icon: const Icon(PhosphorIconsRegular.phone, size: 18),
                              label: const Text('Call'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                                onPressed: () => runWithSnack(
                                  ref,
                                  context,
                                  () => setHelpRequestDone(r.id, r.open),
                                  success: r.open ? 'Marked as done' : 'Moved back to open',
                                ),
                                child: Text(r.open ? 'Mark done' : 'Reopen'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Tip: find the person in the Users tab by name, check it is really them on the phone, '
                'then tell them their email. They can use "Forgot password?" after that.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ],
          );
        },
      ),
    );
  }
}
