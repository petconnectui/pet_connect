import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/device_prefs.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/pet_type_widgets.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/profile_widgets.dart';
import '../../models/booking.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'branding_editor.dart';
import 'provider_gate.dart';

class ProviderOwnProfileScreen extends ConsumerStatefulWidget {
  const ProviderOwnProfileScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProviderOwnProfileScreen> createState() => _ProviderOwnProfileScreenState();
}

class _ProviderOwnProfileScreenState extends ConsumerState<ProviderOwnProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Business'), automaticallyImplyLeading: false),
      body: ProviderGate(
        builder: (p) {
          final bookings = ref.watch(providerBookingsProvider(p.id)).valueOrNull ?? const <Booking>[];
          final completed = bookings.where((b) => b.status == BookingStatus.completed).length;
          final answered =
              bookings.where((b) => b.status != BookingStatus.pending && b.status != BookingStatus.cancelled);
          final accepted =
              answered.where((b) => b.status != BookingStatus.declined && b.status != BookingStatus.expired).length;
          final response = answered.isEmpty ? '–' : '${(accepted * 100 / answered.length).round()}%';

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SizedBox(
                height: 210,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CoverBanner(url: p.bannerUrl, height: 160, radius: Radii.lg, category: p.category),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: EditBubble(
                        icon: PhosphorIconsRegular.paintBrush,
                        label: 'Customize look',
                        onTap: () => showBrandingEditor(context, p),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Center(
                        child: LogoBadge(
                          url: p.avatarUrl,
                          name: p.businessName,
                          size: 96,
                          color: AppColors.category(p.category).fg,
                          onEdit: () => showBrandingEditor(context, p),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(p.businessName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              ),
              Center(
                child: Text(
                  switch (p.verified) {
                    VerificationStatus.verified => 'Verified provider',
                    VerificationStatus.pending => 'Waiting for verification',
                    VerificationStatus.suspended => 'Suspended',
                  },
                  style: TextStyle(
                      color: p.isVerified ? AppColors.success : AppColors.warning, fontWeight: FontWeight.w700),
                ),
              ),
              if (p.gallery.isNotEmpty) ...[
                const SectionHeader(title: 'Your photos'),
                GalleryStrip(urls: p.gallery, size: 96),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: StatTile(value: '$completed', label: 'Completed')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: response, label: 'Accepted')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: p.rating > 0 ? p.rating.toStringAsFixed(1) : '–', label: 'Rating')),
                ],
              ),
              const SectionHeader(title: 'Business information'),
              AppCard(
                child: Column(
                  children: [
                    _InfoLine(icon: PhosphorIconsRegular.deviceMobile, text: p.phone),
                    _InfoLine(icon: PhosphorIconsRegular.envelopeSimple, text: p.email),
                    _InfoLine(icon: PhosphorIconsRegular.mapPin, text: p.address),
                    _InfoLine(icon: PhosphorIconsRegular.clock, text: p.hours),
                  ],
                ),
              ),
              const SectionHeader(title: 'Map location'),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (p.hasLocation)
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.lg)),
                        child: MapPreview(point: p.point, category: p.category, onTap: () => _setLocation(p)),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(Space.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            p.hasLocation
                                ? 'Pet owners see this pin and get directions to it.'
                                : 'Pet owners cannot see you on the map yet. Add your location so they can find you.',
                            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                          ),
                          const SizedBox(height: Space.md),
                          PrimaryButton(
                            label: p.hasLocation ? 'Change location' : 'Add location',
                            icon: PhosphorIconsRegular.mapPin,
                            secondary: p.hasLocation,
                            onPressed: () => _setLocation(p),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Edit business profile', secondary: true, onPressed: () => _edit(p)),
              const SizedBox(height: 16),
              const LegalAndAccountRows(),
              const SizedBox(height: 16),
              SettingsGroup(children: [
                SettingsRow(
                  icon: PhosphorIconsRegular.bell,
                  label: 'Notifications',
                  trailing: Switch(
                    value: ref.watch(alertsEnabledProvider),
                    onChanged: (v) => ref.read(alertsEnabledProvider.notifier).set(v),
                  ),
                ),
                SettingsRow(
                  icon: PhosphorIconsRegular.signOut,
                  label: 'Log out',
                  color: AppColors.danger,
                  trailing: const SizedBox.shrink(),
                  onTap: () => confirmLogout(context, ref),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }

  Future<void> _setLocation(ProviderProfile p) async {
    final point = await pickLocation(context, initial: p.hasLocation ? p.point : null);
    if (point == null || !mounted) return;
    await runWithSnack(
      ref,
      context,
      () => ref.read(databaseServiceProvider).updateProvider(p.id, {'lat': point.latitude, 'lng': point.longitude}),
      success: 'Location saved',
    );
  }

  void _edit(ProviderProfile p) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
        builder: (_) => _EditBusinessSheet(provider: p),
      );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryText),
            const SizedBox(width: 12),
            Expanded(child: Text(text.isEmpty ? '-' : text)),
          ],
        ),
      );
}

class _EditBusinessSheet extends ConsumerStatefulWidget {
  const _EditBusinessSheet({required this.provider});

  final ProviderProfile provider;

  @override
  ConsumerState<_EditBusinessSheet> createState() => _EditBusinessSheetState();
}

class _EditBusinessSheetState extends ConsumerState<_EditBusinessSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.provider.businessName);
  late final _phone = TextEditingController(text: widget.provider.phone);
  late final _email = TextEditingController(text: widget.provider.email);
  late final _address = TextEditingController(text: widget.provider.address);
  late final _description = TextEditingController(text: widget.provider.description);
  late final _price = TextEditingController(text: widget.provider.startingPrice.toString());
  late var _petTypes = widget.provider.petTypes;
  late var _specialistFor = widget.provider.specialistFor;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address, _description, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Edit business profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Business name',
                  hint: '',
                  controller: _name,
                  validator: (v) => Validators.required(v, 'Business name')),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Phone',
                  hint: '',
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Email',
                  hint: '',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email),
              const SizedBox(height: 12),
              PetTypesField(
                served: _petTypes,
                specialist: _specialistFor,
                onChanged: (served, specialist) => setState(() {
                  _petTypes = served;
                  _specialistFor = specialist;
                }),
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'Address', hint: '', controller: _address),
              const SizedBox(height: 12),
              AppTextField(label: 'Description', hint: '', controller: _description),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Starting price (Tk)',
                  hint: '',
                  controller: _price,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Save',
                loading: _saving,
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final nav = Navigator.of(context);
                  setState(() => _saving = true);
                  final ok = await runWithSnack(
                    ref,
                    context,
                    () => ref.read(databaseServiceProvider).updateProvider(widget.provider.id, {
                      'business_name': _name.text.trim(),
                      'phone': _phone.text.trim(),
                      'email': _email.text.trim(),
                      'address': _address.text.trim(),
                      'description': _description.text.trim(),
                      'starting_price': int.tryParse(_price.text.trim()) ?? 0,
                      'pet_types': [for (final t in _petTypes) t.name],
                      'specialist_for': [for (final t in _specialistFor) t.name],
                    }),
                    success: 'Business profile saved',
                  );
                  if (mounted) setState(() => _saving = false);
                  if (ok) nav.pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
