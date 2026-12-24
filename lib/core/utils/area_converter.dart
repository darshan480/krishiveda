/// Supported agricultural land measurement units and exact conversions.
enum LandAreaUnit {
  acre('acre', 'Acres', 4046.8564224),
  hectare('hectare', 'Hectares', 10000.0),
  sqm('sqm', 'Sq. Meters', 1.0),
  guntha('guntha', 'Guntha', 101.17141056);

  const LandAreaUnit(this.id, this.label, this.sqMetersPerUnit);

  final String id;
  final String label;
  final double sqMetersPerUnit;

  static LandAreaUnit fromId(String? raw) {
    return LandAreaUnit.values.firstWhere(
      (LandAreaUnit u) => u.id == raw,
      orElse: () => LandAreaUnit.acre,
    );
  }
}

/// Consistent land area conversion utilities for farm and plot validation.
abstract final class AreaConverter {
  static double toSqMeters(double value, String unitId) {
    return value * LandAreaUnit.fromId(unitId).sqMetersPerUnit;
  }

  static double convert(double value, String fromUnitId, String toUnitId) {
    if (fromUnitId == toUnitId) return value;
    final double sqMeters = toSqMeters(value, fromUnitId);
    return sqMeters / LandAreaUnit.fromId(toUnitId).sqMetersPerUnit;
  }
}
