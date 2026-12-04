import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pet_service.dart';
import '../models/pet.dart';
import '../models/adoption_request.dart';
import '../providers/matchmaker_provider.dart';
import '../routes.dart';
import '../services/firebase_service.dart';
import '../widgets/pet_card.dart';
import '../widgets/category_chips.dart';
import 'add_pet_screen.dart';
import 'auth_screen.dart';
import 'rescue_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> favouriteIds = {};
  final Map<String, AdoptionRequest> applications = {};

  String selectedCategory = 'All';
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPets() async {
    try {
      final result = await fetchPets();

      if (!mounted) return;

      ref.read(petListProvider.notifier).setPets(result);

      setState(() {
        isLoading = false;
        hasError = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  List<ScoredPet> _filterByCategory(List<ScoredPet> items) {
    if (selectedCategory == 'Dogs') {
      return items.where((item) => item.pet.type == 'Dog').toList();
    }
    if (selectedCategory == 'Cats') {
      return items.where((item) => item.pet.type == 'Cat').toList();
    }
    if (selectedCategory == 'Birds') {
      return items.where((item) => item.pet.type == 'Bird').toList();
    }
    return items;
  }

  Future<void> _openPet(Pet pet) async {
    final request = await Navigator.pushNamed<AdoptionRequest>(
      context,
      AppRoutes.petDetail,
      arguments: pet,
    );

    if (!mounted) return;

    if (request != null) {
      ref
          .read(petListProvider.notifier)
          .markAdopted(request.petId, request.fullName);

      setState(() {
        applications[request.petId] = request;
      });

      await FirebaseService().saveAdoptionApplication(request);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${request.petName} adoption application submitted!'),
        ),
      );
    }
  }

  void _toggleFavourite(Pet pet) {
    setState(() {
      if (favouriteIds.contains(pet.id)) {
        favouriteIds.remove(pet.id);
      } else {
        favouriteIds.add(pet.id);
      }
    });
  }

  Future<void> _openApplications() async {
    await Navigator.pushNamed(
      context,
      AppRoutes.applications,
      arguments: applications.values.toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final searchFilter = ref.watch(searchFilterProvider);
    final isSignedIn = FirebaseService().currentUser != null;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.pets, size: 28),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Paws & Homes',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isSignedIn ? 'Sign Out' : 'Sign In',
            icon: Icon(isSignedIn ? Icons.logout : Icons.login),
            onPressed: () async {
              final service = FirebaseService();
              if (service.currentUser == null) {
                final loggedIn = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
                if (loggedIn == true) {
                  final profile = await service.getUserProfile();
                  if (profile != null && mounted) {
                    final notifier = ref.read(
                      matchPreferencesProvider.notifier,
                    );
                    notifier.clear();
                    if (profile['livingSpace'] != null) {
                      notifier.toggleLivingSpace(
                        profile['livingSpace'] as String,
                      );
                    }
                    if (profile['activityLevel'] != null) {
                      notifier.toggleActivityLevel(
                        profile['activityLevel'] as String,
                      );
                    }
                    if (profile['isFirstTimeOwner'] == true) {
                      notifier.toggleFirstTimeOwner();
                    }
                  }
                }
                if (mounted) setState(() {});
              } else {
                await service.signOut();
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Signed out')));
                }
              }
            },
          ),
          IconButton(
            tooltip: 'Rescue & Recovery',
            icon: const Icon(Icons.emergency_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RescueScreen()),
              );
            },
          ),
          IconButton(
            onPressed: _openApplications,
            tooltip: 'My applications',
            icon: const Icon(Icons.assignment_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              'Find your new best friend',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                ref.read(searchFilterProvider.notifier).setQuery(value);
              },
              decoration: InputDecoration(
                hintText: 'Search by animal (dog, cat, bird) or breed...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchFilter.query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchFilterProvider.notifier).clearSearch();
                        },
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: colors.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          CategoryChips(
            selectedCategory: selectedCategory,
            onCategorySelected: (category) {
              setState(() {
                selectedCategory = category;
              });
            },
          ),
          const SizedBox(height: 6),
          _buildFilterAndMatchBar(theme),
          const SizedBox(height: 8),
          Expanded(child: _buildPetList(colors)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddPetScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('List a Pet'),
      ),
    );
  }

  Widget _buildFilterAndMatchBar(ThemeData theme) {
    final prefs = ref.watch(matchPreferencesProvider);
    final matchNotifier = ref.read(matchPreferencesProvider.notifier);
    final searchFilter = ref.watch(searchFilterProvider);
    final filterNotifier = ref.read(searchFilterProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          FilterChip(
            label: const Text('Available Only'),
            selected: searchFilter.availableOnly,
            onSelected: (_) => filterNotifier.toggleAvailableOnly(),
          ),
          const SizedBox(width: 6),
          FilterChip(
            label: const Text('Vaccinated'),
            selected: searchFilter.vaccinatedOnly,
            onSelected: (_) => filterNotifier.toggleVaccinatedOnly(),
          ),
          const SizedBox(width: 12),
          Text(
            'Match me:',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Apartment'),
            selected: prefs.livingSpace == 'Apartment',
            onSelected: (_) => matchNotifier.toggleLivingSpace('Apartment'),
          ),
          const SizedBox(width: 6),
          FilterChip(
            label: const Text('House'),
            selected: prefs.livingSpace == 'House',
            onSelected: (_) => matchNotifier.toggleLivingSpace('House'),
          ),
          const SizedBox(width: 6),
          FilterChip(
            label: const Text('Chill'),
            selected: prefs.activityLevel == 'Chill',
            onSelected: (_) => matchNotifier.toggleActivityLevel('Chill'),
          ),
          const SizedBox(width: 6),
          FilterChip(
            label: const Text('Active'),
            selected: prefs.activityLevel == 'Active',
            onSelected: (_) => matchNotifier.toggleActivityLevel('Active'),
          ),
          const SizedBox(width: 6),
          FilterChip(
            label: const Text('First-Time Owner'),
            selected: prefs.isFirstTimeOwner,
            onSelected: (_) => matchNotifier.toggleFirstTimeOwner(),
          ),
          if (prefs.isActive) ...[
            const SizedBox(width: 6),
            ActionChip(
              label: const Text('Reset Match'),
              onPressed: matchNotifier.clear,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPetList(ColorScheme colors) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: colors.primary));
    }

    if (hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to load pets.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  hasError = false;
                });
                _loadPets();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final scoredPets = ref.watch(matchedPetsProvider);
    final visiblePets = _filterByCategory(scoredPets);

    if (visiblePets.isEmpty) {
      return const Center(child: Text('No pets match your filters.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: visiblePets.length,
      itemBuilder: (context, index) {
        final item = visiblePets[index];

        return PetCard(
          key: ValueKey(item.pet.id),
          pet: item.pet,
          matchScore: item.score,
          isFavourite: favouriteIds.contains(item.pet.id),
          onFavouriteTap: () => _toggleFavourite(item.pet),
          onTap: () => _openPet(item.pet),
        );
      },
    );
  }
}
