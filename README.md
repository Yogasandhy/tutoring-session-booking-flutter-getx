# Tutor Booking App — Assignment Delivery (Flutter + GetX + Firebase)

SaaS-style 1:1 tutoring booking prototype built with Flutter, GetX, and Firebase (Auth + Firestore). This README is optimized for assignment review: concise, professional, and focused on acceptance criteria and how to run.

## 1) Scope & Key Features
- Roles: Parent and Tutor (role saved in users/{uid}).
- Auth: Email/Password + Google Sign-In.
- Tutor: publish availability (UTC in Firestore, local display) with validations:
  - Start ≥ 24h dari sekarang, End > Start, single-seat (capacity = 1).
- Parent: search tutors, book slot, cancel, rebook.
- Realtime: bookings (Parent), sessions (Tutor), availability (Tutor Detail).
- UX: icon-only actions (close/reopen/delete) + confirmations + snackbars.
- Offline cache (read-only): Tutors, Profile, Last Bookings (≤20 items) via Hive.
- Theming: Material 3 + Poppins; light/dark persisted (get_storage).

## 2) How to Run (Quick Start)
Prerequisites: Flutter SDK, Firebase project (Auth + Firestore enabled).

Android/iOS/Web config:
- Android: place `android/app/google-services.json`.
- iOS: add `ios/Runner/GoogleService-Info.plist`.
- Web: ensure Firebase config in `web/index.html` (if used).

Commands:
```powershell
flutter pub get
flutter run
```

Tests & static checks:
```powershell
flutter test
flutter analyze
```

## 3) Google Sign‑In (Android) — SHA Notes
Jika menjalankan dari repo ini di mesin lain, Google Sign‑In memerlukan SHA‑1/SHA‑256 dari keystore yang digunakan untuk build.
- Dapatkan fingerprint:
  ```powershell
  # dari folder android
  .\gradlew signingReport
  ```
- Tambahkan SHA‑1/256 di Firebase Console → Project Settings → Android app.
- Download ulang `google-services.json` dan replace di `android/app`, lalu:
  ```powershell
  flutter clean
  flutter pub get
  flutter run
  ```

Alternatif: gunakan shared debug keystore tim (satu fingerprint untuk semua dev) atau kirimkan APK/AAB release ke reviewer.

## 4) Acceptance Criteria Coverage
- [x] Login (Email/Password) + Google Sign-In; role Parent/Tutor disimpan.
- [x] Tutor publish availability; Parent melihat dan membuat booking.
- [x] Satu slot untuk satu booking; slot otomatis closed setelah booking.
- [x] Cancel/Rebook; reopen availability saat applicable.
- [x] Realtime lists (snapshots) untuk bookings/sessions/availability.
- [x] Validasi: publish ≥24h, End > Start; feedback UI jelas.
- [x] Client-side sorting/filtering (tanpa composite indexes).
- [x] Offline cache (tutors, profile, last bookings) untuk first paint/offline.
- [x] Basic tests: cache + controllers (lihat folder `test/`).

## 5) Architecture (At a Glance)
- State/DI/Routing: GetX.
- Data: `FirestoreService` (CRUD) → Repositories → Models.
- Controllers: `AuthController`, `TutorController`, `BookingController`.
- Offline cache: `HiveCacheService` (tutors, user, bookings[≤20]).
- Theming: `ThemeController` + get_storage.

Firestore data model (ringkas):
- users/{uid}, tutors/{tutorId}, tutors/{tutorId}/availability/{windowId}
- sessions/{sessionId}, bookings/{bookingId}
Timestamps disimpan UTC; UI menampilkan lokal.

## 6) Security & Notes
- Tidak ada service account atau private key di repo. `google-services.json` aman untuk client.
- Firestore rules: gunakan aturan minimal yang mengharuskan `request.auth != null` (disederhanakan untuk demo).
- Asumsi: single-seat booking; sorting/filtering di client untuk kesederhanaan setup.

## 7) Demo Flow (Singkat)
1) Tutor → Publish Availability → Sessions update realtime.
2) Parent → Tutors → pilih slot → Book → My Bookings update realtime.
3) Cancel/Rebook mengubah status booking dan availability sesuai aturan.

— End of README —

