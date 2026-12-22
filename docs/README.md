# PaySafe Saathi

![PaySafe Saathi logo](../app/assets/brand/paysafe_saathi_logo.png)

PaySafe Saathi is an offline-first prototype that helps people in India pause
and check suspicious UPI-related messages before they authorize a payment or
share a PIN. It is designed for English, Hindi, Telugu, Tamil, and
transliterated Hinglish, Tanglish, and Tenglish.

The central safety and privacy goal is simple: **message text is assessed on
the phone and is not sent to a server.** The app gives a GREEN, AMBER, or RED
verdict with a short reason in the selected language. It is a safety aid, not
a bank service or a guarantee that a message is safe.

## What the prototype does

- Accepts pasted or shared text and payment QR content for a local check.
- Applies an on-device rules engine for UPI collect requests, suspicious
  account/payment claims and actions, lookalike brands, shortened links,
  malformed UPI payloads, urgency, and unusual delivery reply requests.
- Shows the result and triggered warning signs; supports spoken verdicts.
- Demonstrates a simulated UPI checkpoint. It does not submit a payment or
  request a real PIN.
- Includes separate, runnable ML experiments, an aggregate-report API, and a
  dashboard. These components are not currently connected to app inference
  or to automatic mobile reporting.

## User journey

1. **Choose a language.** Select English, Hindi, Telugu, Tamil, Hinglish,
   Tanglish, or Tenglish. The supplied PaySafe Saathi logo appears in the app
   and as the Android launcher icon.
2. **Bring in a message.** Paste it, share it from another app, or scan a UPI
   payment QR code.
3. **Check on-device.** The Flutter app sends the content to its local rules
   engine. No network request is needed to score a message.
4. **Review the verdict.** The app displays GREEN, AMBER, or RED, a localized
   reason, and the warning signs it detected. Users should independently
   verify payment requests, even when a message is GREEN.
5. **Use the mock checkpoint.** The demo payment flow shows how a warning can
   appear before a simulated PIN step; it never handles a real PIN or moves
   money.

## Architecture and frameworks

```mermaid
flowchart TB
    Person[User]
    subgraph Phone["Android phone · private, offline message checks"]
        UI[Flutter / Dart app]
        Input[Paste · share · scan QR]
        Assess[Risk assessor]
        Rules[On-device rules engine]
        Verdict[Localized GREEN · AMBER · RED result]
        Mock[Simulated UPI checkpoint]
        Person --> UI
        UI --> Input --> Assess --> Rules --> Assess --> Verdict
        Verdict --> UI
        UI --> Mock
    end

    subgraph Training["Offline model experimentation · separate from app inference"]
        Curated[Six per-language curated CSVs]
        Generator[Python synthetic-data generator]
        Splits[dataset.csv · train.csv · test.csv]
        Baseline[scikit-learn character TF-IDF + logistic regression]
        Notebook[Colab MuRIL fine-tuning and TFLite export]
        Curated --> Generator --> Splits
        Splits --> Baseline
        Splits --> Notebook
    end

    subgraph DemoServices["Standalone aggregate-monitoring demo"]
        API[FastAPI aggregate-report API]
        DB[(SQLite)]
        Dashboard[React · Vite · Recharts dashboard]
        API --> DB
        Dashboard -->|GET stats and blocklist| API
        Reporter[Manual/API report with category metadata]
        Reporter -->|No message text| API
    end
```

### Framework and component responsibilities

| Component | Frameworks and libraries | Responsibility and current boundary |
|---|---|---|
| Android app | Flutter, Dart, `mobile_scanner`, `flutter_tts`, `receive_sharing_intent` | Local rule-based message and QR checks, language selection, warnings, and simulated payment checkpoint. No TFLite runtime is currently integrated. |
| Data and baseline | Python, CSV, scikit-learn, joblib | Generate balanced synthetic examples, maintain language-separated curated scam corpora, train and evaluate a shared character n-gram baseline. |
| Transformer experiment | Google Colab, TensorFlow/Keras, Hugging Face MuRIL; DistilBERT fallback in the notebook | Fine-tuning, evaluation, and quantized TFLite export experiment. The exported model is not loaded by the current Flutter app. |
| Reporting API | FastAPI, Pydantic, SQLite | Accept aggregate report metadata and serve health, statistics, and demo blocklist endpoints. It is independently runnable and has no mobile reporting integration. |
| Dashboard | React, Vite, Recharts | Display API statistics and blocklist data; polls the API periodically. |

