/// UI-independent farm snapshot shared across all KRISHIVEDA AI agents.
class FarmContext {
  const FarmContext({
    required this.farmId,
    required this.farmName,
    required this.locationName,
    required this.totalArea,
    required this.areaUnit,
    this.latitude,
    this.longitude,
    this.soilType,
    this.soilPh,
    this.nitrogenKgHa,
    this.phosphorusKgHa,
    this.potassiumKgHa,
    this.primaryWaterSource,
    this.irrigationMethod,
  });

  final String farmId;
  final String farmName;
  final String locationName;
  final double totalArea;
  final String areaUnit;
  final double? latitude;
  final double? longitude;
  final String? soilType;
  final double? soilPh;
  final double? nitrogenKgHa;
  final double? phosphorusKgHa;
  final double? potassiumKgHa;
  final String? primaryWaterSource;
  final String? irrigationMethod;
}

/// UI-independent active crop snapshot consumed by Crop, Weather, and Task agents.
class CropContext {
  const CropContext({
    required this.cropRecordId,
    required this.farmId,
    required this.plotId,
    required this.cropName,
    this.variety,
    required this.sowingDateUtc,
    required this.growthStage,
    this.expectedHarvestDateUtc,
    this.previousCropName,
    this.estimatedYieldKg,
    this.recentDiseaseNames = const <String>[],
  });

  final String cropRecordId;
  final String farmId;
  final String plotId;
  final String cropName;
  final String? variety;
  final DateTime sowingDateUtc;
  final String growthStage;
  final DateTime? expectedHarvestDateUtc;
  final String? previousCropName;
  final double? estimatedYieldKg;
  final List<String> recentDiseaseNames;
}

/// Cached or live weather snapshot with explicit staleness awareness.
class WeatherContext {
  const WeatherContext({
    required this.locationKey,
    this.temperatureC,
    this.humidityPct,
    this.rainfallMm,
    required this.fetchedAtUtc,
    required this.isStale,
    this.isDemoData = false,
  });

  final String locationKey;
  final double? temperatureC;
  final double? humidityPct;
  final double? rainfallMm;
  final DateTime fetchedAtUtc;
  final bool isStale;
  final bool isDemoData;
}

/// Precision-safe financial context (INR stored in integer paise).
class FinancialContext {
  const FinancialContext({
    required this.farmId,
    required this.totalExpensesPaise,
    required this.totalIncomePaise,
    this.outstandingLoanPaise = 0,
    this.currencyCode = 'INR',
  });

  final String farmId;
  final int totalExpensesPaise;
  final int totalIncomePaise;
  final int outstandingLoanPaise;
  final String currencyCode;

  int get netBalancePaise => totalIncomePaise - totalExpensesPaise;
}

/// Resource, workforce, and Waste-to-Wealth context snapshot.
class ResourceContext {
  const ResourceContext({
    required this.farmId,
    this.pendingTaskCount = 0,
    this.availableWaterSources = const <String>[],
    this.estimatedWasteKg = 0,
    this.availableEquipment = const <String>[],
  });

  final String farmId;
  final int pendingTaskCount;
  final List<String> availableWaterSources;
  final double estimatedWasteKg;
  final List<String> availableEquipment;
}
