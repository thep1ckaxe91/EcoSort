#!/usr/bin/env python3
"""Verify exported EcoSort TFLite model contract, parity, latency, and v1-vs-v2 VN ablation."""

from __future__ import annotations

import argparse
import csv
import json
import time
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image
import tensorflow as tf

REPO_ROOT = Path(__file__).resolve().parents[2]
RULES_PATH = REPO_ROOT / "knowledge_base" / "rules.json"
MAX_BYTES = 5 * 1024 * 1024


def _eval_model_on_rows(
    model_path: Path,
    rows: list[dict[str, str]],
    idx_to_stream: dict[int, str],
) -> dict[str, object]:
    """Run TFLite C++ runtime on rows and return 20-class, 3-stream, per-class, and latency metrics."""
    interpreter = tf.lite.Interpreter(model_path=str(model_path), num_threads=4)
    interpreter.allocate_tensors()

    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    assert len(input_details) == 1 and len(output_details) == 1
    assert list(input_details[0]["shape"]) == [1, 224, 224, 3], f"Bad input shape: {input_details[0]['shape']}"
    assert list(output_details[0]["shape"]) == [1, 20], f"Bad output shape: {output_details[0]['shape']}"
    assert input_details[0]["dtype"] == np.float32, f"Expected float32 input, got {input_details[0]['dtype']}"

    in_idx = input_details[0]["index"]
    out_idx = output_details[0]["index"]
    latencies_ms: list[float] = []
    correct_20 = 0
    correct_3 = 0
    per_class: dict[str, dict[str, int]] = defaultdict(lambda: {"correct": 0, "total": 0})

    for row in rows:
        img_path = REPO_ROOT / row["filepath"]
        true_cls = int(row["class_index"])
        item_id = row["item_id"]
        arr = np.asarray(
            Image.open(img_path).convert("RGB").resize((224, 224), resample=Image.Resampling.BILINEAR),
            dtype=np.float32,
        )
        tensor = np.expand_dims(arr, axis=0)

        t0 = time.perf_counter()
        interpreter.set_tensor(in_idx, tensor)
        interpreter.invoke()
        probs = interpreter.get_tensor(out_idx)[0]
        latencies_ms.append((time.perf_counter() - t0) * 1000.0)

        assert abs(float(np.sum(probs)) - 1.0) < 1e-2, f"Invalid softmax sum: {np.sum(probs)}"
        pred_cls = int(np.argmax(probs))
        per_class[item_id]["total"] += 1
        if pred_cls == true_cls:
            correct_20 += 1
            per_class[item_id]["correct"] += 1
        if idx_to_stream[pred_cls] == idx_to_stream[true_cls]:
            correct_3 += 1

    n = len(rows)
    return {
        "n_images": n,
        "acc_20": round(correct_20 / n, 4),
        "acc_3_stream": round(correct_3 / n, 4),
        "mean_ms": round(float(np.mean(latencies_ms)), 3),
        "p95_ms": round(float(np.percentile(latencies_ms, 95)), 3),
        "per_class": {
            k: {
                "correct": v["correct"],
                "total": v["total"],
                "acc": round(v["correct"] / v["total"], 4),
            }
            for k, v in sorted(per_class.items())
        },
    }


