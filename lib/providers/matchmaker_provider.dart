import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pet.dart';

// 1. Immutable preferences state
class MatchPreferences {
  const MatchPreferences({
    this.livingSpace,
    this.activityLevel,
    this.isFirstTimeOwner = false,
  });

  final String? livingSpace; // 'Apartment' or 'House'
  final String? activityLevel; // 'Chill' or 'Active'
  final bool isFirstTimeOwner;

  bool get isActive =>
      livingSpace != null || activityLevel != null || isFirstTimeOwner;
}

// 2. Pair a Pet with its calculated match score
class ScoredPet {
  const ScoredPet({required this.pet, this.score});

  final Pet pet;
  final int? score;
}

// 3. Notifier for loaded pets
class PetListNotifier extends Notifier<List<Pet>> {
  @override
  List<Pet> build() => [];

  void setPets(List<Pet> pets) {
    state = [...pets];
  }

  void addPet(Pet pet) {
    state = [pet, ...state];
  }

  void markAdopted(String petId, String adopterName) {
    for (final pet in state) {
      if (pet.id == petId) {
        pet.adoptedBy = adopterName;
      }
    }
    state = [...state];
  }
}

final petListProvider = NotifierProvider<PetListNotifier, List<Pet>>(
  PetListNotifier.new,
);

// 4. Notifier for search query & extra quick filters
class SearchFilterState {
  const SearchFilterState({
    this.query = '',
    this.availableOnly = false,
    this.vaccinatedOnly = false,
  });

  final String query;
  final bool availableOnly;
  final bool vaccinatedOnly;

  SearchFilterState copyWith({
    String? query,
    bool? availableOnly,
    bool? vaccinatedOnly,
  }) {
    return SearchFilterState(
      query: query ?? this.query,
      availableOnly: availableOnly ?? this.availableOnly,
      vaccinatedOnly: vaccinatedOnly ?? this.vaccinatedOnly,
    );
  }
}

class SearchFilterNotifier extends Notifier<SearchFilterState> {
  @override
  SearchFilterState build() => const SearchFilterState();

  void setQuery(String value) {
    state = state.copyWith(query: value);
  }

  void toggleAvailableOnly() {
    state = state.copyWith(availableOnly: !state.availableOnly);
  }

  void toggleVaccinatedOnly() {
    state = state.copyWith(vaccinatedOnly: !state.vaccinatedOnly);
  }

  void clearSearch() {
    state = state.copyWith(query: '');
  }
}

final searchFilterProvider =
    NotifierProvider<SearchFilterNotifier, SearchFilterState>(
      SearchFilterNotifier.new,
    );

// 5. Notifier for lifestyle preferences (Companion Matchmaker)
class MatchPreferencesNotifier extends Notifier<MatchPreferences> {
  @override
  MatchPreferences build() => const MatchPreferences();

  void toggleLivingSpace(String space) {
    state = MatchPreferences(
      livingSpace: state.livingSpace == space ? null : space,
      activityLevel: state.activityLevel,
      isFirstTimeOwner: state.isFirstTimeOwner,
    );
  }

  void toggleActivityLevel(String level) {
    state = MatchPreferences(
      livingSpace: state.livingSpace,
      activityLevel: state.activityLevel == level ? null : level,
      isFirstTimeOwner: state.isFirstTimeOwner,
    );
  }

  void toggleFirstTimeOwner() {
    state = MatchPreferences(
      livingSpace: state.livingSpace,
      activityLevel: state.activityLevel,
      isFirstTimeOwner: !state.isFirstTimeOwner,
    );
  }

  void clear() {
    state = const MatchPreferences();
  }
}

final matchPreferencesProvider =
    NotifierProvider<MatchPreferencesNotifier, MatchPreferences>(
      MatchPreferencesNotifier.new,
    );

// 6. Pure Dart scoring function (Max = 100 points)
int calculateMatchScore(Pet pet, MatchPreferences prefs) {
  int score = 40;

  if (prefs.livingSpace == 'Apartment') {
    if (pet.type == 'Cat' || pet.type == 'Bird') {
      score += 25;
    } else if (pet.weightKg <= 12) {
      score += 20;
    } else {
      score += 5;
    }
  } else if (prefs.livingSpace == 'House') {
    score += pet.type == 'Dog' ? 25 : 20;
  } else {
    score += 20;
  }

  if (prefs.activityLevel == 'Active') {
    score += pet.type == 'Dog' ? 20 : 10;
  } else if (prefs.activityLevel == 'Chill') {
    if (pet.type == 'Cat' || pet.type == 'Bird') {
      score += 20;
    } else if (pet.ageInYears >= 4) {
      score += 15;
    } else {
      score += 5;
    }
  } else {
    score += 15;
  }

  if (prefs.isFirstTimeOwner) {
    if (pet.isVaccinated) score += 10;
    if (pet.ageInYears >= 1) score += 5;
  } else {
    score += 15;
  }

  return score;
}

// 7. Derived Provider: filters by search/toggles, then scores & sorts
final matchedPetsProvider = Provider<List<ScoredPet>>((ref) {
  final pets = ref.watch(petListProvider);
  final prefs = ref.watch(matchPreferencesProvider);
  final searchFilter = ref.watch(searchFilterProvider);

  final query = searchFilter.query.trim().toLowerCase();

  final filtered = pets.where((pet) {
    if (searchFilter.availableOnly && pet.isAdopted) return false;
    if (searchFilter.vaccinatedOnly && !pet.isVaccinated) return false;
    if (query.isNotEmpty) {
      final matchesType = pet.type.toLowerCase().contains(query);
      final matchesBreed = pet.breed.toLowerCase().contains(query);
      if (!matchesType && !matchesBreed) return false;
    }
    return true;
  }).toList();

  if (!prefs.isActive) {
    return filtered.map((pet) => ScoredPet(pet: pet)).toList();
  }

  final scored = filtered
      .map((pet) => ScoredPet(pet: pet, score: calculateMatchScore(pet, prefs)))
      .toList();

  scored.sort((a, b) {
    if (a.pet.isAdopted != b.pet.isAdopted) {
      return a.pet.isAdopted ? 1 : -1;
    }
    return (b.score ?? 0).compareTo(a.score ?? 0);
  });

  return scored;
});
