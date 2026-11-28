import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../models/adoption_request.dart';
import '../routes.dart';
import '../widgets/stat_tile.dart';

class PetDetailScreen extends StatelessWidget {
  const PetDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is! Pet) {
      return const Scaffold(
        body: Center(child: Text('Pet information not found!')),
      );
    }

    final pet = arguments;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(pet.name), centerTitle: false),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isDesktop = screenWidth >= 850;

          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Left side: Pet image
                              Expanded(
                                flex: 5,
                                child: _buildPetImage(
                                  pet,
                                  context,
                                  aspectRatio: 1.0,
                                ),
                              ),

                              const SizedBox(width: 28),

                              // Right side: Pet information
                              Expanded(
                                flex: 6,
                                child: _buildPetInformation(context, pet),
                              ),
                            ],
                          )
                        // Mobile and tablet layout
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildPetImage(pet, context, aspectRatio: 1.5),

                              const SizedBox(height: 24),

                              _buildPetInformation(context, pet),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Pet image with vaccination badge
  Widget _buildPetImage(
    Pet pet,
    BuildContext context, {
    required double aspectRatio,
  }) {
    final colors = Theme.of(context).colorScheme;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              pet.imagePath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: colors.surfaceContainerHighest,
                  child: Icon(Icons.pets, size: 80, color: colors.primary),
                );
              },
            ),

            if (pet.isVaccinated)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified,
                        size: 18,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Vaccinated',
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Pet details, statistics and adoption information
  Widget _buildPetInformation(BuildContext context, Pet pet) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          pet.name,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          '${pet.breed} · ${pet.type}',
          style: theme.textTheme.titleMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 24),

        // Pet statistics
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Age',
                value: pet.ageInYears == 0
                    ? 'Puppy'
                    : '${pet.ageInYears} '
                          '${pet.ageInYears == 1 ? 'yr' : 'yrs'}',
              ),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: StatTile(label: 'Gender', value: pet.gender),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: StatTile(label: 'Weight', value: '${pet.weightKg} kg'),
            ),
          ],
        ),

        const SizedBox(height: 28),

        // About pet
        Text(
          'About me',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Text(pet.description, style: theme.textTheme.bodyLarge),

        const SizedBox(height: 24),

        // Care tip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Care tip',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSecondaryContainer,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                pet.careTip(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        // Adoption button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),

            onPressed: pet.isAdopted
                ? null
                : () async {
                    final request = await Navigator.pushNamed<AdoptionRequest>(
                      context,
                      AppRoutes.adopt,
                      arguments: pet,
                    );

                    if (!context.mounted) return;

                    if (request != null) {
                      Navigator.pop(context, request);
                    }
                  },

            child: Text(
              pet.isAdopted ? 'Already adopted' : 'Adopt me',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
