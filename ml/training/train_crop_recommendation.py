import json
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
DATASET_PATH = ROOT / "ml" / "datasets" / "crop_recommendation.csv"
ASSET_DIR = ROOT / "assets" / "models" / "crop_recommendation"
EVAL_DIR = ROOT / "ml" / "evaluation"


class NumpyDecisionTree:
    """Pure-NumPy CART Decision Tree (Gini impurity) for Windows Smart-App-Control compatibility."""

    def __init__(self, max_depth: int = 12, min_samples_split: int = 2, max_features: int = 3):
        self.max_depth = max_depth
        self.min_samples_split = min_samples_split
        self.max_features = max_features
        self.tree: dict = {}

    def fit(self, X: np.ndarray, y: np.ndarray, n_classes: int, rng: np.random.Generator) -> None:
        self.tree = self._build(X, y, n_classes, 0, rng)

    def _build(
        self,
        X: np.ndarray,
        y: np.ndarray,
        n_classes: int,
        depth: int,
        rng: np.random.Generator,
    ) -> dict:
        counts = np.bincount(y, minlength=n_classes).astype(np.float64)
        total = float(counts.sum())
        probs = (counts / total) if total > 0 else counts

        if (
            depth >= self.max_depth
            or len(y) < self.min_samples_split
            or np.sum(counts > 0) <= 1
        ):
            return {"leaf": True, "probs": [round(float(p), 5) for p in probs]}

        n_samples, n_features = X.shape
        feat_idxs = rng.choice(n_features, size=min(self.max_features, n_features), replace=False)

        best_gini = 1.0
        best_feat = -1
        best_thresh = 0.0

        for f in feat_idxs:
            col = X[:, f]
            order = np.argsort(col)
            col_sorted = col[order]
            y_sorted = y[order]

            left_counts = np.zeros(n_classes, dtype=np.float64)
            right_counts = counts.copy()

            for i in range(n_samples - 1):
                c = y_sorted[i]
                left_counts[c] += 1.0
                right_counts[c] -= 1.0
                if col_sorted[i] == col_sorted[i + 1]:
                    continue

                n_left = i + 1
                n_right = n_samples - n_left
                g_left = 1.0 - np.sum((left_counts / n_left) ** 2)
                g_right = 1.0 - np.sum((right_counts / n_right) ** 2)
                gini = (n_left * g_left + n_right * g_right) / n_samples
                if gini < best_gini:
                    best_gini = gini
                    best_feat = int(f)
                    best_thresh = 0.5 * (col_sorted[i] + col_sorted[i + 1])

        if best_feat == -1:
            return {"leaf": True, "probs": [round(float(p), 5) for p in probs]}

        left_mask = X[:, best_feat] <= best_thresh
        return {
            "leaf": False,
            "f": best_feat,
            "t": round(float(best_thresh), 6),
            "l": self._build(X[left_mask], y[left_mask], n_classes, depth + 1, rng),
            "r": self._build(X[~left_mask], y[~left_mask], n_classes, depth + 1, rng),
        }

    def predict_proba_row(self, row: np.ndarray) -> np.ndarray:
        node = self.tree
        while not node["leaf"]:
            if row[node["f"]] <= node["t"]:
                node = node["l"]
            else:
                node = node["r"]
        return np.array(node["probs"], dtype=np.float64)


def stratified_split(
    X: np.ndarray, y: np.ndarray, test_ratio: float = 0.2, seed: int = 42
):
    rng = np.random.default_rng(seed)
    train_idx = []
    test_idx = []
    for cls in np.unique(y):
        idxs = np.where(y == cls)[0]
        rng.shuffle(idxs)
        n_test = max(1, int(round(len(idxs) * test_ratio)))
        test_idx.extend(idxs[:n_test].tolist())
        train_idx.extend(idxs[n_test:].tolist())
    return X[train_idx], X[test_idx], y[train_idx], y[test_idx]


