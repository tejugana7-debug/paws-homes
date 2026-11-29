class RescueRequest {
  const RescueRequest({
    required this.id,
    required this.animalType,
    required this.breedOrDescription,
    required this.location,
    required this.urgency,
    required this.imageUrl,
    required this.reporterName,
    required this.reporterPhone,
    this.status = 'Reported',
    this.rescuerName,
    this.isDewormed = false,
    this.isVaccinated = false,
    this.isVetCleared = false,
    this.isPublishedForAdoption = false,
  });

  final String id;
  final String animalType; // 'Dog', 'Cat', 'Bird'
  final String breedOrDescription;
  final String location;
  final String urgency; // 'Critical', 'Injured', 'Stray'
  final String imageUrl;
  final String reporterName;
  final String reporterPhone;
  final String
  status; // 'Reported', 'Accepted', 'In Recovery', 'Ready for Adoption'
  final String? rescuerName;
  final bool isDewormed;
  final bool isVaccinated;
  final bool isVetCleared;
  final bool isPublishedForAdoption;

  RescueRequest copyWith({
    String? status,
    String? rescuerName,
    bool? isDewormed,
    bool? isVaccinated,
    bool? isVetCleared,
    bool? isPublishedForAdoption,
  }) {
    return RescueRequest(
      id: id,
      animalType: animalType,
      breedOrDescription: breedOrDescription,
      location: location,
      urgency: urgency,
      imageUrl: imageUrl,
      reporterName: reporterName,
      reporterPhone: reporterPhone,
      status: status ?? this.status,
      rescuerName: rescuerName ?? this.rescuerName,
      isDewormed: isDewormed ?? this.isDewormed,
      isVaccinated: isVaccinated ?? this.isVaccinated,
      isVetCleared: isVetCleared ?? this.isVetCleared,
      isPublishedForAdoption:
          isPublishedForAdoption ?? this.isPublishedForAdoption,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'animalType': animalType,
      'breedOrDescription': breedOrDescription,
      'location': location,
      'urgency': urgency,
      'imageUrl': imageUrl,
      'reporterName': reporterName,
      'reporterPhone': reporterPhone,
      'status': status,
      'rescuerName': rescuerName,
      'isDewormed': isDewormed,
      'isVaccinated': isVaccinated,
      'isVetCleared': isVetCleared,
      'isPublishedForAdoption': isPublishedForAdoption,
    };
  }

  factory RescueRequest.fromMap(Map<String, dynamic> map) {
    return RescueRequest(
      id: map['id'] as String? ?? '',
      animalType: map['animalType'] as String? ?? 'Dog',
      breedOrDescription: map['breedOrDescription'] as String? ?? '',
      location: map['location'] as String? ?? '',
      urgency: map['urgency'] as String? ?? 'Injured',
      imageUrl: map['imageUrl'] as String? ?? '',
      reporterName: map['reporterName'] as String? ?? 'Anonymous',
      reporterPhone: map['reporterPhone'] as String? ?? '',
      status: map['status'] as String? ?? 'Reported',
      rescuerName: map['rescuerName'] as String?,
      isDewormed: map['isDewormed'] as bool? ?? false,
      isVaccinated: map['isVaccinated'] as bool? ?? false,
      isVetCleared: map['isVetCleared'] as bool? ?? false,
      isPublishedForAdoption: map['isPublishedForAdoption'] as bool? ?? false,
    );
  }
}
