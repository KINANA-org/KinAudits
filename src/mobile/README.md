# Retail Audit – surveyor app (Flutter)

Replaces the Titanium Alloy app. Talks to `KinAudits.Api` under `/api/mobile` (see `docs/business-rules/01-mobile-field-survey.md`).

## One-time setup (Windows)

1. Install the Flutter SDK (stable channel) and add its `bin` folder to `PATH`.
2. Install Android Studio, then in its SDK Manager install an Android SDK, the command-line tools and an emulator image.
3. Run `flutter doctor --android-licenses` and then `flutter doctor` until the Android lines are green.
4. Generate the platform folders (only once; they are not in git yet):

```powershell
cd src/mobile
flutter create . --platforms=android,ios --org com.kinana.retailaudit
flutter pub get
```

5. In `android/app/src/main/AndroidManifest.xml` add the `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` permissions.
   For a local `http://` API also add `android:usesCleartextTraffic="true"` to `<application>` (debug only; production uses HTTPS on IIS).
   iOS needs `NSLocationWhenInUseUsageDescription` in `Info.plist`.

## Run against the local API

* Start the API (`dotnet run --project src/backend/KinAudits.Api -- --urls http://0.0.0.0:5080 --environment Development`).
* Android emulator: the default `API_BASE_URL` is `http://10.0.2.2:5080`, which is the host PC seen from the emulator.

```powershell
flutter run --dart-define=APP_VERSION=4
```

* Real phone on the same Wi-Fi: use the PC's LAN address and allow port 5080 in Windows Firewall.

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:5080 --dart-define=APP_VERSION=4
```

* Sign in with a **surveyor**: an active employee with the Surveyors role. Create one, or reset an existing surveyor's password, in the web portal under People → Employees.

## Notes

* `APP_VERSION` must equal `Mobile:RequiredAppVersion` in the API appsettings.
* Finished visits are stored in `VISITS_RESULTS/` and resent automatically (idempotent `submissionId`).
* Release build: `flutter build apk --release --dart-define=API_BASE_URL=https://<server> --dart-define=APP_VERSION=4`.
