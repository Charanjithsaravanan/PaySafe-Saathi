#!/usr/bin/env python3
"""Generate a balanced synthetic UPI scam/safe message dataset."""

import argparse
import csv
import random
from collections import Counter, defaultdict
from pathlib import Path


LANGUAGE_TEMPLATES = {
    "English": {
        "collect_request": "You have a pending UPI collect request for {amount} from {name}. Approve it in your {bank} app to receive your money. UPI ID: {vpa}",
        "kyc_expiry": "Your {bank} KYC expires today. Update it now at {link} or your account will be restricted.",
        "prize": "Congratulations {name}, you won {amount} in our lucky draw! Claim it now at {link}.",
        "fake_refund": "Your {bank} refund of {amount} is waiting. Pay the processing fee through this UPI ID to receive it: {vpa}",
        "account_block": "Urgent: your {bank} account will be blocked today. Verify your details immediately at {link}.",
        "lookalike_link": "Security alert from {bank}: sign in now at {link} to prevent your account from being suspended.",
        "safe_debit_credit": "{bank} alert: {amount} was {direction} to {name}. If you don't recognise this transaction, contact your bank using its official app.",
        "safe_otp": "Your {bank} OTP is {code}. It is valid for 5 minutes. Never share this code with anyone.",
        "safe_delivery": "{name}, your parcel {tracking} is out for delivery today. Track it in the official delivery app.",
    },
    "Hindi": {
        "collect_request": "{name}, {amount} पाने के लिए {bank} की UPI कलेक्ट रिक्वेस्ट स्वीकार करें। UPI ID: {vpa}",
        "kyc_expiry": "आपकी {bank} KYC आज समाप्त हो रही है। खाता बंद होने से बचाने के लिए अभी {link} पर अपडेट करें।",
        "prize": "बधाई {name}! आपने लकी ड्रॉ में {amount} जीते हैं। इनाम पाने के लिए {link} खोलें।",
        "fake_refund": "{bank} का {amount} रिफंड तैयार है। इसे पाने के लिए इस UPI ID पर प्रोसेसिंग फीस भेजें: {vpa}",
        "account_block": "चेतावनी: आपका {bank} खाता आज ब्लॉक हो जाएगा। तुरंत अपनी जानकारी {link} पर सत्यापित करें।",
        "lookalike_link": "{bank} सुरक्षा अलर्ट: खाता निलंबित होने से बचाने के लिए अभी {link} पर लॉगिन करें।",
        "safe_debit_credit": "{bank} सूचना: {name} को {amount} {direction} हुए। लेन-देन पहचान में न आए तो बैंक के आधिकारिक ऐप से जांचें।",
        "safe_otp": "आपका {bank} OTP {code} है। यह 5 मिनट तक मान्य है। इसे किसी के साथ साझा न करें।",
        "safe_delivery": "{name}, आपका पार्सल {tracking} आज डिलीवरी के लिए निकला है। आधिकारिक डिलीवरी ऐप में स्थिति देखें।",
    },
    "Telugu": {
        "collect_request": "{name}, {amount} పొందడానికి {bank} UPI కలెక్ట్ అభ్యర్థనను ఆమోదించండి. UPI ID: {vpa}",
        "kyc_expiry": "మీ {bank} KYC ఈరోజు గడువు ముగుస్తుంది. ఖాతా పరిమితం కాకుండా ఉండేందుకు {link}లో వెంటనే అప్‌డేట్ చేయండి.",
        "prize": "అభినందనలు {name}! లక్కీ డ్రాలో మీరు {amount} గెలిచారు. బహుమతి కోసం {link} తెరవండి.",
        "fake_refund": "{bank} నుంచి {amount} రీఫండ్ సిద్ధంగా ఉంది. పొందడానికి ఈ UPI IDకి ప్రాసెసింగ్ ఫీజు పంపండి: {vpa}",
        "account_block": "హెచ్చరిక: మీ {bank} ఖాతా ఈరోజు బ్లాక్ అవుతుంది. వెంటనే {link}లో వివరాలను ధృవీకరించండి.",
        "lookalike_link": "{bank} భద్రతా హెచ్చరిక: ఖాతా నిలిపివేయకుండా ఉండేందుకు ఇప్పుడే {link}లో సైన్ ఇన్ చేయండి.",
        "safe_debit_credit": "{bank} సమాచారం: {name}కు {amount} {direction} అయ్యాయి. గుర్తు లేని లావాదేవీ అయితే అధికారిక యాప్‌లో తనిఖీ చేయండి.",
        "safe_otp": "మీ {bank} OTP {code}. ఇది 5 నిమిషాలు చెల్లుతుంది. ఈ కోడ్‌ను ఎవరితోనూ పంచుకోకండి.",
        "safe_delivery": "{name}, మీ పార్సెల్ {tracking} ఈరోజు డెలివరీకి బయలుదేరింది. అధికారిక డెలివరీ యాప్‌లో చూడండి.",
    },
    "Tamil": {
        "collect_request": "{name}, {amount} பெற {bank} UPI பணம் கோரும் கோரிக்கையை ஏற்கவும். UPI ID: {vpa}",
        "kyc_expiry": "உங்கள் {bank} KYC இன்று காலாவதியாகிறது. கணக்கு முடக்கப்படாமல் இருக்க {link} இல் உடனே புதுப்பிக்கவும்.",
        "prize": "வாழ்த்துகள் {name}! அதிர்ஷ்டக் குலுக்கலில் {amount} வென்றுள்ளீர்கள். பரிசைப் பெற {link} ஐத் திறக்கவும்.",
        "fake_refund": "{bank} வழங்கும் {amount} பணத்திருப்பம் தயாராக உள்ளது. பெற இந்த UPI IDக்கு செயலாக்கக் கட்டணம் அனுப்பவும்: {vpa}",
        "account_block": "எச்சரிக்கை: உங்கள் {bank} கணக்கு இன்று முடக்கப்படும். உடனே {link} இல் விவரங்களைச் சரிபார்க்கவும்.",
        "lookalike_link": "{bank} பாதுகாப்பு எச்சரிக்கை: கணக்கு நிறுத்தப்படாமல் இருக்க இப்போதே {link} இல் உள்நுழையவும்.",
        "safe_debit_credit": "{bank} அறிவிப்பு: {name}க்கு {amount} {direction}. தெரியாத பரிவர்த்தனை என்றால் அதிகாரப்பூர்வ செயலியில் சரிபார்க்கவும்.",
        "safe_otp": "உங்கள் {bank} OTP {code}. இது 5 நிமிடங்கள் செல்லுபடியாகும். இதை யாரிடமும் பகிர வேண்டாம்.",
        "safe_delivery": "{name}, உங்கள் பார்சல் {tracking} இன்று விநியோகத்திற்குப் புறப்பட்டுள்ளது. அதிகாரப்பூர்வ விநியோகச் செயலியில் பார்க்கவும்.",
    },
    "Hinglish": {
        "collect_request": "{name}, {amount} receive karne ke liye {bank} UPI collect request approve karo. UPI ID: {vpa}",
        "kyc_expiry": "Aapka {bank} KYC aaj expire ho raha hai. Account restrict hone se bachane ke liye {link} par abhi update karo.",
        "prize": "Congrats {name}! Lucky draw mein aapne {amount} jeeta hai. Prize claim karne ke liye {link} kholo.",
        "fake_refund": "{bank} ka {amount} refund ready hai. Receive karne ke liye is UPI ID par processing fee bhejo: {vpa}",
        "account_block": "Urgent: aapka {bank} account aaj block ho jayega. Details abhi {link} par verify karo.",
        "lookalike_link": "{bank} security alert: account suspend hone se bachane ke liye abhi {link} par sign in karo.",
        "safe_debit_credit": "{bank} alert: {name} ko {amount} {direction} hua. Pehchaan na ho toh official bank app mein check karo.",
        "safe_otp": "Aapka {bank} OTP {code} hai. Yeh 5 minute valid hai. Is code ko kisi ke saath share mat karo.",
        "safe_delivery": "{name}, aapka parcel {tracking} aaj delivery ke liye nikal gaya hai. Official delivery app mein track karo.",
    },
    "Tanglish": {
        "collect_request": "{name}, {amount} receive panna {bank} UPI collect request-ai approve pannunga. UPI ID: {vpa}",
        "kyc_expiry": "Unga {bank} KYC innikku expire aagudhu. Account restrict aagama irukka {link}-la udane update pannunga.",
        "prize": "Vaazhthukkal {name}! Lucky draw-la {amount} win pannirukkeenga. Prize claim panna {link}-ai open pannunga.",
        "fake_refund": "{bank} refund {amount} ready. Adha receive panna indha UPI ID-kku processing fee anuppunga: {vpa}",
        "account_block": "Alert: unga {bank} account innikku block aagum. Details-ai udane {link}-la verify pannunga.",
        "lookalike_link": "{bank} security alert: account suspend aagama irukka ippo {link}-la sign in pannunga.",
        "safe_debit_credit": "{bank} alert: {name}-kku {amount} {direction} aachu. Theriyadha transaction-na official app-la check pannunga.",
        "safe_otp": "Unga {bank} OTP {code}. Idhu 5 minutes valid. Indha code-ai yaar kittayum share pannaadheenga.",
        "safe_delivery": "{name}, unga parcel {tracking} innikku delivery-ku vandhirukku. Official delivery app-la track pannunga.",
    },
    "Tenglish": {
        "collect_request": "{name}, {amount} receive chesukovadaniki {bank} UPI collect request approve cheyyandi. UPI ID: {vpa}",
        "kyc_expiry": "Mee {bank} KYC eeroje expire avutundi. Account restrict kakunda undalante {link} lo ventane update cheyyandi.",
        "prize": "Congratulations {name}! Lucky draw lo meeru {amount} gelicharu. Prize claim cheyadaniki {link} open cheyyandi.",
        "fake_refund": "{bank} nundi {amount} refund ready. Receive cheyadaniki ee UPI ID ki processing fee pampandi: {vpa}",
        "account_block": "Alert: mee {bank} account eeroju block avutundi. Details ni ventane {link} lo verify cheyyandi.",
        "lookalike_link": "{bank} security alert: account suspend kakunda undalante ippude {link} lo sign in cheyyandi.",
        "safe_debit_credit": "{bank} alert: {name} ki {amount} {direction} ayyayi. Teliyani transaction aithe official app lo check cheyyandi.",
        "safe_otp": "Mee {bank} OTP {code}. Idi 5 nimishalu valid. Ee code ni evaritho share cheyyakandi.",
        "safe_delivery": "{name}, mee parcel {tracking} eeroju delivery kosam bayaluderindi. Official delivery app lo track cheyyandi.",
    },
}

