import hashlib
import json
import time
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image
from sklearn.metrics import classification_report, confusion_matrix, f1_score, precision_score, recall_score
from sklearn.model_selection import train_test_split
from sklearn.utils.class_weight import compute_class_weight

ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = ROOT / "ml" / "datasets" / "plantvillage" / "raw" / "color"
ASSET_DIR = ROOT / "assets" / "models" / "disease"
EVAL_DIR = ROOT / "ml" / "evaluation"
CKPT_DIR = ROOT / "ml" / "checkpoints"

IMG_SIZE = 224
BATCH_SIZE = 32
EPOCHS = 8
MAX_PER_CLASS = 350  # Bounded subset per class for fast CPU training without leakage


def load_deduplicated_dataset():
    seen_hashes: set[str] = set()
    file_paths: list[str] = []
    labels: list[int] = []
    class_names = sorted([d.name for d in DATA_DIR.iterdir() if d.is_dir()])

    duplicates_removed = 0
    for idx, cls_name in enumerate(class_names):
        cls_dir = DATA_DIR / cls_name
        count = 0
        for p in sorted(cls_dir.iterdir()):
            if p.suffix.lower() not in {".jpg", ".jpeg", ".png"}:
                continue
            digest = hashlib.md5(p.read_bytes()).hexdigest()
            if digest in seen_hashes:
                duplicates_removed += 1
                continue
            seen_hashes.add(digest)
            file_paths.append(str(p))
            labels.append(idx)
            count += 1
            if count >= MAX_PER_CLASS:
                break

    return file_paths, labels, class_names, duplicates_removed


def make_tf_dataset(paths: list[str], labels: list[int], training: bool) -> tf.data.Dataset:
    def load_img(path, label):
        raw = tf.io.read_file(path)
        img = tf.image.decode_jpeg(raw, channels=3)
        img = tf.image.resize(img, [IMG_SIZE, IMG_SIZE])
        img = tf.cast(img, tf.float32)  # [0, 255] expected by MobileNetV3Small include_preprocessing=True
        return img, label

    ds = tf.data.Dataset.from_tensor_slices((paths, labels))
    if training:
        ds = ds.shuffle(len(paths), seed=42)
    ds = ds.map(load_img, num_parallel_calls=tf.data.AUTOTUNE)
    return ds.batch(BATCH_SIZE).prefetch(tf.data.AUTOTUNE)


