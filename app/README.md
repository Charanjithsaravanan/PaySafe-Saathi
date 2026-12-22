# PaySafe Saathi Android app

This Flutter app checks message text and UPI QR payloads locally with a
rule-based detector. It supports English, Hindi, Telugu, Tamil, Hinglish,
Tanglish, and Tenglish. It does not send message text to the backend or
integrate the experimental ML models.

From this directory, fetch packages, run tests, and launch the app:

```bash
flutter pub get
flutter test
flutter run
```

Build the Android release APK with `flutter build apk --release`. The
app-named APK is written to
`build/app/outputs/flutter-apk/PaySafe-Saathi.apk`.

For the complete architecture, model/data workflow, API and dashboard setup,
and safety limitations, see [the project documentation](../docs/README.md).
