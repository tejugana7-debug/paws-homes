import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/adoption_request.dart';
import '../models/pet.dart';
import '../models/rescue_request.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
    required String city,
    String phone = '',
    String livingSpace = 'Apartment',
    String activityLevel = 'Chill',
    bool isFirstTimeOwner = false,
    String role = 'user', // 'user' or 'rescuer'
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );

    await credential.user?.updateDisplayName(name.trim());

    await _db.collection('users').doc(credential.user!.uid).set({
      'uid': credential.user!.uid,
      'name': name.trim(),
      'email': email.trim(),
      'city': city.trim(),
      'phone': phone.trim(),
      'livingSpace': livingSpace,
      'activityLevel': activityLevel,
      'isFirstTimeOwner': isFirstTimeOwner,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    final doc = await _db.collection('users').doc(uid).get();
    return doc.data();
  }

  Future<String> getUserRole() async {
    final profile = await getUserProfile();
    return (profile?['role'] as String?) ?? 'user';
  }

  Future<void> saveAdoptionApplication(AdoptionRequest request) async {
    final user = _auth.currentUser;
    await _db.collection('applications').add({
      'userId': user?.uid ?? 'guest',
      'userEmail': user?.email ?? '',
      'petId': request.petId,
      'petName': request.petName,
      'applicantName': request.fullName,
      'phone': request.phone,
      'reason': request.reason,
      'status': 'Pending',
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveListedPet(Pet pet) async {
    await _db.collection('pets').doc(pet.id).set({
      'id': pet.id,
      'name': pet.name,
      'type': pet.type,
      'breed': pet.breed,
      'ageInYears': pet.ageInYears,
      'gender': pet.gender,
      'weightKg': pet.weightKg,
      'imagePath': pet.imagePath,
      'description': pet.description,
      'isVaccinated': pet.isVaccinated,
      'isNew': pet.isNew,
      'listedBy': _auth.currentUser?.uid ?? 'guest',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> createRescueRequest(RescueRequest rescue) async {
    await _db.collection('rescues').doc(rescue.id).set({
      ...rescue.toMap(),
      'reportedBy': _auth.currentUser?.uid ?? 'guest',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateRescueRequest(RescueRequest rescue) async {
    await _db.collection('rescues').doc(rescue.id).update(rescue.toMap());
  }

  Future<List<RescueRequest>> fetchRescueRequests() async {
    final snapshot = await _db
        .collection('rescues')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => RescueRequest.fromMap(doc.data()))
        .toList();
  }
}
