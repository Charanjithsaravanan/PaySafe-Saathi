# PaySafe Saathi

PaySafe Saathi is an offline-first prototype that helps people in India check
suspicious UPI-related messages before authorizing a payment or sharing a PIN.
It supports English, Hindi, Telugu, Tamil, Hinglish, Tanglish, and Tenglish.

The Android app checks message text locally with a rule-based detector and
returns a localized GREEN, AMBER, or RED verdict. The project also contains
synthetic and curated training data, standalone ML experiments, and separate
aggregate-report API and dashboard demos. The trained ML models and reporting
services are not currently connected to mobile inference.

## Project workflow

```mermaid
flowchart LR
    User[Choose language and provide message or QR]
    Phone[Flutter app: on-device rules and verdict]
    Data[Per-language curated examples and synthetic CSV generator]
    Split[Stratified training and synthetic test CSVs]
    ML[Shared scikit-learn baseline or Colab transformer experiment]
    API[Standalone FastAPI aggregate API and SQLite]
    Dashboard[React dashboard]
    User --> Phone
    Data --> Split --> ML
    API --> Dashboard
```

Message text stays on the device and is not sent to the backend. The payment
flow is simulated; this prototype does not connect to a bank, move money, or
collect a real PIN. A GREEN verdict is not proof that a message is legitimate.

## Quick start

Generate the shared training data and stratified evaluation split:

```bash
python3 data/generate_dataset.py
```

Train and evaluate the character n-gram TF-IDF + logistic regression baseline:

```bash
python3 -m venv .venv-ml
source .venv-ml/bin/activate
python -m pip install scikit-learn joblib
python -m ml.baseline
```

Run the Android app and tests:

```bash
cd app
flutter pub get
flutter test
flutter run
```

Build the release APK:

```bash
cd app
flutter build apk --release
```

The build produces `app/build/app/outputs/flutter-apk/PaySafe-Saathi.apk`.
The published build is also available at
[`releases/PaySafe-Saathi.apk`](releases/PaySafe-Saathi.apk) and as a GitHub
Release asset.

## Documentation

See [docs/README.md](docs/README.md) for the architecture and framework
overview, app and data workflows, current dataset counts, API/dashboard setup,
APK install instructions, and project limitations.
