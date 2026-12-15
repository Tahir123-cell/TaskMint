# What You Need to Add Manually (Setup & Next Steps)

Your TaskMint project works **100% offline right now** on Android and Web without any extra setup. Just extract the ZIP into your Flutter project folder and run `flutter pub get` then `flutter run`.

When you are ready to connect live cloud services or publish to Google Play, complete these manual items (which require your own accounts, secrets, and decisions per SAS Section 1):

## 1. Platform Folders (If Missing)
This ZIP contains `lib/`, `web/`, `test/`, `firebase/`, `docs/`, `pubspec.yaml`, and `pubspec.lock`.
If you are extracting into a brand-new folder instead of pasting into your existing Flutter project, run:
```bash
flutter create . --platforms=android,web
```
(This creates the `android/` folder without overwriting your `lib/` code.)

## 2. Android Application / Package ID (SAS D-01)
Before registering Firebase:
- Choose your unique reverse-domain package ID (e.g., `com.yourname.taskmint`).
- Update `applicationId` in `android/app/build.gradle` (or `build.gradle.kts`).

## 3. Firebase Authentication + Cloud Firestore Sync
1. Create a Firebase project at https://console.firebase.google.com/
2. Enable **Email/Password** and **Google Sign-In** in Firebase Auth.
3. Add packages in `pubspec.yaml`:
   ```bash
   flutter pub add firebase_core firebase_auth cloud_firestore google_sign_in
   ```
4. Install FlutterFire CLI and run:
   ```bash
   flutterfire configure
   ```
5. Deploy the ready-made security rules included in this ZIP:
   - `firebase/firestore.rules`
   - `firebase/firestore.indexes.json`
6. For Google Sign-In on Android, add your debug/release **SHA-1 fingerprint** in Firebase Console -> Project Settings -> Android App.

## 4. Local Device Notifications (Optional)
1. Add `flutter_local_notifications` and `timezone` via `flutter pub add`.
2. Add `POST_NOTIFICATIONS` permission in `android/app/src/main/AndroidManifest.xml`.
3. Trigger notification scheduling whenever `upsertTask` or `upsertEvent` saves a `reminderAt` timestamp.

## 5. Live AI Study Planner Backend (SAS D-02)
- Never put an API key inside Flutter `lib/` code.
- Create a Firebase Cloud Function or FastAPI endpoint that verifies the Firebase Auth token and calls your chosen LLM provider.
- Wire `AiPlannerScreen` to call that authenticated endpoint (the consent toggle and local deterministic fallback are already built).

## 6. Play Store Release Checklist (SAS D-08)
- Add custom app launcher icons (`flutter_launcher_icons`).
- Host your Privacy Policy URL and support email.
- Configure Android release keystore signing in `android/key.properties`.
