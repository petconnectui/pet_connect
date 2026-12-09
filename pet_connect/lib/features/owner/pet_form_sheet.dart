import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import '../../services/storage_service.dart';

/// Bottom sheet to add or edit a pet. Returns the saved pet (or null).
Future<Pet?> showPetForm(BuildContext context, {Pet? pet}) => showModalBottomSheet<Pet>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _PetForm(pet: pet),
    );

class _PetForm extends ConsumerStatefulWidget {
  const _PetForm({this.pet});

  final Pet? pet;

  @override
  ConsumerState<_PetForm> createState() => _PetFormState();
}

class _PetFormState extends ConsumerState<_PetForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.pet?.name);
  late final _breed = TextEditingController(text: widget.pet?.breed);
  late final _age = TextEditingController(text: widget.pet?.ageYears?.toString());
  late final _notes = TextEditingController(text: widget.pet?.notes);
  PickedUpload? _photo;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _breed, _age, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1200);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    setState(() => _photo = PickedUpload(bytes: bytes, name: x.name));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    Pet? saved;
    final ok = await runWithSnack(ref, context, () async {
      var photoUrl = widget.pet?.photoUrl;
      if (_photo != null) {
        photoUrl = await ref.read(storageServiceProvider).uploadMedia(_photo!, folder: 'pets');
      }
      final pet = Pet(
        id: widget.pet?.id ?? '',
        name: _name.text.trim(),
        breed: _breed.text.trim(),
        ageYears: int.tryParse(_age.text.trim()),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        photoUrl: photoUrl,
      );
      final db = ref.read(databaseServiceProvider);
      if (pet.id.isEmpty) {
        saved = await db.addPet(pet);
      } else {
        await db.updatePet(pet);
        saved = pet;
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text(widget.pet == null ? 'Add a pet' : 'Edit pet',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Stack(
                    children: [
                      _photo != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.memory(_photo!.bytes, width: 84, height: 84, fit: BoxFit.cover),
                            )
                          : PhotoTile(url: widget.pet?.photoUrl, size: 84),
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primary,
                          child: Icon(Icons.camera_alt, size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Name',
                hint: 'e.g. Max',
                controller: _name,
                validator: (v) => Validators.required(v, 'Name'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: AppTextField(label: 'Breed', hint: 'e.g. Golden Retriever', controller: _breed),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Age (years)',
                      hint: '3',
                      controller: _age,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Notes (optional)',
                hint: 'Allergies, temperament...',
                controller: _notes,
                maxLines: 2,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Save pet', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
