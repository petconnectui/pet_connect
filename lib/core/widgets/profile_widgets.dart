import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/colors.dart';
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
            Icon(icon, color: color ?? AppColors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w600, color: color ?? AppColors.text)),
            ),
            trailing ?? const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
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
    return InitialAvatar(name: user.name, size: size, color: AppColors.primary);
  }
}

/// Edit name, phone and photo of the logged-in user.
Future<void> showEditProfile(BuildContext context, AppUser user) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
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
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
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
                            backgroundColor: AppColors.accent,
                            child: Icon(Icons.camera_alt, size: 13, color: Colors.white),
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
