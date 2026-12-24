/// Documented deterministic agricultural knowledge rules for KRISHIVEDA's
/// rule-based specialized agents.
///
/// Explicitly marked as rule-based agricultural heuristics (not trained ML
/// models or LLM outputs). Sources reference standard ICAR / State Agricultural
/// University (SAU) agronomic guidelines where applicable; prototype thresholds
/// are labeled accordingly.
class CropSuitabilityRule {
  const CropSuitabilityRule({
    required this.cropName,
    required this.cropFamily,
    required this.seasons,
    required this.preferredSoilTypes,
    required this.minPh,
    required this.maxPh,
    required this.waterRequirement,
    required this.sourceReference,
  });

  final String cropName;
  final String cropFamily;
  final List<String> seasons;
  final List<String> preferredSoilTypes;
  final double minPh;
  final double maxPh;
  final String waterRequirement; // low, medium, high
  final String sourceReference;
}

class WasteUtilizationRule {
  const WasteUtilizationRule({
    required this.wasteCategory,
    required this.safePathways,
    required this.unsafeIfDiseasedOrContaminated,
    required this.safetyNote,
    required this.sourceReference,
  });

  final String wasteCategory;
  final List<String> safePathways;
  final bool unsafeIfDiseasedOrContaminated;
  final String safetyNote;
  final String sourceReference;
}

abstract final class AgriculturalKnowledgeBase {
  static const List<CropSuitabilityRule> cropRules = <CropSuitabilityRule>[
    CropSuitabilityRule(
      cropName: 'Soybean',
      cropFamily: 'Legume (Fabaceae)',
      seasons: <String>['kharif'],
      preferredSoilTypes: <String>['Black soil', 'Loamy soil', 'Clay'],
      minPh: 6.0,
      maxPh: 7.5,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-IISR Soybean Cultivation Guidelines (pH 6.0-7.5, Kharif)',
    ),
    CropSuitabilityRule(
      cropName: 'Wheat',
      cropFamily: 'Cereal (Poaceae)',
      seasons: <String>['rabi'],
      preferredSoilTypes: <String>['Alluvial soil', 'Loamy soil', 'Black soil'],
      minPh: 6.0,
      maxPh: 7.8,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-IIWBR Wheat Agronomy Package (Rabi, well-drained loam/alluvial)',
    ),
    CropSuitabilityRule(
      cropName: 'Chickpea (Gram)',
      cropFamily: 'Legume (Fabaceae)',
      seasons: <String>['rabi'],
      preferredSoilTypes: <String>['Black soil', 'Loamy soil', 'Sandy'],
      minPh: 6.0,
      maxPh: 8.0,
      waterRequirement: 'low',
      sourceReference: 'ICAR-IIPR Chickpea Production Guide (low-water Rabi pulse)',
    ),
    CropSuitabilityRule(
      cropName: 'Paddy (Rice)',
      cropFamily: 'Cereal (Poaceae)',
      seasons: <String>['kharif', 'zaid'],
      preferredSoilTypes: <String>['Clay', 'Alluvial soil', 'Loamy soil'],
      minPh: 5.5,
      maxPh: 7.0,
      waterRequirement: 'high',
      sourceReference: 'ICAR-NRRI Rice Cultivation Guidelines (high moisture / clay-loam)',
    ),
    CropSuitabilityRule(
      cropName: 'Cotton',
      cropFamily: 'Malvaceae',
      seasons: <String>['kharif'],
      preferredSoilTypes: <String>['Black soil', 'Alluvial soil'],
      minPh: 6.0,
      maxPh: 8.0,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-CICR Cotton Agronomy Guidelines (deep black soil)',
    ),
    CropSuitabilityRule(
      cropName: 'Maize',
      cropFamily: 'Cereal (Poaceae)',
      seasons: <String>['kharif', 'rabi', 'zaid'],
      preferredSoilTypes: <String>['Loamy soil', 'Alluvial soil', 'Red soil'],
      minPh: 5.8,
      maxPh: 7.5,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-IIMR Maize Production Package',
    ),
    CropSuitabilityRule(
      cropName: 'Tomato',
      cropFamily: 'Solanaceae',
      seasons: <String>['kharif', 'rabi', 'zaid', 'other'],
      preferredSoilTypes: <String>['Loamy soil', 'Red soil', 'Sandy'],
      minPh: 6.0,
      maxPh: 7.0,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-IIHR Vegetable Production Guidelines',
    ),
    CropSuitabilityRule(
      cropName: 'Onion',
      cropFamily: 'Amaryllidaceae',
      seasons: <String>['kharif', 'rabi'],
      preferredSoilTypes: <String>['Loamy soil', 'Alluvial soil', 'Black soil'],
      minPh: 6.0,
      maxPh: 7.5,
      waterRequirement: 'medium',
      sourceReference: 'ICAR-DOGR Onion Production Guidelines',
    ),
    CropSuitabilityRule(
      cropName: 'Moong (Green Gram)',
      cropFamily: 'Legume (Fabaceae)',
      seasons: <String>['kharif', 'zaid'],
      preferredSoilTypes: <String>['Loamy soil', 'Sandy', 'Red soil'],
      minPh: 6.2,
      maxPh: 7.5,
      waterRequirement: 'low',
      sourceReference: 'ICAR-IIPR Short-Duration Pulse Guidelines (Zaid/Kharif)',
    ),
    CropSuitabilityRule(
      cropName: 'Bajra (Pearl Millet)',
      cropFamily: 'Cereal (Poaceae)',
      seasons: <String>['kharif'],
      preferredSoilTypes: <String>['Sandy', 'Red soil', 'Loamy soil'],
      minPh: 6.0,
      maxPh: 8.0,
      waterRequirement: 'low',
      sourceReference: 'ICAR-AICRP Pearl Millet Drought-Resilient Agronomy',
    ),
  ];

