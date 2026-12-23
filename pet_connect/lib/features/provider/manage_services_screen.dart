import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/pet_service.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';

/// My services (switch on/off, add, edit, delete).
class ManageServicesScreen extends ConsumerWidget {
  const ManageServicesScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = ref.watch(myProviderProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My services'),
        actions: [
          if (provider != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 14)),
                onPressed: () => _edit(context, provider),
                child: const Text('Add new'),
              ),
            ),
        ],
      ),
      body: ProviderGate(
        builder: (p) => AsyncView(
          value: ref.watch(allServicesProvider(p.id)),
          onRetry: () => ref.invalidate(allServicesProvider(p.id)),
          builder: (list) => list.isEmpty
              ? EmptyState(
                  icon: MapPin.icon(p.category),
                  title: 'No services yet',
                  message: 'Add what you offer, with price and duration.',
                  action: ElevatedButton(onPressed: () => _edit(context, p), child: const Text('Add service')),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final s = list[i];
                    return AppCard(
                      onTap: () => _edit(context, p, service: s),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                                color: AppColors.category(p.category).bg, borderRadius: BorderRadius.circular(12)),
                            child: Icon(MapPin.icon(p.category), color: AppColors.category(p.category).fg, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(
                                    '${Fmt.duration(s.durationMin)} · ${Fmt.tk(s.price)}${s.active ? '' : ' · Hidden'}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                                if (s.description?.isEmpty ?? true)
                                  const Text('Add a description',
                                      style: TextStyle(
                                          fontSize: 13, color: AppColors.primaryText, fontWeight: FontWeight.w600))
                                else
                                  Text(s.description!, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit ${s.name}',
                            icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 20, color: AppColors.primaryText),
                            onPressed: () => _edit(context, p, service: s),
                          ),
                          Semantics(
                            label: 'Show ${s.name} to owners',
                            child: Switch(
                              value: s.active,
                              onChanged: (v) => runWithSnack(ref, context,
                                  () => ref.read(databaseServiceProvider).saveService(s.copyWith(active: v))),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  void _edit(BuildContext context, ProviderProfile p, {PetService? service}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
      builder: (_) => _ServiceSheet(providerId: p.id, service: service),
    );
  }
}

class _ServiceSheet extends ConsumerStatefulWidget {
  const _ServiceSheet({required this.providerId, this.service});

  final String providerId;
  final PetService? service;

  @override
  ConsumerState<_ServiceSheet> createState() => _ServiceSheetState();
}

class _ServiceSheetState extends ConsumerState<_ServiceSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.service?.name);
  late final _price = TextEditingController(text: widget.service?.price.toString());
  late final _duration = TextEditingController(text: widget.service?.durationMin.toString() ?? '30');
  late final _description = TextEditingController(text: widget.service?.description);
  late bool _popular = widget.service?.popular ?? false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _duration.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _number(String? v) =>
      int.tryParse(v?.trim() ?? '') == null || int.parse(v!.trim()) <= 0 ? 'Enter a number' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final s = PetService(
      id: widget.service?.id ?? '',
      providerId: widget.providerId,
      name: _name.text.trim(),
      price: int.parse(_price.text.trim()),
      durationMin: int.parse(_duration.text.trim()),
      active: widget.service?.active ?? true,
      popular: _popular,
      description: _description.text.trim(),
    );
    final ok = await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).saveService(s),
        success: 'Service saved');
    if (mounted) setState(() => _saving = false);
    if (ok) nav.pop();
  }

  Future<void> _delete() async {
    final nav = Navigator.of(context);
    final sure = await confirmAction(
      context,
      title: 'Delete ${widget.service!.name}?',
      message: 'Owners can no longer book it. To hide it for a while, switch it off instead.',
      action: 'Delete',
    );
    if (!sure || !mounted) return;
    final ok = await runWithSnack(
        ref, context, () => ref.read(databaseServiceProvider).deleteService(widget.service!.id),
        success: 'Service deleted');
    if (!ok) return;
    ref.invalidate(allServicesProvider(widget.service!.providerId));
    nav.pop();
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.service == null ? 'Add service' : 'Edit service',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  if (widget.service != null)
                    IconButton(
                      tooltip: 'Delete service',
                      icon: const Icon(PhosphorIconsRegular.trash, color: AppColors.danger),
                      onPressed: _delete,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Service name',
                hint: 'e.g. Full grooming',
                controller: _name,
                validator: (v) => Validators.required(v, 'Service name'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Price (Tk)',
                      hint: '1500',
                      controller: _price,
                      keyboardType: TextInputType.number,
                      validator: _number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Duration (min)',
                      hint: '90',
                      controller: _duration,
                      keyboardType: TextInputType.number,
                      validator: _number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                hint: 'What is included, how it works and what to bring',
                controller: _description,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                maxLines: 4,
                maxLength: 600,
                validator: (v) =>
                    (v?.trim().length ?? 0) < 20 ? 'Tell customers what they get (20 letters or more)' : null,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _popular,
                onChanged: (v) => setState(() => _popular = v ?? false),
                title: const Text('Mark as "Most popular"'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 8),
              PrimaryButton(label: 'Save service', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
