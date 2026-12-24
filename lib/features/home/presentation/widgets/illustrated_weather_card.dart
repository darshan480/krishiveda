import 'package:flutter/material.dart';

import '../../../../agents/contracts/agent_contexts.dart';
import '../../../../core/services/open_meteo_weather_provider.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/farm_model.dart';
import '../screens/weather_forecast_screen.dart';

/// Prominent, full-width Illustrated Weather Card (~192–212 dp) with seamless
/// gradient blending into the agricultural landscape illustration, 38sp bold
/// temperature, clear humidity/rainfall indicators, and View Forecast action.
class IllustratedWeatherCard extends StatefulWidget {
  const IllustratedWeatherCard({
    super.key,
    required this.locationLabel,
    this.farm,
    this.weatherProvider,
    this.ownerId,
    this.onSetLocation,
  });

  final String locationLabel;
  final Farm? farm;
  final OpenMeteoWeatherProvider? weatherProvider;
  final String? ownerId;
  final VoidCallback? onSetLocation;

  @override
  State<IllustratedWeatherCard> createState() => _IllustratedWeatherCardState();
}

class _IllustratedWeatherCardState extends State<IllustratedWeatherCard> {
  WeatherContext? _weather;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void didUpdateWidget(covariant IllustratedWeatherCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.farm?.id != widget.farm?.id ||
        oldWidget.farm?.latitude != widget.farm?.latitude ||
        oldWidget.farm?.longitude != widget.farm?.longitude) {
      _loadWeather();
    }
  }

  Future<void> _loadWeather() async {
    final Farm? farm = widget.farm;
    final OpenMeteoWeatherProvider? provider = widget.weatherProvider;
    if (provider == null ||
        farm == null ||
        farm.latitude == null ||
        farm.longitude == null) {
      setState(() {
        _loading = false;
        _weather = null;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final WeatherContext? result = await provider.fetchLatest(
        locationKey:
            widget.locationLabel.isEmpty ? farm.name : widget.locationLabel,
        latitude: farm.latitude,
        longitude: farm.longitude,
        ownerId: widget.ownerId,
        farmId: farm.id,
      );
      if (!mounted) return;
      setState(() {
        _weather = result;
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

  String _conditionLabel(WeatherContext? w) {
    if (w == null) return 'Forecast Ready';
    final double rain = w.rainfallMm ?? 0;
    if (rain >= 10) return 'Heavy Rain';
    if (rain > 0.5) return 'Light Rain';
    final double temp = w.temperatureC ?? 25;
    if (temp >= 34) return 'Warm & Sunny';
    if ((w.humidityPct ?? 0) >= 80) return 'Humid & Cloudy';
    return 'Clear & Mild';
  }

  void _openForecast() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WeatherForecastScreen(
          farm: widget.farm,
          locationLabel: widget.locationLabel,
          weatherProvider: widget.weatherProvider,
          ownerId: widget.ownerId,
          initialWeather: _weather,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color baseBg =
        isDark ? AppColors.darkCard : AppColors.secondaryBackground;
    final Color mintBg = isDark ? AppColors.darkMint : AppColors.lightMint;
    final Color primaryText =
        isDark ? AppColors.darkPrimaryText : AppColors.primaryText;
    final Color secondaryText =
        isDark ? AppColors.darkSecondaryText : const Color(0xFF526058);
    final Color borderColor =
        isDark ? AppColors.darkBorder : const Color(0xFFD9E4DD);

    final WeatherContext? w = _weather;
    final bool hasCoords =
        widget.farm?.latitude != null && widget.farm?.longitude != null;

    final double screenHeight = MediaQuery.sizeOf(context).height;
    final double cardHeight = (screenHeight * 0.24).clamp(192.0, 212.0);

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: cardHeight),
      decoration: BoxDecoration(
        color: baseBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.1),
        boxShadow: isDark
            ? null
            : const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0A17251D),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.38 : 1.0,
              child: Image.asset(
                'assets/images/farm_weather_bg.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, _, _) => Container(color: mintBg),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const <double>[0.0, 0.36, 0.68, 1.0],
                  colors: <Color>[
                    baseBg,
                    baseBg.withValues(alpha: 0.92),
                    baseBg.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: FractionallySizedBox(
              widthFactor: 0.66,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: mintBg,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: const Text(
                          'Farm Weather',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      if (w != null && w.isStale) ...<Widget>[
                        const SizedBox(width: 8),
                        Text(
                          'Cached',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.locationLabel.isEmpty
                              ? (widget.farm?.name ?? 'Farm location not set')
                              : widget.locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Updating weather...',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Weather unavailable offline',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: secondaryText,
                        ),
                      ),
                    )
                  else if (!hasCoords)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Set your farm location',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add farm coordinates to view local temperature, humidity, and rainfall.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryText,
                            height: 1.3,
                          ),
                        ),
                      ],
                    )
                  else if (w == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'No cached weather yet. Tap View Forecast to refresh.',
                        style: TextStyle(
                          fontSize: 13,
                          color: secondaryText,
                          height: 1.3,
                        ),
                      ),
                    )
                  else ...<Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          '${w.temperatureC?.toStringAsFixed(0) ?? '--'}°C',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                            letterSpacing: -0.8,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            _conditionLabel(w),
                            maxLines: 2,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        _metricPill(
                          icon: Icons.water_drop_outlined,
                          label: 'Humidity ${w.humidityPct?.toStringAsFixed(0) ?? '--'}%',
                          bg: isDark
                              ? AppColors.darkBackground.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.9),
                          textColor: primaryText,
                          borderColor: borderColor,
                        ),
                        _metricPill(
                          icon: Icons.grain_rounded,
                          label: 'Rain ${w.rainfallMm?.toStringAsFixed(1) ?? '0.0'} mm',
                          bg: isDark
                              ? AppColors.darkBackground.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.9),
                          textColor: primaryText,
                          borderColor: borderColor,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Material(
                    color: isDark
                        ? AppColors.darkMint
                        : Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: InkWell(
                      onTap: (!hasCoords && widget.onSetLocation != null)
                          ? widget.onSetLocation
                          : _openForecast,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: AppColors.primaryGreen.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              !hasCoords && widget.onSetLocation != null
                                  ? 'Set Location'
                                  : 'View Forecast',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: AppColors.primaryGreen,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricPill({
    required IconData icon,
    required String label,
    required Color bg,
    required Color textColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.primaryGreen),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
