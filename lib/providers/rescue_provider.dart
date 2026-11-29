import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pet.dart';
import '../models/rescue_request.dart';
import '../services/firebase_service.dart';
import 'matchmaker_provider.dart';

class RescueListNotifier extends Notifier<List<RescueRequest>> {
  final _firebase = FirebaseService();

  @override
  List<RescueRequest> build() => [];

  Future<void> loadRescues() async {
    final items = await _firebase.fetchRescueRequests();
    state = items;
  }

  Future<void> addRescue(RescueRequest rescue) async {
    state = [rescue, ...state];
    await _firebase.createRescueRequest(rescue);
  }

  Future<void> acceptRescue(String id, String rescuerName) async {
    state = [
      for (final r in state)
        if (r.id == id)
          r.copyWith(status: 'Accepted', rescuerName: rescuerName)
        else
          r,
    ];
    final updated = state.firstWhere((r) => r.id == id);
    await _firebase.updateRescueRequest(updated);
  }

  Future<void> startRecovery(String id) async {
    state = [
      for (final r in state)
        if (r.id == id) r.copyWith(status: 'In Recovery') else r,
    ];
    final updated = state.firstWhere((r) => r.id == id);
    await _firebase.updateRescueRequest(updated);
  }

  Future<void> updateRecoveryChecklist({
    required String id,
    bool? isDewormed,
    bool? isVaccinated,
    bool? isVetCleared,
  }) async {
    state = [
      for (final r in state)
        if (r.id == id)
          () {
            final nextDewormed = isDewormed ?? r.isDewormed;
            final nextVaccinated = isVaccinated ?? r.isVaccinated;
            final nextVetCleared = isVetCleared ?? r.isVetCleared;
            final ready = nextDewormed && nextVaccinated && nextVetCleared;
            return r.copyWith(
              isDewormed: nextDewormed,
              isVaccinated: nextVaccinated,
              isVetCleared: nextVetCleared,
              status: ready ? 'Ready for Adoption' : 'In Recovery',
            );
          }()
        else
          r,
    ];
    final updated = state.firstWhere((r) => r.id == id);
    await _firebase.updateRescueRequest(updated);
  }

  Future<void> publishToAdoption({
    required RescueRequest rescue,
    required String petName,
    required String breed,
    required int ageInYears,
    required String gender,
    required double weightKg,
  }) async {
    final petId = 'rescue_${rescue.id}';
    final desc =
        'Rescued & Recovered (${rescue.location}). ${rescue.breedOrDescription}';

    final Pet adoptedCandidate;
    if (rescue.animalType == 'Cat') {
      adoptedCandidate = Cat(
        id: petId,
        name: petName,
        breed: breed,
        ageInYears: ageInYears,
        gender: gender,
        weightKg: weightKg,
        imagePath: rescue.imageUrl,
        description: desc,
        isVaccinated: rescue.isVaccinated,
        isNew: true,
      );
    } else if (rescue.animalType == 'Bird') {
      adoptedCandidate = Bird(
        id: petId,
        name: petName,
        breed: breed,
        ageInYears: ageInYears,
        gender: gender,
        weightKg: weightKg,
        imagePath: rescue.imageUrl,
        description: desc,
        isVaccinated: rescue.isVaccinated,
        isNew: true,
      );
    } else {
      adoptedCandidate = Dog(
        id: petId,
        name: petName,
        breed: breed,
        ageInYears: ageInYears,
        gender: gender,
        weightKg: weightKg,
        imagePath: rescue.imageUrl,
        description: desc,
        isVaccinated: rescue.isVaccinated,
        isNew: true,
      );
    }

    await _firebase.saveListedPet(adoptedCandidate);
    ref.read(petListProvider.notifier).addPet(adoptedCandidate);

    state = [
      for (final r in state)
        if (r.id == rescue.id) r.copyWith(isPublishedForAdoption: true) else r,
    ];
    final updated = state.firstWhere((r) => r.id == rescue.id);
    await _firebase.updateRescueRequest(updated);
  }
}

final rescueListProvider =
    NotifierProvider<RescueListNotifier, List<RescueRequest>>(
      RescueListNotifier.new,
    );
