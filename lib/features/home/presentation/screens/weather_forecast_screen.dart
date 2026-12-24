import 'package:flutter/material.dart';

import '../../../../agents/contracts/agent_contexts.dart';
import '../../../../core/services/open_meteo_weather_provider.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/farm_model.dart';

/// Detailed Farm Weather & Forecast screen backed by Open-Meteo & SQLite cache.
class WeatherForecastScreen extends StatefulWidget {
  const WeatherForecastScreen({
    super.key,
    required this.locationLabel,
    this.farm,
    this.weatherProvider,
    this.ownerId,
    this.initialWeather,
  });

  final String locationLabel;
  final Farm? farm;
  final OpenMeteoWeatherProvider? weatherProvider;
  final String? ownerId;
  final WeatherContext? initialWeather;

  @override
  State<WeatherForecastScreen> createState() => _WeatherForecastScreenState();
}

class _WeatherForecastScreenState extends State<WeatherForecastScreen> {
  WeatherContext? _weather;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _weather = widget.initialWeather;
    if (_weather == null) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final Farm? farm = widget.farm;
    final OpenMeteoWeatherProvider? provider = widget.weatherProvider;
    if (farm == null ||
        provider == null ||
        farm.latitude == null ||
        farm.longitude == null) {
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final WeatherContext? fresh = await provider.fetchLatest(
        locationKey:
            widget.locationLabel.isEmpty ? farm.name : widget.locationLabel,
        latitude: farm.latitude,
        longitude: farm.longitude,
        ownerId: widget.ownerId,
        farmId: farm.id,
      );
      if (!mounted) return;
      setState(() {
        _weather = fresh;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Farm? farm = widget.farm;
    final WeatherContext? w = _weather;
    final bool hasCoords = farm?.latitude != null && farm?.longitude != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farm Weather Forecast'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh weather',
            onPressed: _loading || !hasCoords ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lightMint,
                child: Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primaryGreen,
                ),
              ),
              title: Text(
                farm?.name ?? 'No Farm Selected',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                hasCoords
                    ? '${widget.locationLabel} (${farm!.latitude!.toStringAsFixed(4)}, ${farm.longitude!.toStringAsFixed(4)})'
                    : 'Add GPS latitude and longitude in My Farm to fetch Open-Meteo forecasts.',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_loading)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Weather fetch error: $_error'),
              ),
            )
          else if (w == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No live or cached weather data available yet. Ensure GPS coordinates are saved and internet is connected for initial fetch.',
                ),
              ),
            )
          else ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '${w.temperatureC?.toStringAsFixed(1) ?? '--'}°C',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Chip(
                          label: Text(
                            w.isStale ? 'Cached (Stale)' : 'Live / Fresh',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _metricRow(
                      'Relative Humidity',
                      '${w.humidityPct?.toStringAsFixed(0) ?? '--'}%',
                    ),
                    _metricRow(
                      'Precipitation',
                      '${w.rainfallMm?.toStringAsFixed(1) ?? '0.0'} mm',
                    ),
                    _metricRow(
                      'Last Updated (UTC)',
                      w.fetchedAtUtc.toIso8601String(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Card(
              child: ListTile(
                leading: Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primaryGreen,
                ),
                title: Text('Data Source: Open-Meteo (Free Tier)'),
                subtitle: Text(
                  'KRISHIVEDA never fabricates weather readings. Cached records are persisted locally in SQLite for offline access.',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: const TextStyle(color: AppColors.secondaryText)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
