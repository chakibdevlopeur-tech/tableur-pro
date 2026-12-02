// Calculs du tableau de bord : detection automatique des colonnes et agregations.
import 'format.dart';
import 'models.dart';
import 'table_data.dart';

String _norm(String s) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

bool _has(String h, List<String> kws) {
  final n = _norm(h);
  return kws.any((k) => n.contains(k));
}

/// Equivalent de la detection de colonnes de la macro VBA.
DashConfig autoDetect(TableData t) {
  final cfg = DashConfig();
  final nums = <int>[];
  final texts = <int>[];
  for (var c = 0; c < t.headers.length; c++) {
    if (t.virtual[c]) continue;
    if (t.kinds[c] == ColKind.number) {
      nums.add(c);
    } else if (t.kinds[c] == ColKind.text) {
      texts.add(c);
    }
  }
  final used = <int>{};
  int? find(List<String> kws) {
    for (final c in nums) {
      if (!used.contains(c) && _has(t.headers[c], kws)) return c;
    }
    return null;
  }

  cfg.m1 = find(['vente', 'montant', 'chiffre', 'revenu', 'revenue', 'sales', 'amount', 'total']);
  if (cfg.m1 == null) {
    for (final c in nums) {
      if (!_has(t.headers[c], ['quant', 'remise', 'retour', 'cout', 'cost', 'prix'])) {
        cfg.m1 = c;
        break;
      }
    }
  }
  cfg.m1 ??= nums.isNotEmpty ? nums.first : null;
  if (cfg.m1 != null) used.add(cfg.m1!);
  cfg.m2 = find(['cout', 'cost', 'charge', 'depense', 'achat']);
  if (cfg.m2 != null) used.add(cfg.m2!);
  cfg.bad = find(['retour', 'return', 'perte', 'rebut', 'defaut', 'annul', 'reject']);

  // axes : colonnes texte avec un nombre raisonnable de valeurs distinctes
  final cands = <int>[];
  for (final c in texts) {
    final d = t.distinct(c).length;
    final idLike = t.rows.length >= 10 && d > t.rows.length * 0.5;
    if (d >= 2 && d <= 60 && !idLike) cands.add(c);
  }
  cands.sort((a, b) {
    final sa = (t.distinct(a).length - 6).abs();
    final sb = (t.distinct(b).length - 6).abs();
    return sa != sb ? sa.compareTo(sb) : a.compareTo(b);
  });
  if (cands.isNotEmpty) cfg.dimA = cands[0];
  cfg.dimB = cands.length > 1 ? cands[1] : cfg.dimA;
  int? best;
  for (final c in cands) {
    if (c == cfg.dimA || c == cfg.dimB) continue;
    final d = t.distinct(c).length;
    if (d <= 30 && (best == null || d > t.distinct(best).length)) best = c;
  }
  cfg.dimC = best ?? cfg.dimA;
  return cfg;
}

class DashResult {
  double total1 = 0;
  double total2 = 0;
  double totalBad = 0;
  int count = 0;
  int badRows = 0;
  List<MapEntry<String, double>> byA = [];
  List<MapEntry<String, double>> byB = [];
  List<MapEntry<String, double>> byC = [];
  List<String> months = [];
  List<double> series1 = [];
  List<double> series2 = [];
  List<String> heatRows = [];
  List<String> heatCols = [];
  Map<String, Map<String, double>> heat = {};
  double heatMax = 0;
  List<String> insights = [];
}

String keyOf(Object? v) {
  if (v == null) return '(vide)';
  if (v is DateTime) return fmtDate(v);
  final s = v.toString();
  return s.isEmpty ? '(vide)' : s;
}

