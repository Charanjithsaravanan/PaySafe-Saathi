#!/usr/bin/env python3
"""Train and evaluate a scam-message baseline with template-family validation."""

import argparse
import csv
from collections import defaultdict
from pathlib import Path

import joblib
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import f1_score, precision_score, recall_score
from sklearn.pipeline import Pipeline


PROJECT_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_TRAIN = PROJECT_ROOT / "data" / "train.csv"
DEFAULT_TEST = PROJECT_ROOT / "data" / "test.csv"
DEFAULT_MODEL = Path(__file__).resolve().parent / "baseline.joblib"
REQUIRED_COLUMNS = {"text", "language", "label", "scam_type"}


def load_dataset(path):
    with path.open(newline="", encoding="utf-8") as source:
        reader = csv.DictReader(source)
        if reader.fieldnames is None or not REQUIRED_COLUMNS.issubset(reader.fieldnames):
            missing = REQUIRED_COLUMNS - set(reader.fieldnames or [])
            raise ValueError(f"{path} is missing required columns: {', '.join(sorted(missing))}")
        rows = list(reader)

    if not rows:
        raise ValueError(f"{path} contains no data rows")
    if any(not row["text"] or not row["language"] or not row["label"] for row in rows):
        raise ValueError(f"{path} contains an empty text, language, or label value")

    labels = {row["label"] for row in rows}
    if labels != {"safe", "scam"}:
        raise ValueError(f"Expected labels 'safe' and 'scam'; found: {', '.join(sorted(labels))}")
    return rows


def make_model(random_state=42):
    return Pipeline(
        [
            ("tfidf", TfidfVectorizer(analyzer="char", ngram_range=(2, 5))),
            ("classifier", LogisticRegression(max_iter=1000, random_state=random_state)),
        ]
    )


def print_metrics(test_rows, predictions):
    by_language = defaultdict(lambda: {"actual": [], "predicted": []})
    for row, prediction in zip(test_rows, predictions):
        metrics = by_language[row["language"]]
        metrics["actual"].append(row["label"])
        metrics["predicted"].append(prediction)

    print("Per-language metrics (positive class: scam)")
    print(f"{'Language':<12} {'Precision':>10} {'Recall':>10} {'F1':>10} {'FPR':>10}")
    for language in sorted(by_language):
        actual = by_language[language]["actual"]
        predicted = by_language[language]["predicted"]
        true_negatives = sum(
            actual_label == "safe" and predicted_label == "safe"
            for actual_label, predicted_label in zip(actual, predicted)
        )
        false_positives = sum(
            actual_label == "safe" and predicted_label == "scam"
            for actual_label, predicted_label in zip(actual, predicted)
        )
        safe_count = true_negatives + false_positives
        false_positive_rate = false_positives / safe_count if safe_count else 0.0
        precision = precision_score(actual, predicted, pos_label="scam", zero_division=0)
        recall = recall_score(actual, predicted, pos_label="scam", zero_division=0)
        f1 = f1_score(actual, predicted, pos_label="scam", zero_division=0)
        print(
            f"{language:<12} {precision:>10.3f} {recall:>10.3f} "
            f"{f1:>10.3f} {false_positive_rate:>10.3f}"
        )


def leave_one_type_out_predictions(rows, random_state):
    """Predict each family with a model that was not trained on that family."""
    predictions = []
    for scam_type in sorted({row["scam_type"] for row in rows}):
        train_rows = [row for row in rows if row["scam_type"] != scam_type]
        test_rows = [row for row in rows if row["scam_type"] == scam_type]
        if not train_rows or not test_rows:
            raise ValueError(f"Cannot hold out empty scam_type group: {scam_type}")

        model = make_model(random_state)
        model.fit(
            [row["text"] for row in train_rows],
            [row["label"] for row in train_rows],
        )
        predictions.extend(
            zip(test_rows, model.predict([row["text"] for row in test_rows]))
        )
    return predictions


def print_type_held_out_metrics(out_of_fold_predictions):
    by_language = defaultdict(lambda: {"actual": [], "predicted": []})
    for row, prediction in out_of_fold_predictions:
        metrics = by_language[row["language"]]
        metrics["actual"].append(row["label"])
        metrics["predicted"].append(prediction)

    print(
        "Scam-type-held-out metrics (each scam/safe template family is unseen "
        "during its prediction)"
    )
    print(f"{'Language':<12} {'Precision':>10} {'Recall':>10} {'F1':>10} {'FPR':>10}")
    for language in sorted(by_language):
        actual = by_language[language]["actual"]
        predicted = by_language[language]["predicted"]
        safe_count = sum(label == "safe" for label in actual)
        false_positives = sum(
            label == "safe" and prediction == "scam"
            for label, prediction in zip(actual, predicted)
        )
        false_positive_rate = false_positives / safe_count if safe_count else 0.0
        precision = precision_score(actual, predicted, pos_label="scam", zero_division=0)
        recall = recall_score(actual, predicted, pos_label="scam", zero_division=0)
        f1 = f1_score(actual, predicted, pos_label="scam", zero_division=0)
        print(
            f"{language:<12} {precision:>10.3f} {recall:>10.3f} "
            f"{f1:>10.3f} {false_positive_rate:>10.3f}"
        )


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--train", type=Path, default=DEFAULT_TRAIN)
    parser.add_argument("--test", type=Path, default=DEFAULT_TEST)
    parser.add_argument("--model-output", type=Path, default=DEFAULT_MODEL)
    parser.add_argument("--random-state", type=int, default=42)
    return parser.parse_args()


def main():
    args = parse_args()
    train_rows = load_dataset(args.train)
    test_rows = load_dataset(args.test)

    print(
        "Evaluating on the saved synthetic test split. Curated examples are "
        "included in training only."
    )
    evaluation_model = make_model(args.random_state)
    evaluation_model.fit(
        [row["text"] for row in train_rows],
        [row["label"] for row in train_rows],
    )
    predictions = evaluation_model.predict([row["text"] for row in test_rows])
    print_metrics(test_rows, predictions)
    print_type_held_out_metrics(
        leave_one_type_out_predictions(train_rows + test_rows, args.random_state)
    )

    model = make_model(args.random_state)
    model.fit(
        [row["text"] for row in train_rows],
        [row["label"] for row in train_rows],
    )
    args.model_output.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(model, args.model_output)
    print(f"Saved model to {args.model_output}")


if __name__ == "__main__":
    main()
