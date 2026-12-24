# KRISHIVEDA – Hackathon Demonstration Guide

## 1. Pre-Demo Setup
1. Execute `supabase/migrations/202612230001_phase11_cloud_schema_and_rls.sql` in the Supabase SQL Editor.
2. Connect Android device `SM M176B` (`RZGL42EA4AR`), accept USB debugging, and launch with:
   ```powershell
   powershell -ExecutionPolicy Bypass -File d:\KRISHIVEDA\scripts\run_android.ps1 -DeviceId RZGL42EA4AR
   ```
   Or install the release APK from `build/app/outputs/flutter-apk/app-release.apk`.

## 2. 5-Minute Live Demo Flow
1. **Authentication & Multi-Role Onboarding:** Sign in, show Farmer + Buyer roles and profile completion.
2. **Digital Farm Profile & Live Weather:** Open **My Farm**, show farm with GPS coordinates & plots; show **Home** live Open-Meteo weather card.
3. **Offline ML Disease Detection:** Open **Crop Disease Detection**, run on-device PlantVillage TFLite screening, and inspect saved `CropDiseaseRecord`.
4. **Master AI Orchestrator + Animated KRISHI AI Robot:** Open **KRISHI AI**, tap **Daily Briefing** or ask in English/Hindi/Marathi using voice/text, inspect multi-agent execution plan, and **Approve & Execute** a task or Waste-to-Wealth draft.
5. **Waste-to-Wealth & Sustainability:** Open **Marketplace → Waste-to-Wealth** and **More → Sustainability** to show real local impact metrics.
6. **Offline Sync & Proactive Alerts:** Open **Home → Bell Icon** (Proactive Alerts) and **More → Cloud Sync Status** (`SyncEngine` queue).
