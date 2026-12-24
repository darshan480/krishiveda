# KRISHIVEDA – Live Weather Integration (Open-Meteo)

## Implementation
- `lib/core/services/open_meteo_weather_provider.dart`: `OpenMeteoWeatherProvider` implementing `WeatherDataProvider`.
- `lib/data/repositories/sqlite_weather_cache_repository.dart`: `saveCache` and `getLatestForFarm`.
- `lib/agents/specialized/specialized_agent_registry_factory.dart`: injects `OpenMeteoWeatherProvider` into `WeatherWaterAgent`.
- `lib/features/home/presentation/screens/home_dashboard_tab.dart`: `_LiveWeatherCard` displays live or cached Open-Meteo temperature, humidity, and rainfall for farms with GPS coordinates.

## Zero-Cost & Offline Behavior
- Uses Open-Meteo (`https://api.open-meteo.com/v1/forecast`) with zero API key and an 8-second HTTP timeout.
- Persists responses to SQLite `weather_cache` with a 2-hour TTL.
- Automatically falls back to cached SQLite weather when offline and marks expired entries with `isStale = true`.
- Never fabricates weather data when both network and cache are unavailable.