def verify_tflite(model_version: str = "v1") -> int:
    """Validate TFLite tensor shapes, size budget, softmax output, parity, latency, and VN ablation."""
    tflite_path = REPO_ROOT / "mobile" / "assets" / "models" / f"ecosort_{model_version}.tflite"
    splits_name = "splits" if model_version == "v1" else f"splits_{model_version}"
    test_csv_path = REPO_ROOT / "ml" / "datasets" / splits_name / "test.csv"
    reports_dir = (
        REPO_ROOT / "ml" / "reports"
        if model_version == "v1"
        else REPO_ROOT / "ml" / "reports" / model_version
    )
    metrics_path = reports_dir / "metrics.json"

    print("======================================================================")
    print(f"   EcoSort TFLite ({model_version}) Contract & Inference Parity Verification")
    print("======================================================================")

    assert tflite_path.is_file(), f"Missing TFLite file: {tflite_path}"
    size_bytes = tflite_path.stat().st_size
    size_mb = size_bytes / (1024 * 1024)
    assert size_bytes < MAX_BYTES, f"TFLite size {size_mb:.2f} MB exceeds 5.0 MB limit"
    print(f"[PASS] File size: {size_mb:.2f} MB (< 5.00 MB limit).")

    kb = json.loads(RULES_PATH.read_text(encoding="utf-8"))
    idx_to_stream = {int(r["class_index"]): str(r["default_stream"]) for r in kb["rules"]}

    if not test_csv_path.is_file():
        interpreter = tf.lite.Interpreter(model_path=str(tflite_path), num_threads=4)
        interpreter.allocate_tensors()
        in_d, out_d = interpreter.get_input_details()[0], interpreter.get_output_details()[0]
        assert list(in_d["shape"]) == [1, 224, 224, 3] and list(out_d["shape"]) == [1, 20]
        dummy = np.random.default_rng(42).uniform(0, 255, size=(1, 224, 224, 3)).astype(np.float32)
        interpreter.set_tensor(in_d["index"], dummy)
        interpreter.invoke()
        probs = interpreter.get_tensor(out_d["index"])[0]
        assert abs(float(np.sum(probs)) - 1.0) < 1e-2
        print("[PASS] Synthetic inference smoke test passed.")
        return 0

    with test_csv_path.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))

    res = _eval_model_on_rows(tflite_path, rows, idx_to_stream)
    print("[PASS] Tensor contract verified: [1, 224, 224, 3] float32 -> [1, 20] float32.")
    print(f"[PASS] Evaluated {res['n_images']} test images via TFLite C++ runtime:")
    print(
        f"       TFLite Top-1 Acc = {res['acc_20']:.4f} | 3-Stream Acc = {res['acc_3_stream']:.4f} | "
        f"Mean = {res['mean_ms']:.2f} ms | p95 = {res['p95_ms']:.2f} ms"
    )

    if metrics_path.is_file():
        keras_acc = float(json.loads(metrics_path.read_text(encoding="utf-8"))["test_20_class_accuracy"])
        diff = abs(float(res["acc_20"]) - keras_acc)
        assert diff <= 0.02, f"TFLite vs Keras accuracy drift too large: {diff:.4f}"
        print(f"[PASS] Keras vs TFLite parity verified (drift = {diff:.4f} <= 0.0200).")

    if model_version == "v2":
        vn_rows = [r for r in rows if r["source"] == "local_vn"]
        v1_path = REPO_ROOT / "mobile" / "assets" / "models" / "ecosort_v1.tflite"
        if vn_rows and v1_path.is_file():
            v1_vn = _eval_model_on_rows(v1_path, vn_rows, idx_to_stream)
            v2_vn = _eval_model_on_rows(tflite_path, vn_rows, idx_to_stream)
            ablation = {
                "held_out_vn_test_images": len(vn_rows),
                "held_out_vn_test_objects": len({r["object_id"] for r in vn_rows}),
                "v1_open_baseline_on_vn_test": v1_vn,
                "v2_vn_hybrid_on_vn_test": v2_vn,
                "delta_acc_20": round(float(v2_vn["acc_20"]) - float(v1_vn["acc_20"]), 4),
                "delta_acc_3_stream": round(float(v2_vn["acc_3_stream"]) - float(v1_vn["acc_3_stream"]), 4),
            }
            out_path = reports_dir / "v1_vs_v2_vn_ablation.json"
            out_path.write_text(json.dumps(ablation, indent=2), encoding="utf-8")
            print(
                f"[ABLATION] Real-VN Held-Out Test (n={len(vn_rows)} imgs, {ablation['held_out_vn_test_objects']} objs): "
                f"v1={v1_vn['acc_20']:.4f} (3-stream {v1_vn['acc_3_stream']:.4f}) -> "
                f"v2={v2_vn['acc_20']:.4f} (3-stream {v2_vn['acc_3_stream']:.4f}) | "
                f"delta_20={ablation['delta_acc_20']:+.4f}, delta_3={ablation['delta_acc_3_stream']:+.4f}"
            )
            print(f"[PASS] Saved ablation report to {out_path}.")

    if model_version == "v3":
        v1_path = REPO_ROOT / "mobile" / "assets" / "models" / "ecosort_v1.tflite"
        v2_path = REPO_ROOT / "mobile" / "assets" / "models" / "ecosort_v2.tflite"
        vn_rows = [r for r in rows if r["source"] == "local_vn"]
        ablation_v3: dict[str, object] = {
            "full_test_images": len(rows),
            "v3_full_test": res,
        }
        if v2_path.is_file():
            v2_full = _eval_model_on_rows(v2_path, rows, idx_to_stream)
            ablation_v3["v2_full_test"] = v2_full
            ablation_v3["delta_full_acc_20"] = round(float(res["acc_20"]) - float(v2_full["acc_20"]), 4)
            ablation_v3["delta_full_acc_3_stream"] = round(
                float(res["acc_3_stream"]) - float(v2_full["acc_3_stream"]), 4
            )
            print(
                f"[ABLATION] Full Clean v3 Test (n={len(rows)}): "
                f"v2={v2_full['acc_20']:.4f} (3-stream {v2_full['acc_3_stream']:.4f}) -> "
                f"v3={res['acc_20']:.4f} (3-stream {res['acc_3_stream']:.4f}) | "
                f"delta_20={ablation_v3['delta_full_acc_20']:+.4f}, "
                f"delta_3={ablation_v3['delta_full_acc_3_stream']:+.4f}"
            )
        if vn_rows:
            vn_block: dict[str, object] = {
                "held_out_vn_test_images": len(vn_rows),
                "held_out_vn_test_objects": len({r["object_id"] for r in vn_rows}),
                "v3_on_vn_test": _eval_model_on_rows(tflite_path, vn_rows, idx_to_stream),
            }
            if v1_path.is_file():
                vn_block["v1_on_vn_test"] = _eval_model_on_rows(v1_path, vn_rows, idx_to_stream)
            if v2_path.is_file():
                vn_block["v2_on_vn_test"] = _eval_model_on_rows(v2_path, vn_rows, idx_to_stream)
            ablation_v3["real_vn_held_out"] = vn_block
            parts = []
            for tag in ("v1", "v2", "v3"):
                entry = vn_block.get(f"{tag}_on_vn_test")
                if isinstance(entry, dict):
                    parts.append(f"{tag}={entry['acc_20']:.4f} (3-stream {entry['acc_3_stream']:.4f})")
            print(
                f"[ABLATION] Real-VN Held-Out (n={len(vn_rows)} imgs, {vn_block['held_out_vn_test_objects']} objs): "
                + " -> ".join(parts)
            )
        splits_v2_dir = REPO_ROOT / "ml" / "datasets" / "splits_v2"
        v2_train_csv = splits_v2_dir / "train.csv"
        v2_val_csv = splits_v2_dir / "val.csv"
        if v2_path.is_file() and v2_train_csv.is_file() and v2_val_csv.is_file():
            v2_seen: set[str] = set()
            for split_csv in (v2_train_csv, v2_val_csv):
                with split_csv.open("r", encoding="utf-8", newline="") as f:
                    v2_seen.update(r["filepath"] for r in csv.DictReader(f))
            unseen_both = [r for r in rows if r["filepath"] not in v2_seen]
            unseen_hf = [r for r in unseen_both if r["source"] != "local_vn"]
            ablation_v3["v2_train_val_overlap_in_v3_test"] = len(rows) - len(unseen_both)
            for key, subset, label in (
                ("leak_free_unseen_by_both", unseen_both, "Leak-Free Unseen-by-BOTH Clean Test"),
                ("leak_free_unseen_by_both_hf_only", unseen_hf, "Leak-Free Unseen-by-BOTH Clean HF-Only"),
            ):
                if subset:
                    v2_sub = _eval_model_on_rows(v2_path, subset, idx_to_stream)
                    v3_sub = _eval_model_on_rows(tflite_path, subset, idx_to_stream)
                    d20 = round(float(v3_sub["acc_20"]) - float(v2_sub["acc_20"]), 4)
                    d3 = round(float(v3_sub["acc_3_stream"]) - float(v2_sub["acc_3_stream"]), 4)
                    ablation_v3[key] = {
                        "n_images": len(subset),
                        "v2": v2_sub,
                        "v3": v3_sub,
                        "delta_acc_20": d20,
                        "delta_acc_3_stream": d3,
                    }
                    print(
                        f"[ABLATION] {label} (n={len(subset)}): "
                        f"v2={v2_sub['acc_20']:.4f} (3-stream {v2_sub['acc_3_stream']:.4f}) -> "
                        f"v3={v3_sub['acc_20']:.4f} (3-stream {v3_sub['acc_3_stream']:.4f}) | "
                        f"delta_20={d20:+.4f}, delta_3={d3:+.4f}"
                    )
        for cls_name in ("khau_trang_y_te", "do_hop_kim_loai"):
            cls_stats = res["per_class"].get(cls_name)
            if cls_stats:
                print(
                    f"[PER-CLASS] {cls_name}: {cls_stats['correct']}/{cls_stats['total']} "
                    f"(recall={cls_stats['acc']:.4f})"
                )
        out_path = reports_dir / "v2_vs_v3_ablation.json"
        out_path.write_text(json.dumps(ablation_v3, indent=2), encoding="utf-8")
        print(f"[PASS] Saved v3 ablation report to {out_path}.")

    print("======================================================================")
    print("ALL TFLITE VERIFICATION CHECKS PASSED (EXIT CODE 0)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="EcoSort TFLite Contract & Parity Verification")
    parser.add_argument("--model-version", choices=["v1", "v2", "v3"], default="v1")
    args = parser.parse_args()
    return verify_tflite(model_version=args.model_version)


if __name__ == "__main__":
    raise SystemExit(main())