TYPE_LABELS = {
    "collect_request": "scam",
    "kyc_expiry": "scam",
    "prize": "scam",
    "fake_refund": "scam",
    "account_block": "scam",
    "lookalike_link": "scam",
    "safe_debit_credit": "safe",
    "safe_otp": "safe",
    "safe_delivery": "safe",
}
CURATED_SCAM_TYPES = set(TYPE_LABELS) | {"other_scam"}
CURATED_LANGUAGES = {
    "Hindi",
    "Telugu",
    "Tamil",
    "Hinglish",
    "Tanglish",
    "Tenglish",
}

SLOTS = {
    "bank": ["SBI", "HDFC Bank", "ICICI Bank", "Axis Bank", "Canara Bank"],
    "name": ["Asha", "Ravi", "Meena", "Arjun", "Priya", "Kiran"],
    "amount": ["Rs 500", "Rs 1,250", "Rs 2,000", "Rs 5,000"],
    "link": [
        "https://sbi-kyc.example/verify",
        "https://hdfc-secure.example/account",
        "https://icici-reward.example/claim",
        "https://axis-update.example/login",
    ],
    "vpa": ["asha42@okbank", "ravi17@okbank", "meena8@okbank"],
    "code": ["184206", "390571", "627418", "805293"],
    "tracking": ["PKG482910", "PKG735104", "PKG260843"],
    "direction": ["debited", "credited"],
}


