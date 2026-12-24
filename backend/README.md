# KRISHIVEDA Local AI Backend (FastAPI + Ollama)

## 1. Prerequisites
- Ollama installed with `OLLAMA_MODELS=C:\Users\darsh\.ollama\models`
- Model pulled: `ollama pull llama3.2:3b`
- Python venv created at `d:\KRISHIVEDA\backend\.venv` (`pip install -r requirements.txt`)

## 2. Startup Commands
```powershell
# 1. Ensure Ollama is running
$env:OLLAMA_MODELS = "C:\Users\darsh\.ollama\models"
ollama serve

# 2. Start FastAPI bridge (in d:\KRISHIVEDA\backend)
d:\KRISHIVEDA\backend\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

## 3. Connect Physical Android Phone over USB
```powershell
# Forward phone's localhost:8000 to PC's 127.0.0.1:8000
adb reverse tcp:8000 tcp:8000

# Launch Flutter app with configurable backend endpoint
powershell -ExecutionPolicy Bypass -File d:\KRISHIVEDA\scripts\run_android.ps1 -DeviceId <DEVICE_ID>
```
Note: PC-hosted Llama inference requires the development PC, Ollama, FastAPI, and USB/LAN connection to remain active. When disconnected, the Flutter app automatically falls back to `DeterministicIntentRouter` and offline SQLite/ML agents.
