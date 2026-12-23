# KRISHIVEDA

**KRISHIVEDA – An AI Ecosystem for Intelligent and Sustainable Agriculture**

> *Rooted in Agriculture. Powered by Intelligence.*

## Overview

KRISHIVEDA is an AI/ML-based mobile ecosystem (72-hour hackathon build, ₹0 additional software expenditure) designed to deliver a single, installable Android APK with at least 50% fully offline functionality. It connects farmers, agricultural workers, buyers, sellers, and agricultural service providers around a shared **Digital Farm Profile** and a collaborative multi-agent AI architecture.

## Core Pillars

- **Multi-Agent Intelligence:** A Master AI Orchestrator coordinating six specialized autonomous agents (Crop Intelligence, Weather & Water, Market & Trade, Finance & Risk, Resource & Sustainability, and Farm Operations).
- **Offline-First Architecture:** Local SQLite persistence, on-device TensorFlow Lite / LiteRT inference, cached predictions with explicit stale-data indicators, and background synchronization.
- **Animated AI Robot Companion:** Regional-language voice interaction via Android Text-to-Speech and speech recognition with proactive reminders.
- **Waste-to-Wealth Innovation:** Matches agricultural waste and spoiled produce to composting, biomass, biogas, and recycling buyers.
- **Zero-Cost Open Stack:** Built exclusively on open-source tools and free tiers with optional external LLM integration.

## Repository Layout

- `lib/` — Flutter Android application (modular `app/`, `core/`, `agents/`, `data/`, `features/`, `shared/`)
- `android/` — Android native host configuration (`com.krishiveda.app`)
- `backend/` — Reserved directory for Python FastAPI & ML services
- `docs/` — Project blueprint, architecture, feature tracker, rules, tech stack, progress log, and testing checklist
- `test/` — Automated Flutter widget and unit tests

## Documentation Index

- [Project Blueprint](docs/PROJECT_BLUEPRINT.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Feature Tracker](docs/FEATURE_TRACKER.md)
- [Development Rules](docs/DEVELOPMENT_RULES.md)
- [Tech Stack](docs/TECH_STACK.md)
- [Progress Log](docs/PROGRESS_LOG.md)
- [Testing Checklist](docs/TESTING_CHECKLIST.md)

## Current Status

- **Phase 1 (Project Foundation):** Initialized Flutter Android application (`com.krishiveda.app`), light/dark Material 3 theme, localization scaffolding, modular folder structure, backend placeholder, Git configuration, and project documentation.