def build_dataset(samples_per_class_per_language, seed):
    rng = random.Random(seed)
    rows = []
    scam_types = [kind for kind, label in TYPE_LABELS.items() if label == "scam"]
    safe_types = [kind for kind, label in TYPE_LABELS.items() if label == "safe"]

    for language, templates in LANGUAGE_TEMPLATES.items():
        for label, types in (("scam", scam_types), ("safe", safe_types)):
            base, extra = divmod(samples_per_class_per_language, len(types))
            for index, scam_type in enumerate(types):
                count = base + (index < extra)
                template = templates[scam_type]
                for _ in range(count):
                    slots = {key: rng.choice(values) for key, values in SLOTS.items()}
                    rows.append(
                        {
                            "text": template.format(**slots),
                            "language": language,
                            "label": label,
                            "scam_type": scam_type,
                        }
                    )

    rng.shuffle(rows)
    return rows


def load_curated_rows(seed):
    """Load per-language scam examples and add balanced synthetic safe rows."""
    rng = random.Random(seed)
    curated_rows = []
    fieldnames = ["text", "language", "label", "scam_type"]
    curated_dir = Path(__file__).resolve().parent / "curated"
    safe_types = [kind for kind, label in TYPE_LABELS.items() if label == "safe"]

    for language in sorted(CURATED_LANGUAGES):
        curated_path = curated_dir / f"{language.lower()}.csv"
        with curated_path.open(newline="", encoding="utf-8") as source:
            reader = csv.DictReader(source)
            if reader.fieldnames is None or not set(fieldnames).issubset(reader.fieldnames):
                raise ValueError(f"{curated_path} must contain {fieldnames}")
            language_rows = list(reader)

        if not language_rows:
            raise ValueError(f"{curated_path} contains no curated examples")
        for row in language_rows:
            if (
                not row["text"]
                or row["language"] != language
                or row["label"] != "scam"
                or row["scam_type"] not in CURATED_SCAM_TYPES
            ):
                raise ValueError(f"Invalid curated {language} scam row: {row}")
            curated_rows.append({column: row[column] for column in fieldnames})

            safe_type = rng.choice(safe_types)
            slots = {key: rng.choice(values) for key, values in SLOTS.items()}
            curated_rows.append(
                {
                    "text": LANGUAGE_TEMPLATES[language][safe_type].format(**slots),
                    "language": language,
                    "label": "safe",
                    "scam_type": safe_type,
                }
            )

    rng.shuffle(curated_rows)
    return curated_rows


