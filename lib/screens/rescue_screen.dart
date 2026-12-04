import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/rescue_request.dart';
import '../providers/rescue_provider.dart';
import '../services/cloudinary_service.dart';
import '../services/firebase_service.dart';

class RescueScreen extends ConsumerStatefulWidget {
  const RescueScreen({super.key});

  @override
  ConsumerState<RescueScreen> createState() => _RescueScreenState();
}

class _RescueScreenState extends ConsumerState<RescueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  final _reporterNameController = TextEditingController();
  final _reporterPhoneController = TextEditingController();

  String _animalType = 'Dog';
  String _urgency = 'Injured';
  String _userRole = 'user';
  bool _isLoadingRole = true;
  bool _isSubmitting = false;
  bool _isGettingLocation = false;
  Uint8List? _imageBytes;
  String? _fileName;

  @override
  void initState() {
    super.initState();
    _initUserAndRescues();
  }

  Future<void> _initUserAndRescues() async {
    final service = FirebaseService();
    final user = service.currentUser;
    if (user?.displayName != null) {
      _reporterNameController.text = user!.displayName!;
    }

    final role = await service.getUserRole();
    await ref.read(rescueListProvider.notifier).loadRescues();

    if (!mounted) return;
    setState(() {
      _userRole = role;
      _isLoadingRole = false;
    });
  }

  @override
  void dispose() {
    _locationController.dispose();
    _notesController.dispose();
    _reporterNameController.dispose();
    _reporterPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        if (status.isPermanentlyDenied) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Camera Permission Required'),
              content: const Text(
                'Please enable camera access in app settings to take a photo.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    openAppSettings();
                  },
                  child: const Text('Open Settings'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Camera permission denied')),
          );
        }
        return;
      }
    }

    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _fileName = picked.name;
    });
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please turn on Location/GPS on your device.'),
          ),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied.')),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Location Permission Required'),
            content: const Text(
              'Please enable location access in app settings to auto-detect your rescue location.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Geolocator.openAppSettings();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _locationController.text =
            'Lat: ${position.latitude.toStringAsFixed(5)}, Lng: ${position.longitude.toStringAsFixed(5)}';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not fetch location: $e')));
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  Future<void> _submitReport() async {
    if (FirebaseService().currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in first to report a rescue'),
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please attach a photo of the animal')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final url = await CloudinaryService.uploadPetImage(
        _imageBytes!,
        _fileName ?? 'rescue.jpg',
      );

      final request = RescueRequest(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        animalType: _animalType,
        breedOrDescription: _notesController.text.trim(),
        location: _locationController.text.trim(),
        urgency: _urgency,
        imageUrl: url,
        reporterName: _reporterNameController.text.trim(),
        reporterPhone: _reporterPhoneController.text.trim(),
      );

      await ref.read(rescueListProvider.notifier).addRescue(request);

      if (!mounted) return;
      _locationController.clear();
      _notesController.clear();
      setState(() {
        _imageBytes = null;
        _fileName = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rescue request dispatched!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit rescue: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showPublishDialog(RescueRequest rescue) async {
    final nameCtrl = TextEditingController();
    final breedCtrl = TextEditingController(text: 'Mixed Breed');
    final ageCtrl = TextEditingController(text: '1');
    final weightCtrl = TextEditingController(text: '8.0');
    String gender = 'Male';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publish Recovered Pet for Adoption'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Give Pet a Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: breedCtrl,
                decoration: const InputDecoration(labelText: 'Breed'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Estimated Age (yrs)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: weightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Weight (kg)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      await ref
          .read(rescueListProvider.notifier)
          .publishToAdoption(
            rescue: rescue,
            petName: nameCtrl.text.trim(),
            breed: breedCtrl.text.trim(),
            ageInYears: int.tryParse(ageCtrl.text.trim()) ?? 1,
            gender: gender,
            weightKg: double.tryParse(weightCtrl.text.trim()) ?? 8.0,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${nameCtrl.text.trim()} is now live for adoption!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rescues = ref.watch(rescueListProvider);
    final colors = Theme.of(context).colorScheme;
    final isRescuer = _userRole == 'rescuer';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Text('Rescue & Recovery'),
              const SizedBox(width: 8),
              if (!_isLoadingRole)
                Chip(
                  label: Text(isRescuer ? 'Rescuer Mode' : 'Citizen Mode'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          bottom: TabBar(
            tabs: [
              const Tab(icon: Icon(Icons.sos), text: 'Report Rescue'),
              Tab(
                icon: const Icon(Icons.health_and_safety),
                text: isRescuer ? 'Rescuer Operations' : 'Rescue Status',
              ),
            ],
          ),
        ),
        body: _isLoadingRole
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  // TAB 1: Report a Rescue (Available to all signed-in users)
                  Center(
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
                                onTap: _showPhotoSourceSheet,
                                child: Container(
                                  height: 160,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHighest
                                        .withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colors.outlineVariant,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _imageBytes != null
                                      ? Image.memory(
                                          _imageBytes!,
                                          fit: BoxFit.cover,
                                        )
                                      : const Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.add_a_photo, size: 36),
                                            SizedBox(height: 8),
                                            Text(
                                              'Take or upload photo of animal in need',
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _animalType,
                                      decoration: const InputDecoration(
                                        labelText: 'Animal',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'Dog',
                                          child: Text('Dog'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Cat',
                                          child: Text('Cat'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Bird',
                                          child: Text('Bird'),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _animalType = v ?? 'Dog',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _urgency,
                                      decoration: const InputDecoration(
                                        labelText: 'Urgency',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'Critical',
                                          child: Text('Critical'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Injured',
                                          child: Text('Injured'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Stray',
                                          child: Text('Stray'),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _urgency = v ?? 'Injured',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _locationController,
                                decoration: InputDecoration(
                                  labelText: 'Exact Location / Landmark',
                                  border: const OutlineInputBorder(),
                                  suffixIcon: _isGettingLocation
                                      ? const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      : IconButton(
                                          icon: const Icon(Icons.my_location),
                                          tooltip: 'Use current location',
                                          onPressed: _fetchCurrentLocation,
                                        ),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Location is required'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _notesController,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Condition & Visual Details',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Describe the condition'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _reporterNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Your Name',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Enter your name'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _reporterPhoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Contact Phone',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Enter contact phone'
                                    : null,
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: _isSubmitting ? null : _submitReport,
                                icon: const Icon(Icons.emergency_share),
                                label: Text(
                                  _isSubmitting
                                      ? 'Dispatching...'
                                      : 'Request Rescue',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // TAB 2: Operations (Rescuer gets action buttons; User gets read-only status)
                  rescues.isEmpty
                      ? const Center(child: Text('No active rescue requests.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: rescues.length,
                          itemBuilder: (context, index) {
                            final r = rescues[index];
                            final notifier = ref.read(
                              rescueListProvider.notifier,
                            );

                            return Card(
                              margin: const EdgeInsets.only(bottom: 14),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            r.imageUrl,
                                            width: 72,
                                            height: 72,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                                  width: 72,
                                                  height: 72,
                                                  color: colors
                                                      .surfaceContainerHighest,
                                                  child: const Icon(Icons.pets),
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Chip(
                                                    label: Text(r.urgency),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Chip(
                                                    label: Text(r.status),
                                                    backgroundColor:
                                                        colors.primaryContainer,
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                  ),
                                                ],
                                              ),
                                              Text(
                                                '${r.animalType} • ${r.location}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(r.breedOrDescription),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 20),

                                    // READ-ONLY VIEW FOR REGULAR CITIZENS/ADOPTERS
                                    if (!isRescuer) ...[
                                      Text(
                                        r.rescuerName != null
                                            ? 'Assigned Rescue Team: ${r.rescuerName}'
                                            : 'Awaiting dispatch from a verified rescue team.',
                                        style: TextStyle(
                                          color: colors.onSurfaceVariant,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      if (r.status == 'In Recovery' ||
                                          r.status == 'Ready for Adoption')
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Text(
                                            'Recovery Progress: '
                                            '${[r.isDewormed, r.isVaccinated, r.isVetCleared].where((e) => e).length}/3 medical checks complete',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                    ],

                                    // RESCUER-ONLY CONTROLS
                                    if (isRescuer) ...[
                                      if (r.status == 'Reported')
                                        FilledButton.icon(
                                          onPressed: () {
                                            final rescuer =
                                                FirebaseService()
                                                    .currentUser
                                                    ?.displayName ??
                                                'Paws Rescue Team';
                                            notifier.acceptRescue(
                                              r.id,
                                              rescuer,
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.volunteer_activism,
                                          ),
                                          label: const Text(
                                            'Accept Rescue & Dispatch',
                                          ),
                                        ),
                                      if (r.status == 'Accepted') ...[
                                        Text(
                                          'Assigned to: ${r.rescuerName ?? 'Team'}',
                                        ),
                                        const SizedBox(height: 8),
                                        FilledButton.icon(
                                          onPressed: () =>
                                              notifier.startRecovery(r.id),
                                          icon: const Icon(
                                            Icons.local_hospital,
                                          ),
                                          label: const Text(
                                            'Animal Picked Up → Start Recovery',
                                          ),
                                        ),
                                      ],
                                      if (r.status == 'In Recovery' ||
                                          r.status == 'Ready for Adoption') ...[
                                        const Text(
                                          'Health Recovery Milestones:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        CheckboxListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text(
                                            'Dewormed & Treated',
                                          ),
                                          value: r.isDewormed,
                                          onChanged: (v) =>
                                              notifier.updateRecoveryChecklist(
                                                id: r.id,
                                                isDewormed: v ?? false,
                                              ),
                                        ),
                                        CheckboxListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text('Vaccinated'),
                                          value: r.isVaccinated,
                                          onChanged: (v) =>
                                              notifier.updateRecoveryChecklist(
                                                id: r.id,
                                                isVaccinated: v ?? false,
                                              ),
                                        ),
                                        CheckboxListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text(
                                            'Cleared by Veterinarian',
                                          ),
                                          value: r.isVetCleared,
                                          onChanged: (v) =>
                                              notifier.updateRecoveryChecklist(
                                                id: r.id,
                                                isVetCleared: v ?? false,
                                              ),
                                        ),
                                      ],
                                      if (r.status == 'Ready for Adoption' &&
                                          !r.isPublishedForAdoption)
                                        FilledButton.icon(
                                          onPressed: () =>
                                              _showPublishDialog(r),
                                          icon: const Icon(Icons.pets),
                                          label: const Text(
                                            'Put Up for Adoption',
                                          ),
                                        ),
                                    ],

                                    if (r.isPublishedForAdoption)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 6),
                                        child: Text(
                                          '✓ Published to Adoption Catalog',
                                          style: TextStyle(
                                            color: Colors.green,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
      ),
    );
  }
}
