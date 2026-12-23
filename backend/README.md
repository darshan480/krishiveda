# KRISHIVEDA Backend (Python / FastAPI)

Placeholder backend workspace reserved for Phase 2+ API, multi-agent orchestration, and ML inference services.

## Planned Modules
- `app/api/`: FastAPI route handlers and schemas
- `app/agents/`: Master AI Orchestrator and specialized backend agent adapters
- `app/ml/`: TensorFlow, Keras, Scikit-learn, and TensorFlow Lite model export utilities
- `app/models/`: Domain models aligned with the Digital Farm Profile and Supabase PostgreSQL schema
- `app/services/`: Free/open data connectors (weather, mandi prices, schemes) and sync services

## Python Environment Note
The host system currently has Python 3.14.3 installed (`C:\Python314\python.exe`). Before installing TensorFlow/Keras and Scikit-learn in later phases, create a separate Python 3.11 or 3.12 virtual environment without removing the system Python 3.14 installation so ML package wheels install cleanly.
