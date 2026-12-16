# EcoSort — Intelligent Waste Classification System

[![VNU-UET HCI](https://img.shields.io/badge/VNU--UET-HCI%20Course%20Project-006241.svg)](https://uet.vnu.edu.vn)
[![Branch Protection](https://img.shields.io/badge/Branch%20Protection-main%20enforced-brightgreen.svg)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

EcoSort is an intelligent, multimodal, and state-aware mobile waste classification application developed for the Human-Computer Interaction (HCI) curriculum at the University of Engineering and Technology, Vietnam National University, Hanoi (VNU-UET).

The application addresses municipal source separation mandated by the Vietnamese Law on Environmental Protection 2020 ([Luật Bảo vệ môi trường 2020 số 72/2020/QH14](https://vanban.chinhphu.vn/?pageid=27160&docid=202611), Article 75), which partitions municipal solid waste into three distinct streams:
1. **Recyclable Solid Waste (Rác tái chế)**: Paper, plastic, metal, and glass.
2. **Food Waste (Rác thực phẩm)**: Organic leftovers, fruit peels, vegetable scraps.
3. **Other Solid Waste (Rác thải sinh hoạt khác)**: Residual waste, soiled packaging, and hazardous items requiring separate handling.

EcoSort elevates standard computer vision by incorporating a **State-Aware Knowledge Base** — discerning not only what an object is, but whether its cleanliness condition (e.g. unwashed food residue on plastic) requires pre-cleaning or diversion to residual waste to prevent recycling contamination.

---

## 👥 Team Roster & Roles

| Member | Student ID | Primary Role | Core Responsibilities |
| :--- | :--- | :--- | :--- |
| **Đào Phương Nam** | `23021639` | **Team Lead, Backend & Multimodal Dev** | State-Aware Waste Taxonomy (`rules.json`), multimodal engine (ASR/TTS voice flow), monorepo governance & CI verification. |
| **Nguyễn Thị Hải Yến** | `23021756` | **PM & Mobile Dev** | Sprint coordination, Flutter client architecture, camera preview pipeline, on-device TFLite model integration. |
| **Bùi Khánh An** | `23021459` | **AI/ML Engineer** | Dataset curation, Group-Split anti-leakage training pipelines, MobileNetV3/EfficientNet fine-tuning, INT8 PTQ quantization & TFLite export. |
| **Ngô Thị Ngọc Linh** | `23021608` | **HCI/UX Designer & QA** | User research, Personas, Figma wireframes & prototypes, usability benchmarking (SUS / think-aloud testing), functional QA. |

---

## 🏗 Monorepo Architecture

EcoSort is organized as a unified monorepo to maintain tight coupling between UI, machine learning models, and classification rules without artifact version drift:

```
EcoSort/
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug_report.md        # Bug reporting format with device/environment spec
│   │   └── user_story.md       # PRD-aligned user story template with acceptance criteria
│   └── PULL_REQUEST_TEMPLATE.md # Standard PR checklist (self-test, anti-leakage, accessibility)
├── docs/                        # HCI artifacts, personas, wireframes, evaluation & final report
│   ├── evaluation/              # Dataset logs, HF cleaning audit, Android E2E QA report & screenshots
│   ├── hci/                     # User Flow v2, HTML prototype, Heuristic Walkthrough, personas
│   ├── report/                  # Final LaTeX report source (report.tex)
│   └── README.md
├── knowledge_base/              # State-aware taxonomy (schema 1.2.0), rules.json, ontology engine
│   └── README.md
├── ml/                          # Training scripts, Group-Split data loaders, TFLite exports
│   ├── datasets/                # Local data storage (git-ignored, tracked externally)
│   │   └── .gitkeep
│   ├── reports/                 # Committed v1/v2/v3 metrics, ablation, confusion matrices & Grad-CAMs
│   └── README.md
├── mobile/                      # Flutter client application (Android SDK 34+)
│   ├── assets/
│   │   ├── kb/                  # Bundled rules.json (schema 1.2.0) & labels.txt
│   │   └── models/ecosort_v3.tflite  # Shipped FP16 MobileNetV3Small (~1.84 MB)
│   └── README.md
├── scripts/                     # Operational automation and repo verification scripts
│   └── verify_repo_setup.sh
├── .gitignore                   # Monorepo ignore rules (Flutter, ML datasets, caches, agent logs)
└── README.md                    # Project overview, team roster, setup guide, and governance policy
```

---

## 🚀 Setup & Run Instructions (Hướng dẫn cài đặt & chạy chương trình)

### 1. Android Offline APK (Recommended for Demo & QA)
- **Target Device:** Android `8.0+` (API `26+`, `arm64-v8a`), works **100% offline (Airplane Mode)** with `ecosort_v3.tflite` (`1.84 MB` FP16) & KB `rules.json` (`1.2.0`).
- **Prebuilt Release APK & Demo:** See [`docs/evaluation/android_e2e_qa_report.md`](docs/evaluation/android_e2e_qa_report.md) for the Honor X6 Airplane-Mode QA log (`16/16` test cases PASS, inference `p95 = 616.4 ms`) and Demo Video link.
- **Install Release APK (via USB Debugging / ADB):**
  ```bash
  adb install -r mobile/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
  ```
- **Or Build Release APK from Source:**
  ```bash
  cd mobile
  flutter pub get
  flutter build apk --release --split-per-abi
  # Output: mobile/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
  ```

### 2. Flutter Development & Automated Tests (`mobile/`)
- **Prerequisites:** Flutter SDK `>= 3.24` (Dart `^3.5.0`), Android SDK API `34+`, Java JDK `17+`.
- **Analyze, Test (`70` unit/widget tests), and Run:**
  ```bash
  cd mobile
  flutter pub get
  flutter analyze
  flutter test
  flutter run
  ```

### 3. State-Aware Knowledge Base (`knowledge_base/`)
- **Prerequisites:** Python `3.10+` (`jsonschema` optional; falls back to built-in structural validation).
- **Validate 20-Class Schema (`1.2.0`), CV 9368 Rules, WCAG AA Palette & Query CLI:**
  ```bash
  python3 knowledge_base/tests/test_kb_schema.py
  python3 knowledge_base/kb_engine.py --query "hộp sữa giấy"
  python3 knowledge_base/kb_engine.py --index 2 --food
  ```

### 4. ML Training & TFLite Verification (`ml/`)
- **Isolated Python Environment (`uv`, Python 3.11 — never install ML packages globally):**
  ```bash
  cd ml
  uv venv --python 3.11 .venv
  uv pip install --python .venv/bin/python -r <(python3 -c 'import tomllib; print("\n".join(tomllib.load(open("pyproject.toml","rb"))["project"]["dependencies"]))')
  cd ..
  ```
- **Reproduce `ecosort_v3.tflite` Cleaned Hybrid Dataset Split, Training, & Verification:**
  ```bash
  ml/.venv/bin/python ml/src/data/bootstrap_dataset.py \
    --vn-replace-classes --min-vn-objects 6 \
    --hf-drop-list ml/src/data/hf_drop_list.csv \
    --hf-relabel-list ml/src/data/hf_relabel_list.csv \
    --manifest ml/datasets/manifest_v3.csv
  ml/.venv/bin/python ml/src/data/group_split.py --model-version v3 --verify-only
  ml/.venv/bin/python ml/src/training/train_and_export.py --model-version v3
  ml/.venv/bin/python ml/tests/test_local_vn_loader.py
  ml/.venv/bin/python ml/tests/verify_tflite_model.py --model-version v3
  ```

### 5. LaTeX Final Report Compilation (`docs/report/`)
- **Prerequisites:** TeX Live with `xelatex` and `latexmk` (`Noto Serif`, `Noto Sans`, `Noto Sans Mono` fonts).
- **Compile PDF:**
  ```bash
  cd docs/report
  PAPERSIZE=a4 latexmk -xelatex -interaction=nonstopmode report.tex
  ```

---

## 🛡 Git Workflow & Governance Policy

To guarantee engineering integrity across all 4 contributors, direct commits to `main` are strictly blocked via GitHub Branch Protection.

### 1. Branch Naming Standard
Every feature, fix, or documentation update must originate on an isolated branch following this convention:
- Feature: `feat/<module>-<short-description>` (e.g. `feat/mobile-camera-preview`, `feat/ml-group-split`)
- Defect Fix: `fix/<module>-<short-description>` (e.g. `fix/kb-schema-validation`)
- Documentation: `docs/<short-description>` (e.g. `docs/sprint-1-personas`)

### 2. Pull Request & Code Review Rules
- **No Direct Push**: Direct pushes to `main` are rejected by GitHub Branch Protection.
- **Dismiss Stale Approvals**: Approvals are automatically invalidated when new commits are pushed.
- **Clean Commits & Hygiene**:
  - Raw ML photos (`.jpg`, `.png`, `.zip`) must never be committed to Git.
  - Teammate code comments and docstrings must be preserved.

### 3. Verification Script
The repository configuration and hygiene can be audited locally at any time:
```bash
./scripts/verify_repo_setup.sh
```