  static CropSuitabilityRule? findCropRule(String cropName) {
    final String q = cropName.trim().toLowerCase();
    for (final CropSuitabilityRule rule in cropRules) {
      if (rule.cropName.toLowerCase().contains(q) ||
          q.contains(rule.cropName.toLowerCase().split(' ').first)) {
        return rule;
      }
    }
    return null;
  }

  /// Suggests rotation crops avoiding same-family monoculture and pairing
  /// cereals with nitrogen-fixing legumes (ICAR crop rotation principles).
  static List<(String crop, String reason)> suggestRotation({
    required String previousCropName,
    String? targetSeason,
  }) {
    final CropSuitabilityRule? prev = findCropRule(previousCropName);
    final String prevFamily = prev?.cropFamily ?? '';
    final List<(String, String)> suggestions = <(String, String)>[];

    for (final CropSuitabilityRule candidate in cropRules) {
      if (targetSeason != null && !candidate.seasons.contains(targetSeason)) {
        continue;
      }
      if (prev != null && candidate.cropFamily == prevFamily) {
        continue;
      }
      if (prevFamily.contains('Cereal') &&
          candidate.cropFamily.contains('Legume')) {
        suggestions.add((
          candidate.cropName,
          'Legume after cereal helps replenish soil nitrogen (${candidate.sourceReference}).',
        ));
      } else if (prevFamily.contains('Legume') &&
          candidate.cropFamily.contains('Cereal')) {
        suggestions.add((
          candidate.cropName,
          'Cereal utilizes residual nitrogen fixed by previous legume (${candidate.sourceReference}).',
        ));
      } else {
        suggestions.add((
          candidate.cropName,
          'Breaks pest/disease cycle across different botanical family (${candidate.sourceReference}).',
        ));
      }
    }
    return suggestions.take(4).toList();
  }

  static const List<WasteUtilizationRule> wasteRules = <WasteUtilizationRule>[
    WasteUtilizationRule(
      wasteCategory: 'crop_residue',
      safePathways: <String>[
        'Aerobic Composting / NADEP Compost',
        'Vermicomposting (if free of chemical residue)',
        'Biomass Briquettes / Pellets',
        'Anaerobic Biogas Digester Feedstock',
      ],
      unsafeIfDiseasedOrContaminated: true,
      safetyNote:
          'Diseased or pesticide-contaminated residue must NOT be used for animal feed or raw field mulching; divert only after safe thermal composting or verified disposal.',
      sourceReference:
          'ICAR-IISS Organic Waste Recycling & Composting Guidelines (prototype heuristic)',
    ),
    WasteUtilizationRule(
      wasteCategory: 'spoiled_produce',
      safePathways: <String>[
        'Anaerobic Biogas Production',
        'Composting / Organic Manure',
        'Industrial Bio-enzyme / Organic Acid Extraction (where buyers exist)',
      ],
      unsafeIfDiseasedOrContaminated: true,
      safetyNote:
          'Spoiled or fungal-affected produce must NEVER be routed to human food or livestock feed.',
      sourceReference:
          'KRISHIVEDA Waste-to-Wealth Safety Heuristic (based on ICAR organic recycling)',
    ),
  ];
}
