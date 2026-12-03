# 🐾 Paws & Homes — End-to-End Animal Rescue & Adoption Platform

**Give Every Paw a Home ❤️**

Paws & Homes is a full-stack Flutter Web application that connects stray and shelter animals with loving adopters—covering the entire street-to-home journey from emergency citizen rescue reporting and veterinary recovery tracking to lifestyle-based companion matching and adoption.

---

## ✨ Key Features

* **🚨 Role-Based Rescue & Recovery Pipeline (`Citizen` vs. `Rescuer`):**
  * **Report a Rescue (Citizens):** Upload a photo of an animal in need, specify urgency (`Critical`, `Injured`, `Stray`), location landmarks, and contact details.
  * **Operations & Medical Recovery (Verified Rescuers):** Role-gated workflow moving animals through a 5-stage lifecycle: `Reported` → `Accepted` → `In Recovery` (tracking *Dewormed*, *Vaccinated*, and *Vet Cleared* milestones) → `Ready for Adoption` → `Published` directly to the live adoption catalog.
* **🎯 Companion Matchmaker (Derived State Engine):**
  * Select lifestyle preference chips (**Living Space:** `Apartment` / `House`, **Activity Level:** `Chill` / `Active`, **Experience:** `First-Time Owner`).
  * Automatically computes a **0–100% compatibility score** per animal based on species, weight, age, and vaccination status, re-sorting highest matches to the top in $O(n \log n)$ time.
* **🐶 Explore, Filter & Adopt:**
  * Browse Dogs, Cats, and Birds with species filters, bookmark favourites, view species-specific care tips, and submit validated adoption applications.
* **➕ List a Pet for Adoption:**
  * Validated form with cross-platform image upload (`Uint8List` → Cloudinary) and Cloud Firestore persistence.
* **🔐 Authentication & Dual-Layer Security:**
  * Firebase Authentication (`Sign Up` / `Sign In` with `user` or `rescuer` roles) backed by Cloud Firestore Security Rules enforcing role-based write permissions on the server.

---

## 🛠️ Tech Stack & Architecture

* **Frontend:** Flutter (Web / Cross-Platform) & Dart
* **State Management:** `flutter_riverpod` (`NotifierProvider` for mutable state + derived `Provider` for reactive Matchmaker scoring)
* **Backend & Database:** Firebase Authentication & Cloud Firestore
* **Media Storage:** Cloudinary REST API (unsigned multipart image uploads)
* **Hosting:** Firebase Hosting

### Project Structure

```text
lib/
├── main.dart                     # ProviderScope, Firebase init, MaterialApp & routes
├── routes.dart                   # Named route definitions
├── firebase_options.dart         # Firebase platform configuration
├── models/
│   ├── pet.dart                  # Polymorphic Pet base class (Dog, Cat, Bird)
│   ├── adoption_request.dart     # Adoption application model
│   └── rescue_request.dart       # Immutable rescue lifecycle model (copyWith, toMap/fromMap)
├── providers/
│   ├── matchmaker_provider.dart  # PetListNotifier, MatchPreferencesNotifier & matchedPetsProvider
│   └── rescue_provider.dart      # Rescue state transitions & promotion to adoption feed
├── services/
│   ├── firebase_service.dart     # Auth, role lookup, Firestore CRUD (users, pets, rescues, applications)
│   └── cloudinary_service.dart   # Multipart image upload to Cloudinary
├── screens/
│   ├── home_screen.dart          # Adoption feed, category & Matchmaker chips
│   ├── rescue_screen.dart        # Role-gated Report Rescue & Rescuer Operations tabs
│   ├── auth_screen.dart          # Sign In / Sign Up with role & lifestyle onboarding
│   ├── pet_detail_screen.dart    # Detailed animal profile & care tips
│   ├── adopt_screen.dart         # Validated adoption application form
│   └── applications_screen.dart  # Submitted applications tracker
└── widgets/
    ├── pet_card.dart             # Reusable pet card with % MATCH, NEW & ADOPTED badges
    └── category_chips.dart       # Species filter bar
```
🎯 Vision
To bridge the gap between emergency street rescue and responsible pet adoption—making animal welfare transparent, community-driven, and accessible so every animal finds a safe, permanent home.
Deployed Link : https://paws-and-homes-36f42.web.app


👩‍💻 Author
G Tejaswi — B.Tech CSE (AI & ML)

Adopt love. Give hope. Make a difference. 🐾
