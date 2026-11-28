import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/pet.dart';
import '../providers/matchmaker_provider.dart';
import '../services/cloudinary_service.dart';
import '../services/firebase_service.dart';

class AddPetScreen extends ConsumerStatefulWidget {
  const AddPetScreen({super.key});

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController(text: '1');
  final _weightController = TextEditingController(text: '5.0');
  final _descriptionController = TextEditingController();

  String _selectedType = 'Dog';
  String _selectedGender = 'Male';
  bool _isVaccinated = true;
  bool _isUploading = false;

  Uint8List? _selectedImageBytes;
  String? _selectedFileName;

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _selectedImageBytes = bytes;
      _selectedFileName = picked.name;
    });
  }

  Future<void> _submitPet() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a pet photo first')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final imageUrl = await CloudinaryService.uploadPetImage(
        _selectedImageBytes!,
        _selectedFileName ?? 'pet.jpg',
      );

      final id = DateTime.now().millisecondsSinceEpoch.toString();
      final age = int.tryParse(_ageController.text.trim()) ?? 1;
      final weight = double.tryParse(_weightController.text.trim()) ?? 5.0;

      final Pet newPet;
      if (_selectedType == 'Cat') {
        newPet = Cat(
          id: id,
          name: _nameController.text.trim(),
          breed: _breedController.text.trim(),
          ageInYears: age,
          gender: _selectedGender,
          weightKg: weight,
          imagePath: imageUrl,
          description: _descriptionController.text.trim(),
          isVaccinated: _isVaccinated,
          isNew: true,
        );
      } else if (_selectedType == 'Bird') {
        newPet = Bird(
          id: id,
          name: _nameController.text.trim(),
          breed: _breedController.text.trim(),
          ageInYears: age,
          gender: _selectedGender,
          weightKg: weight,
          imagePath: imageUrl,
          description: _descriptionController.text.trim(),
          isVaccinated: _isVaccinated,
          isNew: true,
        );
      } else {
        newPet = Dog(
          id: id,
          name: _nameController.text.trim(),
          breed: _breedController.text.trim(),
          ageInYears: age,
          gender: _selectedGender,
          weightKg: weight,
          imagePath: imageUrl,
          description: _descriptionController.text.trim(),
          isVaccinated: _isVaccinated,
          isNew: true,
        );
      }

      await FirebaseService().saveListedPet(newPet);
      ref.read(petListProvider.notifier).addPet(newPet);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${newPet.name} listed for adoption!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error listing pet: $e')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('List a Pet for Adoption')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 170,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _selectedImageBytes != null
                          ? Image.memory(
                              _selectedImageBytes!,
                              fit: BoxFit.cover,
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 40,
                                  color: colors.primary,
                                ),
                                const SizedBox(height: 8),
                                const Text('Tap to select a pet photo'),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Animal Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Dog', child: Text('Dog')),
                      DropdownMenuItem(value: 'Cat', child: Text('Cat')),
                      DropdownMenuItem(value: 'Bird', child: Text('Bird')),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedType = v ?? 'Dog'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Pet Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter pet name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _breedController,
                    decoration: const InputDecoration(
                      labelText: 'Breed',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter breed' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _ageController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Age (yrs)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedGender,
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Male', child: Text('Male')),
                      DropdownMenuItem(value: 'Female', child: Text('Female')),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedGender = v ?? 'Male'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vaccinated'),
                    value: _isVaccinated,
                    onChanged: (v) => setState(() => _isVaccinated = v),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'About this pet',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter a short description'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isUploading ? null : _submitPet,
                    icon: _isUploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(_isUploading ? 'Uploading...' : 'List Pet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
