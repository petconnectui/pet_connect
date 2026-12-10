import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/app_user.dart';
import '../../services/providers.dart';
import 'admin_state.dart';

/// Screen 28: Users (All / Owners / Providers / Blocked). Tap to block or unblock.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  int _tab = 0;
  String _search = '';

  String _roleLabel(UserRole? r) => switch (r) {
        UserRole.owner => 'Pet owner',
        UserRole.provider => 'Provider',
        UserRole.admin => 'Admin',
        null => 'No role yet',
      };

  Future<void> _manage(AppUser u) async {
    final me = ref.read(appUserProvider).valueOrNull;
    if (u.id == me?.id) return;
    final block = !u.isBlocked;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(block ? 'Block ${u.name}?' : 'Unblock ${u.name}?'),
        content: Text(block ? 'They will be signed out of the app.' : 'They can use the app again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(block ? 'Block' : 'Unblock')),
        ],
      ),
    );
    if (ok == true && mounted) {
      await runWithSnack(
        ref,
        context,
        () => ref.read(databaseServiceProvider).setUserStatus(u.id, block ? 'blocked' : 'active'),
        success: block ? '${u.name} blocked' : '${u.name} unblocked',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(appUserProvider).valueOrNull?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Users'), automaticallyImplyLeading: false),
      body: AsyncView(
        value: ref.watch(allUsersProvider),
        onRetry: () => ref.invalidate(allUsersProvider),
        builder: (all) {
          var list = switch (_tab) {
            1 => all.where((u) => u.role == UserRole.owner).toList(),
            2 => all.where((u) => u.role == UserRole.provider).toList(),
            3 => all.where((u) => u.isBlocked).toList(),
            _ => all,
          };
          final q = _search.toLowerCase();
          if (q.isNotEmpty) {
            list = list.where((u) => u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q)).toList();
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Search name or email',
                    prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass, size: 20),
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: PillTabs(
                  labels: ['All ${all.length}', 'Owners', 'Providers', 'Blocked'],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(
                        icon: PhosphorIconsRegular.users,
                        title: 'No users found',
                        message: 'Try another search or tab.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final u = list[i];
                          return AppCard(
                            onTap: u.id == myId ? null : () => _manage(u), // admins cannot block themselves
                            child: Row(
                              children: [
                                InitialAvatar(name: u.name.isEmpty ? u.email : u.name),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u.name.isEmpty ? u.email : u.name,
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                      if (u.name.isNotEmpty && u.email.isNotEmpty)
                                        Text(u.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                                      Text(
                                        '${_roleLabel(u.role)}${u.createdAt != null ? ' · joined ${Fmt.shortDate(u.createdAt!.toLocal())}' : ''}',
                                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                u.isBlocked ? StatusChip.danger('Blocked') : StatusChip.success('Active'),
                                if (u.id != myId) ...[
                                  const SizedBox(width: Space.xs),
                                  Icon(u.isBlocked ? PhosphorIconsRegular.lockOpen : PhosphorIconsRegular.prohibit,
                                      size: 18, color: AppColors.textMuted),
                                ],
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
    );
  }
}
