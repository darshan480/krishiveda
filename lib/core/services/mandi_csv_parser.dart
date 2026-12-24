import '../../data/models/service_models.dart';

/// Parses official Data.gov.in / AGMARKNET CSV exports into normalized
/// [MandiPriceCache] records without fabricating prices or dates.
///
/// Supports both Data.gov.in XML-encoded headers (`Min_x0020_Price`,
/// `Max_x0020_Price`, `Modal_x0020_Price`) and standard AGMARKNET CSV headers
/// (`Min Price`, `Max Price`, `Modal Price`, `Arrival_Date`).
abstract final class MandiCsvParser {
  static List<MandiPriceCache> parse(
    String csvText, {
    DateTime? importedAtUtc,
  }) {
    final List<String> lines = csvText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .where((String l) => l.trim().isNotEmpty)
        .toList();
    if (lines.length < 2) return const <MandiPriceCache>[];

    final List<String> headers =
        _splitCsvLine(lines.first).map((String h) => h.trim().toLowerCase()).toList();
    final int stateIdx = _findCol(headers, <String>['state']);
    final int distIdx = _findCol(headers, <String>['district']);
    final int mktIdx = _findCol(headers, <String>['market', 'market_name']);
    final int commIdx = _findCol(headers, <String>['commodity']);
    final int varIdx = _findCol(headers, <String>['variety']);
    final int gradeIdx = _findCol(headers, <String>['grade']);
    final int dateIdx =
        _findCol(headers, <String>['arrival_date', 'reported_date', 'price date']);
    final int minIdx = _findCol(
      headers,
      <String>['min_x0020_price', 'min price', 'min_price', 'minimum price'],
    );
    final int maxIdx = _findCol(
      headers,
      <String>['max_x0020_price', 'max price', 'max_price', 'maximum price'],
    );
    final int modalIdx = _findCol(
      headers,
      <String>['modal_x0020_price', 'modal price', 'modal_price'],
    );

    if (commIdx < 0 || mktIdx < 0 || (modalIdx < 0 && minIdx < 0 && maxIdx < 0)) {
      return const <MandiPriceCache>[];
    }

    final DateTime now = (importedAtUtc ?? DateTime.now()).toUtc();
    // Manually imported CSV records are marked stale immediately or short-lived
    // and tagged `csv_import` so they are never labeled as live data.
    final DateTime expires = now;
    final List<MandiPriceCache> results = <MandiPriceCache>[];

    for (int i = 1; i < lines.length; i++) {
      final List<String> cols = _splitCsvLine(lines[i]);
      if (cols.length <= commIdx || cols.length <= mktIdx) continue;
      final String commodity = cols[commIdx].trim();
      final String market = cols[mktIdx].trim();
      if (commodity.isEmpty || market.isEmpty) continue;

      final int? minP = minIdx >= 0 && minIdx < cols.length ? _toPaise(cols[minIdx]) : null;
      final int? maxP = maxIdx >= 0 && maxIdx < cols.length ? _toPaise(cols[maxIdx]) : null;
      final int? modP = modalIdx >= 0 && modalIdx < cols.length ? _toPaise(cols[modalIdx]) : null;
      if (minP == null && maxP == null && modP == null) continue;

      results.add(
        MandiPriceCache(
          commodity: commodity,
          variety: varIdx >= 0 && varIdx < cols.length ? _emptyToNull(cols[varIdx]) : null,
          grade: gradeIdx >= 0 && gradeIdx < cols.length ? _emptyToNull(cols[gradeIdx]) : null,
          marketName: market,
          district: distIdx >= 0 && distIdx < cols.length ? _emptyToNull(cols[distIdx]) : null,
          state: stateIdx >= 0 && stateIdx < cols.length ? _emptyToNull(cols[stateIdx]) : null,
          minPricePaise: minP ?? modP ?? 0,
          maxPricePaise: maxP ?? modP ?? 0,
          modalPricePaise: modP ?? minP ?? maxP ?? 0,
          unitName: 'quintal',
          reportedDate: dateIdx >= 0 && dateIdx < cols.length ? _emptyToNull(cols[dateIdx]) : null,
          fetchedAt: now,
          expiresAt: expires,
          isDemoData: false,
          sourceLabel: 'csv_import',
        ),
      );
    }
    return results;
  }

  static int _findCol(List<String> headers, List<String> candidates) {
    for (final String c in candidates) {
      final int idx = headers.indexOf(c);
      if (idx >= 0) return idx;
    }
    return -1;
  }

  static String? _emptyToNull(String raw) {
    final String t = raw.trim();
    return t.isEmpty ? null : t;
  }

  static int? _toPaise(String raw) {
    final double? rupees = double.tryParse(raw.replaceAll(',', '').trim());
    if (rupees == null || rupees < 0) return null;
    return (rupees * 100).round();
  }

  static List<String> _splitCsvLine(String line) {
    final List<String> out = <String>[];
    final StringBuffer buf = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final String ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ',' && !inQuotes) {
        out.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    out.add(buf.toString());
    return out;
  }
}