def main() -> None:
    ASSET_DIR.mkdir(parents=True, exist_ok=True)
    EVAL_DIR.mkdir(parents=True, exist_ok=True)

    df = pd.read_csv(DATASET_PATH).drop_duplicates().dropna()
    feature_names = ["N", "P", "K", "temperature", "humidity", "ph", "rainfall"]
    X = df[feature_names].to_numpy(dtype=np.float64)
    raw_labels = df["label"].astype(str).to_numpy()
    classes = sorted(np.unique(raw_labels).tolist())
    cls_to_idx = {c: i for i, c in enumerate(classes)}
    y = np.array([cls_to_idx[c] for c in raw_labels], dtype=np.int64)

    X_train, X_test, y_train, y_test = stratified_split(X, y, test_ratio=0.2, seed=42)

    rng = np.random.default_rng(42)
    n_trees = 25
    trees: list[NumpyDecisionTree] = []
    for _ in range(n_trees):
        boot_idx = rng.integers(0, len(X_train), size=len(X_train))
        tree = NumpyDecisionTree(max_depth=12, min_samples_split=2, max_features=3)
        tree.fit(X_train[boot_idx], y_train[boot_idx], len(classes), rng)
        trees.append(tree)

    y_pred_idx = []
    for row in X_test:
        avg_probs = np.mean([t.predict_proba_row(row) for t in trees], axis=0)
        y_pred_idx.append(int(np.argmax(avg_probs)))
    y_pred = np.array(y_pred_idx, dtype=np.int64)

    test_acc = float(np.mean(y_pred == y_test))
    per_class = {}
    f1_list = []
    for i, c in enumerate(classes):
        tp = int(np.sum((y_test == i) & (y_pred == i)))
        fp = int(np.sum((y_test != i) & (y_pred == i)))
        fn = int(np.sum((y_test == i) & (y_pred != i)))
        prec = tp / (tp + fp) if (tp + fp) > 0 else 0.0
        rec = tp / (tp + fn) if (tp + fn) > 0 else 0.0
        f1 = (2 * prec * rec / (prec + rec)) if (prec + rec) > 0 else 0.0
        f1_list.append(f1)
        per_class[c] = {
            "precision": round(prec, 4),
            "recall": round(rec, 4),
            "f1": round(f1, 4),
            "support": int(np.sum(y_test == i)),
        }
    macro_f1 = float(np.mean(f1_list))

    rf_payload = {
        "model_version": "1.0.0",
        "algorithm": "RandomForestClassifier (NumPy Gini CART)",
        "features": feature_names,
        "feature_units": {
            "N": "kg/ha",
            "P": "kg/ha",
            "K": "kg/ha",
            "temperature": "celsius",
            "humidity": "percent",
            "ph": "pH (0-14)",
            "rainfall": "mm",
        },
        "classes": classes,
        "trees": [t.tree for t in trees],
    }

    rf_path = ASSET_DIR / "rf_model.json"
    rf_path.write_text(json.dumps(rf_payload, separators=(",", ":")), encoding="utf-8")

    vectors = [
        {
            "features": [round(float(v), 6) for v in X_test[i]],
            "expected_python_pred": classes[int(y_pred[i])],
            "true_label": classes[int(y_test[i])],
        }
        for i in range(min(25, len(X_test)))
    ]
    (EVAL_DIR / "crop_rf_test_vectors.json").write_text(
        json.dumps(vectors, indent=2), encoding="utf-8"
    )

    metrics = {
        "dataset": "Crop_recommendation.csv",
        "total_samples": int(len(df)),
        "train_samples": int(len(X_train)),
        "test_samples": int(len(X_test)),
        "num_classes": len(classes),
        "classes": classes,
        "test_accuracy": round(test_acc, 4),
        "macro_f1": round(macro_f1, 4),
        "model_size_bytes": rf_path.stat().st_size,
        "per_class": per_class,
    }
    (EVAL_DIR / "crop_rf_metrics.json").write_text(
        json.dumps(metrics, indent=2), encoding="utf-8"
    )
    (ASSET_DIR / "metadata.json").write_text(
        json.dumps(
            {
                "model_version": "1.0.0",
                "algorithm": "RandomForestClassifier",
                "features": feature_names,
                "classes": classes,
                "test_accuracy": metrics["test_accuracy"],
                "macro_f1": metrics["macro_f1"],
            },
            indent=2,
        ),
        encoding="utf-8",
    )

    print(
        f"Crop RF trained: samples={len(df)}, classes={len(classes)}, "
        f"test_acc={test_acc:.4f}, macro_f1={macro_f1:.4f}, "
        f"json_kb={rf_path.stat().st_size / 1024:.1f} KB"
    )


if __name__ == "__main__":
    main()
