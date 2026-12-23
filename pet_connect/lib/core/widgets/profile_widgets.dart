import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../models/app_user.dart';
import '../../services/providers.dart';
import '../../services/storage_service.dart';
import '../utils/validators.dart';
import 'app_text_field.dart';
import 'common.dart';
import 'initial_avatar.dart';
import 'primary_button.dart';

/// Settings-style row: icon, label, optional trailing widget.
class SettingsTile extends StatelessWidget {
  const SettingsTile({super.key, required this.icon, required this.label, this.onTap, this.trailing, this.color});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color ?? AppColors.primaryText, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: color ?? AppColors.text)),
            ),
            trailing ?? const Icon(PhosphorIconsRegular.caretRight, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// One card holding several [SettingsRow]s, split by hairlines.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              children[i],
            ],
          ],
        ),
      );
}

/// Row inside a [SettingsGroup].
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.icon, required this.label, this.onTap, this.trailing, this.color});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
            child: Row(
              children: [
                Icon(icon, color: color ?? AppColors.primaryText, size: 22),
                const SizedBox(width: Space.lg),
                Expanded(
                  child: Text(label,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: color ?? AppColors.text)),
                ),
                if (trailing != null)
                  trailing!
                else if (onTap != null)
                  const Icon(PhosphorIconsRegular.caretRight, size: 16, color: AppColors.textSubtle),
              ],
            ),
          ),
        ),
      );
}

/// Round avatar: photo if set, otherwise the first letter.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.size = 84});

  final AppUser user;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
      return CircleAvatar(radius: size / 2, backgroundImage: NetworkImage(user.photoUrl!));
    }
    return InitialAvatar(name: user.name, size: size, color: AppColors.lavender);
  }
}

/// Edit name, phone and photo of the logged-in user.
Future<void> showEditProfile(BuildContext context, AppUser user) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _EditProfileSheet(user: user),
    );

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.user});

  final AppUser user;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  PickedUpload? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Edit profile', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () async {
                final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 800);
                if (x == null) return;
                final bytes = await x.readAsBytes();
                setState(() => _photo = PickedUpload(bytes: bytes, name: x.name));
              },
              child: _photo != null
                  ? CircleAvatar(radius: 40, backgroundImage: MemoryImage(_photo!.bytes))
                  : Stack(
                      children: [
                        UserAvatar(user: widget.user, size: 80),
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 13,
                            backgroundColor: AppColors.primary,
                            child: Icon(PhosphorIconsRegular.camera, size: 13, color: AppColors.onPrimary),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Full name',
              hint: 'Your name',
              controller: _name,
              validator: (v) => Validators.required(v, 'Name'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Phone',
              hint: '01XXXXXXXXX',
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save',
              loading: _saving,
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final nav = Navigator.of(context);
                setState(() => _saving = true);
                final ok = await runWithSnack(ref, context, () async {
                  String? url;
                  if (_photo != null) {
                    url = await ref.read(storageServiceProvider).uploadMedia(_photo!, folder: 'avatar');
                  }
                  await ref.read(authServiceProvider).updateProfile(
                        name: _name.text,
                        phone: _phone.text,
                        photoUrl: url,
                      );
                }, success: 'Profile updated');
                if (mounted) setState(() => _saving = false);
                if (ok) nav.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirm, then sign out.
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Log out?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Log out')),
      ],
    ),
  );
  if (ok == true) await ref.read(authServiceProvider).signOut();
}

/// Privacy, terms and account deletion, for owners and providers.
class LegalAndAccountRows extends ConsumerWidget {
  const LegalAndAccountRows({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsGroup(
        children: [
          SettingsRow(
            icon: PhosphorIconsRegular.shieldCheck,
            label: 'Privacy policy',
            onTap: () => context.push(Routes.privacy),
          ),
          SettingsRow(
            icon: PhosphorIconsRegular.fileText,
            label: 'Terms of use',
            onTap: () => context.push(Routes.terms),
          ),
          SettingsRow(
            icon: PhosphorIconsRegular.userMinus,
            label: 'Delete my account',
            color: AppColors.danger,
            onTap: () => confirmDeleteAccount(context, ref),
          ),
        ],
      );
}

Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final sure = await showDialog<bool>(context: context, builder: (_) => const _DeleteAccountDialog());
  if (sure != true || !context.mounted) return;
  await runWithSnack(ref, context, () async {
    await ref.read(storageServiceProvider).deleteMyFiles();
    await ref.read(authServiceProvider).deleteAccount();
  }, success: 'Your account was deleted');
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _typed = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your profile, pets, bookings, messages, reviews, files and business are deleted for ever. '
                'This cannot be undone.'),
            const SizedBox(height: Space.lg),
            TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Type DELETE to confirm'),
              onChanged: (v) => setState(() => _typed = v.trim().toUpperCase() == 'DELETE'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep my account')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: _typed ? () => Navigator.pop(context, true) : null,
            child: const Text('Delete'),
          ),
        ],
      );
}
