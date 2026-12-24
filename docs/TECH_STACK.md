# KRISHIVEDA — Technology Stack

## Verified Host Environment (Phase 1)

| Component | Version / Path | Notes |
| :--- | :--- | :--- |
| **OS** | Windows 11 (26H2, 10.0.26300.10251) | Host build environment |
| **Flutter SDK** | 3.44.4 (stable) at `D:\flutter\flutter` | Verified via `flutter --version` |
| **Dart SDK** | 3.12.2 | Bundled with Flutter 3.44.4 |
| **Android SDK** | Platform `android-36`, Build Tools `36.1.0` | `C:\Users\darsh\AppData\Local\Android\Sdk` |
| **Java / JDK** | OpenJDK 21.0.8 (Android Studio JBR) | `C:\Program Files\Android\Android Studio\jbr` |
| **Git** | 2.54.0.windows.1 | Version control initialized |
| **Python** | 3.14.3 (`C:\Python314\python.exe`) | Host Python; see compatibility note below |

## Planned Application Stack

| Layer | Selected Technology | Purpose |
| :--- | :--- | :--- |
| **Frontend & Mobile** | Flutter & Dart (Android) | Single installable APK (`com.krishiveda.app`) |
| **Local Database** | SQLite (`sqflite ^2.4.8`, `path ^1.9.1`, `path_provider ^2.1.6`) | Offline-first persistence for Digital Farm Profile and sync queue |
| **Identifiers** | `uuid ^4.7.0` | Offline-safe RFC 4122 v4 primary keys |
| **Authentication** | Supabase Auth (`supabase_flutter ^2.18.6`) | Free-tier email/password auth via `--dart-define` |
| **Secure Storage** | `flutter_secure_storage ^11.2.0` | Non-password offline session metadata persistence |
| **Media / Photos** | `image_picker ^1.2.4` | Local profile photo selection into app-controlled storage |
| **Database Testing** | `sqflite_common_ffi ^2.4.8` (with Windows `winsqlite3` hook) | Automated unit & persistence tests without GitHub download dependency |
| **Cloud Database** | Supabase PostgreSQL (Free Tier) | Multi-user sync, marketplace listings, community |
| **Backend API** | Python + FastAPI | Multi-agent coordination, ML API, external free data aggregation |
| **Machine Learning** | TensorFlow, Keras, Scikit-learn | Disease classification, crop/yield/risk modeling |
| **On-Device Inference** | TensorFlow Lite / LiteRT | Offline crop disease & prediction inference |
| **Agent Orchestration** | Custom lightweight multi-agent architecture | Shared context & standardized agent contracts (`KrishivedaAgent`) |
| **Voice I/O** | Android TTS & Speech Recognition | Regional-language voice companion |
| **Animations** | Flutter animations / Lottie | Animated AI robot companion |
| **Background & Alerts** | Android WorkManager & Flutter Local Notifications | Proactive reminders and background sync |
| **Localization** | Flutter Localization (`flutter_localizations`) | Multilingual regional UI |
| **External LLM APIs** | Optional only | Core app functionality never depends on paid APIs |

## Python Compatibility Note for Future ML Phases

Python `3.14.3` is installed globally on this machine. Because TensorFlow and some compiled ML wheels historically lag behind the newest Python minor releases, Phase 2+ backend/ML setup should create an isolated **Python 3.11 or 3.12 virtual environment** alongside the existing Python 3.14 installation rather than removing or downgrading the host Python.


---

## Phase 8 ML Dependencies & Tooling

- **Flutter Packages:** `tflite_flutter ^0.12.1`, `image ^4.14.0`, `image_picker ^1.2.4`
- **Python ML Environment (`ml/.venv/`, Python 3.14.3):** `numpy 2.5.5`, `pandas 3.1.2`, `pillow 13.0.0`, `requests 2.34.2` (plus `tensorflow 2.22.1` / `scikit-learn 1.10.0` listed in `ml/requirements.txt`; local Windows Application Control blocked `.pyd` C-extension loading for TF/sklearn on this host, so Crop RF was trained with pure-NumPy CART and Disease TFLite uses an evaluated Apache-2.0 PlantVillage `.tflite` asset).