### Repository map

| Path | Contents |
|---|---|
| `app/` | Flutter application, Android configuration, launcher logo assets, and Dart tests. |
| `data/curated/` | One curated scam CSV per supplied language: Hindi, Hinglish, Tamil, Tanglish, Telugu, and Tenglish. |
| `data/generate_dataset.py` | Synthetic message generation and stratified train/test split creation. |
| `data/dataset.csv` | Full generated dataset, including rows assigned to both splits. |
| `data/train.csv`, `data/test.csv` | Reproducible model training and synthetic evaluation splits. |
| `ml/baseline.py`, `ml/baseline.joblib` | Shared scikit-learn baseline training/evaluation script and saved model. |
| `ml/train_muril.ipynb` | Colab notebook for transformer fine-tuning, evaluation, conversion, and TFLite checks. |
| `backend/` | FastAPI service, SQLite setup, and dependency list. |
| `dashboard/` | React/Vite dashboard source and npm configuration. |
| `docs/README.md` | Project purpose, architecture, workflows, setup, and limitations. |

## Data and model workflow

### Labels and examples

All CSV files use the columns `text`, `language`, `label`, and `scam_type`.
The generated scam families cover collect requests, KYC expiry, prizes,
fake refunds, account blocks, and lookalike links. Safe families cover
transaction alerts, OTP notices, and delivery updates. Curated examples may
also use `other_scam` for suspicious offers or claims that do not fit a
specific family.

The six files under `data/curated/` each contain 50 supplied scam examples
(300 total). These files stay separate for inspection and language-specific
app regression tests, then are combined for the shared model's training data.
English has synthetic examples; it does not have a supplied curated file.

### Split policy and current generated data

Run the generator from the repository root:

```bash
python3 data/generate_dataset.py
```

With the default seed and settings, the generator creates 120 synthetic scam
and 120 synthetic safe examples for each of the seven languages. It stratifies
these synthetic examples by language and class into an 80/20 split. The 300
curated scam examples and an equal number of generated safe examples are
added to training only; they are not used in the test set.

The current default output contains **2,280 rows**:

- `data/train.csv`: 1,944 rows, including the curated examples.
- `data/test.csv`: 336 synthetic rows, 48 per language and 24 per class in
  each language.
- `data/dataset.csv`: all train and test rows together.

English has 120 scam and 120 safe examples in the complete dataset. Each of
the other six languages has 170 scam and 170 safe examples after training
augmentation.

### Shared scikit-learn baseline

The baseline uses character n-gram TF-IDF features with logistic regression.
It trains on `train.csv`, reports precision, recall, F1, and false-positive
rate for each language on `test.csv`, prints an additional scam-type-held-out
check, and writes `ml/baseline.joblib`.

The synthetic row-split can score deceptively well because training and test
rows are generated from related templates. The scam-type-held-out check is a
more demanding diagnostic and currently shows poor generalization. Neither
metric should be presented as real-world accuracy. The joblib model is an
experiment, not the app's runtime detector.

### MuRIL / TFLite experiment

`ml/train_muril.ipynb` is intended for Google Colab with a T4 GPU. It loads the
same CSV splits, fine-tunes and evaluates a multilingual transformer, reports
metrics per language, attempts dynamic-range and full-integer TFLite
quantization, and checks converted-model predictions against the original.
The notebook includes a DistilBERT fallback if MuRIL conversion fails or the
quantized artifact exceeds the configured size threshold. Exported files are
experimental outputs and are not currently integrated into the app.

## Runtime workflow

The Flutter app is the only component that currently makes scam/safe
decisions for the user. At runtime, message text flows from the app UI into
the local risk assessor and rules engine, then returns to the UI as a verdict.
It does not call the baseline, transformer notebook, or backend API.

The backend and dashboard are a separate monitoring demonstration:

1. A report client submits aggregate metadata such as region, scam category,
   language, and count to `POST /report`.
2. FastAPI validates and stores the aggregate in SQLite.
3. The dashboard reads `GET /stats` and `GET /blocklist` and refreshes about
   every ten seconds.