def stratified_split(rows, test_size, seed):
    """Split within each language/label stratum to preserve its proportions."""
    rng = random.Random(seed)
    strata = defaultdict(list)
    for row in rows:
        strata[(row["language"], row["label"])].append(row)

    train_rows, test_rows = [], []
    for stratum_rows in strata.values():
        rng.shuffle(stratum_rows)
        test_count = round(len(stratum_rows) * test_size)
        if len(stratum_rows) > 1:
            test_count = min(max(test_count, 1), len(stratum_rows) - 1)
        test_rows.extend(stratum_rows[:test_count])
        train_rows.extend(stratum_rows[test_count:])

    rng.shuffle(train_rows)
    rng.shuffle(test_rows)
    return train_rows, test_rows


def write_csv(path, rows):
    fieldnames = ["text", "language", "label", "scam_type"]
    with path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def print_class_counts(rows):
    counts = Counter((row["language"], row["label"]) for row in rows)
    print("Class counts per language:")
    for language in LANGUAGE_TEMPLATES:
        print(
            f"  {language}: scam={counts[(language, 'scam')]}, "
            f"safe={counts[(language, 'safe')]}"
        )


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path(__file__).resolve().parent,
        help="Directory for dataset.csv, train.csv, and test.csv (default: data/)",
    )
    parser.add_argument(
        "--samples-per-class-per-language",
        type=int,
        default=120,
        help="Number of scam and safe rows to generate per language (default: 120)",
    )
    parser.add_argument(
        "--test-size",
        type=float,
        default=0.2,
        help="Fraction assigned to test data (default: 0.2)",
    )
    parser.add_argument("--seed", type=int, default=42, help="Random seed")
    args = parser.parse_args()
    if args.samples_per_class_per_language < 2:
        parser.error("--samples-per-class-per-language must be at least 2")
    if not 0 < args.test_size < 1:
        parser.error("--test-size must be between 0 and 1")
    return args


def main():
    args = parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    synthetic_rows = build_dataset(args.samples_per_class_per_language, args.seed)
    train_rows, test_rows = stratified_split(
        synthetic_rows, args.test_size, args.seed
    )
    curated_rows = load_curated_rows(args.seed)
    train_rows.extend(curated_rows)
    rows = synthetic_rows + curated_rows

    write_csv(args.output_dir / "dataset.csv", rows)
    write_csv(args.output_dir / "train.csv", train_rows)
    write_csv(args.output_dir / "test.csv", test_rows)
    print_class_counts(rows)
    print(
        f"Wrote {len(rows)} rows to {args.output_dir / 'dataset.csv'} "
        f"({len(train_rows)} train, {len(test_rows)} test)."
    )


if __name__ == "__main__":
    main()