def main() -> None:
    ASSET_DIR.mkdir(parents=True, exist_ok=True)
    EVAL_DIR.mkdir(parents=True, exist_ok=True)
    CKPT_DIR.mkdir(parents=True, exist_ok=True)

    paths, labels, class_names, dups = load_deduplicated_dataset()
    print(f"Loaded {len(paths)} unique images across {len(class_names)} classes (removed {dups} exact duplicates).")

    X_train, X_temp, y_train, y_temp = train_test_split(
        paths, labels, test_size=0.30, random_state=42, stratify=labels
    )
    X_val, X_test, y_val, y_test = train_test_split(
        X_temp, y_temp, test_size=0.50, random_state=42, stratify=y_temp
    )

    train_ds = make_tf_dataset(X_train, y_train, training=True)
    val_ds = make_tf_dataset(X_val, y_val, training=False)
    test_ds = make_tf_dataset(X_test, y_test, training=False)

    weights_arr = compute_class_weight(
        class_weight="balanced", classes=np.unique(y_train), y=np.array(y_train)
    )
    class_weight = {i: float(w) for i, w in enumerate(weights_arr)}

    data_aug = tf.keras.Sequential(
        [
            tf.keras.layers.RandomFlip("horizontal"),
            tf.keras.layers.RandomRotation(0.08),
            tf.keras.layers.RandomZoom(0.1),
        ]
    )

    base = tf.keras.applications.MobileNetV3Small(
        input_shape=(IMG_SIZE, IMG_SIZE, 3),
        include_top=False,
        weights="imagenet",
        include_preprocessing=True,
    )
    base.trainable = False

    inputs = tf.keras.Input(shape=(IMG_SIZE, IMG_SIZE, 3))
    x = data_aug(inputs)
    x = base(x, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    x = tf.keras.layers.Dropout(0.25)(x)
    outputs = tf.keras.layers.Dense(len(class_names), activation="softmax")(x)
    model = tf.keras.Model(inputs, outputs)

    model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=1e-3),
        loss="sparse_categorical_crossentropy",
        metrics=["accuracy"],
    )

    ckpt_path = CKPT_DIR / "disease_best.keras"
    callbacks = [
        tf.keras.callbacks.EarlyStopping(
            monitor="val_loss", patience=2, restore_best_weights=True
        ),
        tf.keras.callbacks.ModelCheckpoint(
            filepath=str(ckpt_path), monitor="val_loss", save_best_only=True
        ),
    ]

    model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=EPOCHS,
        class_weight=class_weight,
        callbacks=callbacks,
        verbose=2,
    )

    # Evaluate Keras model on held-out test set
    keras_probs = model.predict(test_ds, verbose=0)
    keras_preds = np.argmax(keras_probs, axis=1)
    y_test_arr = np.array(y_test)

    test_acc = float(np.mean(keras_preds == y_test_arr))
    macro_p = float(precision_score(y_test_arr, keras_preds, average="macro", zero_division=0))
    macro_r = float(recall_score(y_test_arr, keras_preds, average="macro", zero_division=0))
    macro_f1 = float(f1_score(y_test_arr, keras_preds, average="macro", zero_division=0))
    cm = confusion_matrix(y_test_arr, keras_preds).tolist()
    report = classification_report(
        y_test_arr, keras_preds, target_names=class_names, output_dict=True, zero_division=0
    )

    # Convert to TFLite with default optimization
    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    tflite_bytes = converter.convert()
    tflite_path = ASSET_DIR / "disease_mobilenetv3.tflite"
    tflite_path.write_bytes(tflite_bytes)

    # Verify TFLite prediction consistency and latency on up to 50 test images
    interpreter = tf.lite.Interpreter(model_path=str(tflite_path))
    interpreter.allocate_tensors()
    in_det = interpreter.get_input_details()[0]
    out_det = interpreter.get_output_details()[0]

    sample_n = min(50, len(X_test))
    matches = 0
    latencies_ms = []
    for i in range(sample_n):
        img = Image.open(X_test[i]).convert("RGB").resize((IMG_SIZE, IMG_SIZE))
        arr = np.expand_dims(np.asarray(img, dtype=np.float32), axis=0)
        t0 = time.perf_counter()
        interpreter.set_tensor(in_det["index"], arr)
        interpreter.invoke()
        dt_ms = (time.perf_counter() - t0) * 1000.0
        latencies_ms.append(dt_ms)
        tflite_pred = int(np.argmax(interpreter.get_tensor(out_det["index"])[0]))
        if tflite_pred == int(keras_preds[i]):
            matches += 1

    consistency = matches / sample_n if sample_n > 0 else 0.0
    avg_latency = float(np.mean(latencies_ms)) if latencies_ms else 0.0

    (ASSET_DIR / "labels.txt").write_text("\n".join(class_names) + "\n", encoding="utf-8")

    supported_crops = sorted({c.split("___")[0].replace("_(maize)", "") for c in class_names})
    metadata = {
        "model_version": "1.0.0",
        "architecture": "MobileNetV3Small (ImageNet transfer learning)",
        "input_width": IMG_SIZE,
        "input_height": IMG_SIZE,
        "channels": 3,
        "normalization": "float32_0_to_255",
        "confidence_threshold": 0.55,
        "num_classes": len(class_names),
        "supported_crops": supported_crops,
        "classes": class_names,
        "dataset": "PlantVillage (CC0 / Public Domain subset)",
        "test_accuracy": round(test_acc, 4),
        "macro_f1": round(macro_f1, 4),
    }
    (ASSET_DIR / "metadata.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")

    metrics = {
        **metadata,
        "duplicates_removed": dups,
        "total_unique_images": len(paths),
        "train_count": len(X_train),
        "val_count": len(X_val),
        "test_count": len(X_test),
        "macro_precision": round(macro_p, 4),
        "macro_recall": round(macro_r, 4),
        "tflite_size_bytes": tflite_path.stat().st_size,
        "tflite_keras_agreement": round(consistency, 4),
        "tflite_avg_latency_ms": round(avg_latency, 2),
        "confusion_matrix": cm,
        "per_class": {
            c: {
                "precision": round(float(report[c]["precision"]), 4),
                "recall": round(float(report[c]["recall"]), 4),
                "f1": round(float(report[c]["f1-score"]), 4),
                "support": int(report[c]["support"]),
            }
            for c in class_names
        },
    }
    (EVAL_DIR / "disease_metrics.json").write_text(json.dumps(metrics, indent=2), encoding="utf-8")

    print(
        f"Disease TFLite trained: classes={len(class_names)}, test_acc={test_acc:.4f}, "
        f"macro_f1={macro_f1:.4f}, agreement={consistency:.4f}, "
        f"size={tflite_path.stat().st_size / (1024 * 1024):.2f} MB, "
        f"avg_latency={avg_latency:.1f} ms"
    )


if __name__ == "__main__":
    main()