The mobile app does **not** submit these reports. The backend rejects message
text and does not determine or verify a reporter's region. Seeded dashboard
values are illustrative demo data.

## Requirements

- Python 3.10 or later for data generation and the backend.
- Python with scikit-learn and joblib for the baseline.
- Node.js 18 or later and npm for the dashboard.
- Flutter SDK 3.7 or later, Android SDK, and a connected device or emulator for
  Android development and builds.
- Google Colab with a T4 GPU for the MuRIL notebook.

## Run and test

Run commands from the repository root unless a different directory is shown.

### Generate data and train/evaluate the baseline

```bash
python3 data/generate_dataset.py
python3 -m venv .venv-ml
source .venv-ml/bin/activate
python -m pip install scikit-learn joblib
python -m ml.baseline
```

Quick data check:

```bash
python - <<'PY'
import csv
from pathlib import Path

for name in ("dataset.csv", "train.csv", "test.csv"):
    with (Path("data") / name).open(encoding="utf-8", newline="") as source:
        rows = list(csv.DictReader(source))
    print(f"{name}: {len(rows)} rows")
PY
```

### Run the Flutter app

```bash
cd app
flutter pub get
flutter test
flutter run
```

The regression tests cover all curated scam examples for the six supplied
languages and confirm the synthetic safe test examples remain GREEN.

### Build and install the Android APK

```bash
cd app
flutter build apk --release
```

The build produces the standard Flutter output and an app-named copy:

- `app/build/app/outputs/flutter-apk/app-release.apk`
- `app/build/app/outputs/flutter-apk/PaySafe-Saathi.apk`

The published APK is also checked in at
[`releases/PaySafe-Saathi.apk`](../releases/PaySafe-Saathi.apk) and attached to
the GitHub Release. It is about 65 MB and increases the repository clone size.
The installed launcher label is **PaySafe Saathi**. Install from the `app/`
directory on a connected Android device with:

```bash
adb install -r build/app/outputs/flutter-apk/PaySafe-Saathi.apk
```

### Run the aggregate API and dashboard

Start the API in one terminal:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
uvicorn main:app --reload
```

The API is available at `http://localhost:8000`; interactive documentation is
at `http://localhost:8000/docs`. Quick health check:

```bash
curl http://localhost:8000/health
curl http://localhost:8000/stats
curl http://localhost:8000/blocklist
```

Start the dashboard in another terminal:

```bash
cd dashboard
npm install
npm run dev
```

Open the Vite URL (usually `http://localhost:5173`). The dashboard defaults to
the API at `http://localhost:8000`; override it with
`VITE_API_BASE_URL=http://localhost:8000 npm run dev` when needed. Create the
production bundle with `npm run build`.

## API fields

The report API accepts aggregate metadata only: `region`, `scam_type`,
`language`, and `count`. It rejects extra fields such as message text. Allowed
scam categories are `collect_request`, `kyc_expiry`, `prize`, `fake_refund`,
`account_block`, `lookalike_link`, and `other_scam`. Supported report
languages are English, Hindi, Telugu, Tamil, Hinglish, Tanglish, and Tenglish.

For a local API check, submit an aggregate from a separate terminal:

```bash
curl -X POST http://localhost:8000/report \
  -H 'Content-Type: application/json' \
  -d '{"region":"Delhi","scam_type":"collect_request","language":"Hindi","count":1}'
```

## Limitations and safety boundaries

- This is a hackathon MVP. The synthetic and curated datasets are not a
  representative real-world corpus, and reported model results do not prove
  real-world detection accuracy.
- The current Flutter application uses rules, not a trained ML or TFLite
  model. Training artifacts are separate experiments until explicitly
  integrated and validated on-device.
- The rules engine can miss scams or warn on safe messages. A GREEN verdict
  is not proof that a message or payment is legitimate.
- QR scanning, share-sheet support, and speech output depend on the Android
  device, permissions, and installed speech voices.
- The payment flow is simulated; the app is not connected to a bank or UPI
  payment rail and must not collect a real PIN.
- The mobile app does not send reports to the backend. The backend/dashboard
  are standalone demos; seeded data is illustrative and not threat
  intelligence.
- The demo report API has no authentication, rate limiting, or production
  hardening. Do not expose it publicly.
