# Weather & Water Agent (Phase 7)

**Location:** `lib/agents/specialized/weather_water_agent.dart`

- **Capabilities:** Evaluates `WeatherContext` freshness (`isStale` / unavailable), flags rainfall risk (`>= 10 mm`) to propose postponing irrigation (requiring user approval), evaluates measured soil moisture (`>= 65%`), and recommends water conservation practices.
- **Interfaces:** `WeatherDataProvider` ready for future live weather API integration. Never fabricates forecasts or operates physical irrigation valves.