DashResult computeDash(TableData t, DashConfig cfg) {
  final res = DashResult();
  final rows = t.rows.where((r) {
    for (final e in cfg.filters.entries) {
      if (e.key >= r.length) continue;
      if ((r[e.key]?.toString() ?? '') != e.value) return false;
    }
    return true;
  }).toList();
  res.count = rows.length;

  double val(List<Object?> r, int? c) {
    if (c == null || c >= r.length) return 0;
    final v = r[c];
    return v is double ? v : 0;
  }

  for (final r in rows) {
    res.total1 += val(r, cfg.m1);
    res.total2 += val(r, cfg.m2);
    final b = val(r, cfg.bad);
    res.totalBad += b;
    if (b > 0) res.badRows++;
  }

  List<MapEntry<String, double>> group(int? col) {
    if (col == null) return [];
    final m = <String, double>{};
    for (final r in rows) {
      final k = keyOf(r[col]);
      m[k] = (m[k] ?? 0) + val(r, cfg.m1);
    }
    final l = m.entries.toList();
    l.sort((a, b) => b.value.compareTo(a.value));
    return l;
  }

  res.byA = group(cfg.dimA);
  res.byB = group(cfg.dimB);
  res.byC = group(cfg.dimC);

  // evolution par mois
  final dc = t.dateCol;
  if (dc != null) {
    final m1 = <String, double>{};
    final m2 = <String, double>{};
    for (final r in rows) {
      final d = r[dc];
      if (d is! DateTime) continue;
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      m1[k] = (m1[k] ?? 0) + val(r, cfg.m1);
      m2[k] = (m2[k] ?? 0) + val(r, cfg.m2);
    }
    final keys = m1.keys.toList()..sort();
    res.months = keys;
    res.series1 = [for (final k in keys) m1[k] ?? 0];
    res.series2 = [for (final k in keys) m2[k] ?? 0];
  }

  // carte thermique axe 1 x axe 2
  if (cfg.dimA != null && cfg.dimB != null && cfg.dimA != cfg.dimB) {
    final cols = res.byB.take(8).map((e) => e.key).toList();
    final rowsK = res.byA.take(8).map((e) => e.key).toList();
    final heat = <String, Map<String, double>>{for (final k in rowsK) k: {}};
    for (final r in rows) {
      final a = keyOf(r[cfg.dimA!]);
      final b = keyOf(r[cfg.dimB!]);
      if (!heat.containsKey(a) || !cols.contains(b)) continue;
      heat[a]![b] = (heat[a]![b] ?? 0) + val(r, cfg.m1);
    }
    var mx = 0.0;
    for (final m in heat.values) {
      for (final v in m.values) {
        if (v > mx) mx = v;
      }
    }
    res.heatRows = rowsK;
    res.heatCols = cols;
    res.heat = heat;
    res.heatMax = mx;
  }

  // phrases d'analyse
  String h(int? c) => c == null ? '' : t.headers[c];
  if (res.byA.isNotEmpty && res.total1 > 0) {
    final top = res.byA.first;
    res.insights.add(
        'Meilleur(e) ${h(cfg.dimA).toLowerCase()} : ${top.key} (${fmtNum(top.value / res.total1 * 100, maxDec: 1)} % du total).');
  }
  if (res.byC.length > 1 && cfg.dimC != null) {
    final low = res.byC.last;
    res.insights.add(
        '${h(cfg.dimC)} le plus faible : ${low.key} (${fmtCompact(low.value)}).');
  }
  if (res.months.isNotEmpty) {
    var bi = 0;
    for (var i = 1; i < res.series1.length; i++) {
      if (res.series1[i] > res.series1[bi]) bi = i;
    }
    res.insights.add(
        'Mois le plus fort : ${monthLabel(res.months[bi])} (${fmtCompact(res.series1[bi])}).');
  }
  if (cfg.bad != null && res.count > 0) {
    res.insights.add(
        '${res.badRows} lignes avec ${h(cfg.bad).toLowerCase()} sur ${res.count} (${fmtNum(res.badRows / res.count * 100, maxDec: 1)} %).');
  }
  return res;
}

// ------------------------------------------------------------------ TCD

class PivotResult {
  final List<String> rowKeys;
  final List<String> colKeys;
  final Map<String, double?> cells; // cle : "ligne\u0001colonne"
  final Map<String, double?> rowTotals;
  final Map<String, double?> colTotals;
  final double? grand;
  final double maxCell;
  PivotResult(this.rowKeys, this.colKeys, this.cells, this.rowTotals, this.colTotals,
      this.grand, this.maxCell);
}

double? _aggregate(PivotAgg a, List<double>? l) {
  if (l == null || l.isEmpty) return null;
  switch (a) {
    case PivotAgg.sum:
      return l.fold<double>(0, (p, e) => p + e);
    case PivotAgg.avg:
      return l.fold<double>(0, (p, e) => p + e) / l.length;
    case PivotAgg.count:
      return l.length.toDouble();
    case PivotAgg.min:
      return l.reduce((x, y) => x < y ? x : y);
    case PivotAgg.max:
      return l.reduce((x, y) => x > y ? x : y);
  }
}

PivotResult? computePivot(TableData t, PivotConfig cfg) {
  final rf = cfg.rowField;
  if (rf == null || rf >= t.headers.length) return null;
  final cf = (cfg.colField != null && cfg.colField! < t.headers.length) ? cfg.colField : null;
  final vf = (cfg.valueField != null && cfg.valueField! < t.headers.length)
      ? cfg.valueField
      : null;
  if (cfg.agg != PivotAgg.count && vf == null) return null;

  const sep = '\u0001';
  final cell = <String, List<double>>{};
  final rowL = <String, List<double>>{};
  final colL = <String, List<double>>{};
  final all = <double>[];
  final rks = <String>{};
  final cks = <String>{};
  for (final r in t.rows) {
    final rk = keyOf(r[rf]);
    final ck = cf == null ? 'Total' : keyOf(r[cf]);
    double v = 1;
    if (cfg.agg != PivotAgg.count) {
      final x = r[vf!];
      if (x is! double) continue;
      v = x;
    }
    rks.add(rk);
    cks.add(ck);
    cell.putIfAbsent('$rk$sep$ck', () => <double>[]).add(v);
    rowL.putIfAbsent(rk, () => <double>[]).add(v);
    colL.putIfAbsent(ck, () => <double>[]).add(v);
    all.add(v);
  }
  final rowKeys = rks.toList()..sort(naturalCompare);
  final colKeys = cks.toList()..sort(naturalCompare);
  final cells = <String, double?>{};
  var mx = 0.0;
  cell.forEach((k, l) {
    final v = _aggregate(cfg.agg, l);
    cells[k] = v;
    if (v != null && v > mx) mx = v;
  });
  return PivotResult(
    rowKeys,
    colKeys,
    cells,
    {for (final e in rowL.entries) e.key: _aggregate(cfg.agg, e.value)},
    {for (final e in colL.entries) e.key: _aggregate(cfg.agg, e.value)},
    _aggregate(cfg.agg, all),
    mx,
  );
}
