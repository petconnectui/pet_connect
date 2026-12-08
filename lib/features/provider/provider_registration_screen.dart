import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import '../../services/storage_service.dart';
import '../owner/owner_state.dart';

/// Screen 16: Become a provider (3 steps: business, location, documents).
class ProviderRegistrationScreen extends ConsumerStatefulWidget {
  const ProviderRegistrationScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProviderRegistrationScreen> createState() => _ProviderRegistrationScreenState();
}

class _ProviderRegistrationScreenState extends ConsumerState<ProviderRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  int _step = 0;
  bool _saving = false;

  late final _business = TextEditingController();
  late final _owner = TextEditingController(text: ref.read(appUserProvider).valueOrNull?.name);
  late final _phone = TextEditingController(text: ref.read(appUserProvider).valueOrNull?.phone);
  late final _email = TextEditingController(text: ref.read(appUserProvider).valueOrNull?.email);
  final _address = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  String _category = ProviderCategory.grooming;
  double? _lat;
  double? _lng;
  bool _locating = false;
  final Map<String, PickedUpload> _docs = {};

  static const _steps = ['Business details', 'Location', 'Documents'];
  static const _docTypes = [
    ('nid', 'National ID', true),
    ('trade_license', 'Trade license', true),
    ('tin', 'TIN certificate (optional)', false),
  ];

  @override
  void dispose() {
    for (final c in [_business, _owner, _phone, _email, _address, _description, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    ref.invalidate(myLocationProvider);
    final pos = await ref.read(myLocationProvider.future);
    if (!mounted) return;
    setState(() {
      _locating = false;
      _lat = pos?.latitude;
      _lng = pos?.longitude;
    });
    if (pos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not get location. Turn on GPS and allow location access.')),
      );
    }
  }

  Future<void> _pickDoc(String kind) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      withData: true, // the web has no file paths; we always upload the bytes
    );
    final file = res?.files.single;
    if (file == null || file.bytes == null) return;
    if (file.size > 10 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('File is too big. Maximum 10 MB.')));
      }
      return;
    }
    setState(() => _docs[kind] = PickedUpload(bytes: file.bytes!, name: file.name));
  }

  Future<void> _next() async {
    if (_step == 0 && !_formKey.currentState!.validate()) return;
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    final missing = _docTypes.where((d) => d.$3 && !_docs.containsKey(d.$1)).map((d) => d.$2);
    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Please upload: ${missing.join(', ')}')));
      return;
    }
    setState(() => _saving = true);
    final ok = await runWithSnack(ref, context, () async {
      final storage = ref.read(storageServiceProvider);
      final paths = <String, String>{};
      for (final e in _docs.entries) {
        paths[e.key] = await storage.uploadDocument(e.value, kind: e.key);
      }
      await ref.read(databaseServiceProvider).registerProvider(ProviderProfile(
            businessName: _business.text.trim(),
            ownerName: _owner.text.trim(),
            category: _category,
            phone: _phone.text.trim(),
            email: _email.text.trim(),
            address: _address.text.trim(),
            description: _description.text.trim(),
            startingPrice: int.tryParse(_price.text.trim()) ?? 0,
            lat: _lat ?? 0,
            lng: _lng ?? 0,
            documents: paths,
          ));
    }, success: 'Submitted! An admin will review it within 24 hours.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) context.go(Routes.providerDashboard);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Become a provider'),
        leading: BackButton(
          onPressed: () => _step > 0 ? setState(() => _step--) : context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            StepProgress(step: _step + 1, of: 3, label: _steps[_step]),
            const SizedBox(height: 20),
            ...switch (_step) {
              0 => _businessStep(),
              1 => _locationStep(),
              _ => _documentsStep(),
            },
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PrimaryButton(
            label: _step < 2 ? 'Continue' : 'Submit for review',
            loading: _saving,
            onPressed: _next,
          ),
        ),
      ),
    );
  }

  List<Widget> _businessStep() => [
        AppTextField(
          label: 'Business name',
          hint: 'Enter business name',
          icon: Icons.storefront_outlined,
          controller: _business,
          validator: (v) => Validators.required(v, 'Business name'),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Owner name',
          hint: 'Enter your full name',
          icon: Icons.person_outline,
          controller: _owner,
          validator: (v) => Validators.required(v, 'Owner name'),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Phone',
          hint: '+880 1XXX XXXXXX',
          icon: Icons.phone_iphone,
          controller: _phone,
          keyboardType: TextInputType.phone,
          validator: Validators.phone,
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Business email',
          hint: 'contact@business.com',
          icon: Icons.mail_outline,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          validator: Validators.email,
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Business address',
          hint: 'House, road, area, city',
          icon: Icons.location_on_outlined,
          controller: _address,
          validator: (v) => Validators.required(v, 'Address'),
        ),
        const SizedBox(height: 14),
        const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final c in ProviderCategory.all)
              PillChip(
                label: ProviderCategory.label(c),
                selected: _category == c,
                onTap: () => setState(() => _category = c),
              ),
          ],
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Short description',
          hint: 'e.g. Full grooming, bathing & spa',
          controller: _description,
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Starting price (Tk)',
          hint: 'e.g. 400',
          controller: _price,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
        ),
      ];

  List<Widget> _locationStep() => [
        const Text('Where is your business?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text('Pet owners see you on the Nearby map and sorted by distance. '
            'Stand at your business and tap the button.',
            style: TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 20),
        AppCard(
          child: Row(
            children: [
              Icon(_lat == null ? Icons.location_off_outlined : Icons.location_on,
                  color: _lat == null ? AppColors.textMuted : AppColors.success),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_lat == null
                    ? 'No location yet'
                    : 'Saved: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Use my current location',
          icon: Icons.my_location,
          secondary: true,
          loading: _locating,
          onPressed: _useMyLocation,
        ),
        const SizedBox(height: 10),
        const Text('You can skip this and add it later.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ];

  List<Widget> _documentsStep() => [
        const Text('Documents', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (final (kind, label, _) in _docTypes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                    child: Icon(_docs.containsKey(kind) ? Icons.check : Icons.description_outlined,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          _docs[kind]?.name ?? 'Upload photo or PDF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(backgroundColor: AppColors.primaryLight),
                    onPressed: () => _pickDoc(kind),
                    child: Text(_docs.containsKey(kind) ? 'Change' : 'Upload'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
          child: const Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text('Reviewed within 24 hours after you submit',
                    style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ),
            ],
          ),
        ),
      ];
}
