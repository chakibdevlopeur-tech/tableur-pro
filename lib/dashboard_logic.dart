// Calculs du tableau de bord : detection automatique des colonnes et agregations.
import 'dart:math' as math;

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

bool hasKw(String h, List<String> kws) {
  final n = _norm(h);
  return kws.any((k) => n.contains(k));
}

/// Colonne calculee (Annee, Mois) retrouvee par son nom.
int? virtualCol(TableData t, String name) {
  for (var c = 0; c < t.headers.length; c++) {
    if (t.virtual[c] && t.headers[c] == name) return c;
  }
  return null;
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
      if (!used.contains(c) && hasKw(t.headers[c], kws)) return c;
    }
    return null;
  }

  cfg.m1 = find(['vente', 'montant', 'chiffre', 'revenu', 'revenue', 'sales', 'amount', 'total']);
  if (cfg.m1 == null) {
    for (final c in nums) {
      if (!hasKw(t.headers[c], ['quant', 'remise', 'retour', 'cout', 'cost', 'prix'])) {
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
  int? fourth;
  for (final c in cands) {
    if (c != cfg.dimA && c != cfg.dimB && c != cfg.dimC) {
      fourth = c;
      break;
    }
  }
  cfg.dimD = fourth ?? cfg.dimB;

  // comme la macro : on ouvre sur la derniere annee
  final yc = virtualCol(t, 'Année');
  if (yc != null) {
    final ys = t.distinct(yc).where((y) => y.isNotEmpty).toList();
    if (ys.isNotEmpty) cfg.filters[yc] = {ys.last};
  }
  return cfg;
}

// ---------------------------------------------------------------- resultats

class Period {
  double t1 = 0, t2 = 0, bad = 0;
  int count = 0, badRows = 0;

  void add(List<Object?> r, DashConfig cfg) {
    t1 += _val(r, cfg.m1);
    t2 += _val(r, cfg.m2);
    final b = _val(r, cfg.bad);
    bad += b;
    if (b > 0) badRows++;
    count++;
  }
}

double _val(List<Object?> r, int? c) {
  if (c == null || c >= r.length) return 0;
  final v = r[c];
  return v is double ? v : 0;
}

class KpiData {
  final String title;
  final String valueText;
  final String icon;
  final bool pct;
  final double ring; // 0..1 pour les KPI en pourcentage
  final List<double> spark;
  final String? change; // ex: "▲ 12,3 %"
  final bool? good; // vrai = bonne evolution
  final bool comparable;
  final int pol;
  KpiData({
    required this.title,
    required this.valueText,
    required this.icon,
    required this.pct,
    required this.ring,
    required this.spark,
    required this.change,
    required this.good,
    required this.comparable,
    required this.pol,
  });
}

class AlertData {
  final int level; // 0 ok, 1 attention, 2 critique
  final String text;
  AlertData(this.level, this.text);
}

class DashResult {
  Period cur = Period();
  Period? prev;
  String prevTag = '';
  String periodTag = 'Tout';
  int count = 0;
  bool isSales = false;

  List<MapEntry<String, double>> byA = [];
  List<MapEntry<String, double>> byB = [];
  List<MapEntry<String, double>> byC = [];
  List<MapEntry<String, double>> byD = [];
  String dField = '';

  List<String> months = [];
  List<double> series1 = [];
  List<double> series2 = [];

  List<String> heatRows = [];
  List<String> heatCols = [];
  Map<String, Map<String, double>> heat = {};

  List<KpiData> kpis = [];
  List<AlertData> alerts = [];

  String title = '';
  String subtitle = '';
  String eyebrow = '';
  String headline = '';
  String subline = '';
  String bigLabel = '';
  String bigValue = '';
  String? pillText;
  bool? pillGood;
  double? gaugeFrac;
  String gaugePct = '';
  String gaugeCap = '';
  String note = '';
}

String keyOf(Object? v) {
  if (v == null) return '(vide)';
  if (v is DateTime) return fmtDate(v);
  final s = v.toString();
  return s.isEmpty ? '(vide)' : s;
}

String _mm(Object? v) {
  final s = v?.toString() ?? '';
  return s.length >= 7 ? s.substring(5) : '';
}

Period _sum(List<List<Object?>> rows, DashConfig cfg) {
  final p = Period();
  for (final r in rows) {
    p.add(r, cfg);
  }
  return p;
}

List<MapEntry<String, double>> _group(List<List<Object?>> rows, int? col, int? mcol) {
  if (col == null) return [];
  final m = <String, double>{};
  for (final r in rows) {
    final k = keyOf(r[col]);
    m[k] = (m[k] ?? 0) + _val(r, mcol);
  }
  final l = m.entries.toList();
  l.sort((a, b) => b.value.compareTo(a.value));
  return l;
}

DashResult computeDash(TableData t, DashConfig cfg) {
  final res = DashResult();
  final yc = virtualCol(t, 'Année');
  final mc = virtualCol(t, 'Mois');
  String h(int? c) => (c == null || c >= t.headers.length) ? '' : t.headers[c];

  bool pass(List<Object?> r, int? skip) {
    for (final e in cfg.filters.entries) {
      if (e.key == skip || e.value.isEmpty || e.key >= r.length) continue;
      if (!e.value.contains(r[e.key]?.toString() ?? '')) return false;
    }
    return true;
  }

  final rows = <List<Object?>>[
    for (final r in t.rows)
      if (pass(r, null)) r
  ];
  res.count = rows.length;
  final cur = _sum(rows, cfg);
  res.cur = cur;
  res.isSales = hasKw(h(cfg.m1), ['vente', 'sales', 'chiffre', 'revenu']);
  res.title = res.isSales ? 'Performance des ventes' : 'Performance des données';

  // periode choisie et periode precedente (memes mois de l'annee d'avant)
  if (yc != null && cfg.filters[yc] != null && cfg.filters[yc]!.isNotEmpty) {
    res.periodTag = cfg.filters[yc]!.toList().join(', ');
  }
  if (yc != null && mc != null) {
    final sel = cfg.filters[yc];
    if (sel != null && sel.length == 1) {
      final y = int.tryParse(sel.first);
      if (y != null) {
        final months = <String>{};
        for (final r in rows) {
          final m = _mm(r[mc]);
          if (m.isNotEmpty) months.add(m);
        }
        final pRows = <List<Object?>>[
          for (final r in t.rows)
            if (pass(r, yc) && r[yc]?.toString() == '${y - 1}' && months.contains(_mm(r[mc]))) r
        ];
        if (pRows.isNotEmpty) {
          res.prev = _sum(pRows, cfg);
          res.prevTag = '${y - 1}';
        }
      }
    }
  }
  final prev = res.prev;

  // regroupements
  res.byA = _group(rows, cfg.dimA, cfg.m1);
  res.byB = _group(rows, cfg.dimB, cfg.m1);
  res.byC = _group(rows, cfg.dimC, cfg.m1);
  final dMeasure = cfg.bad ?? cfg.m2;
  res.dField = h(dMeasure);
  res.byD = _group(rows, cfg.dimD, dMeasure);

  // evolution par mois
  final dc = t.dateCol;
  final monthMap = <String, Period>{};
  if (dc != null) {
    for (final r in rows) {
      final d = r[dc];
      if (d is! DateTime) continue;
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      monthMap.putIfAbsent(k, () => Period()).add(r, cfg);
    }
  }
  final mKeys = monthMap.keys.toList()..sort();
  res.months = mKeys;
  res.series1 = [for (final k in mKeys) monthMap[k]!.t1];
  res.series2 = [for (final k in mKeys) monthMap[k]!.t2];

  // carte thermique : axe 1 x mois (12 derniers mois)
  if (cfg.dimA != null && dc != null && mKeys.isNotEmpty) {
    final cols = mKeys.length > 12 ? mKeys.sublist(mKeys.length - 12) : mKeys;
    final rowsK = res.byA.take(8).map((e) => e.key).toList();
    final heat = <String, Map<String, double>>{for (final k in rowsK) k: {}};
    for (final r in rows) {
      final d = r[dc];
      if (d is! DateTime) continue;
      final mk = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      final a = keyOf(r[cfg.dimA!]);
      if (!heat.containsKey(a) || !cols.contains(mk)) continue;
      heat[a]![mk] = (heat[a]![mk] ?? 0) + _val(r, cfg.m1);
    }
    res.heatRows = rowsK;
    res.heatCols = cols;
    res.heat = heat;
  }

  // indicateurs (KPI)
  List<double> sp(double Function(Period) f) => [for (final k in mKeys) f(monthMap[k]!)];
  double marge(Period p) => p.t1 == 0 ? 0 : (p.t1 - p.t2) / p.t1;
  double moy(Period p) => p.count == 0 ? 0 : p.t1 / p.count;
  final costLike = hasKw(h(cfg.m2), ['cout', 'cost', 'charge', 'depense', 'achat']);
  final noun = res.isSales ? 'Transactions' : 'Enregistrements';

  void addK(String title, double cv, double? pv,
      {required int pol,
      required String icon,
      required List<double> spark,
      String fmt = 'n'}) {
    String? chg;
    bool? up;
    if (pv != null && pol != 0) {
      if (fmt == 'p') {
        final d = (cv - pv) * 100;
        chg = '${d >= 0 ? '▲' : '▼'} ${fmtNum(d.abs(), maxDec: 1)} pt';
        up = d >= 0;
      } else if (pv != 0) {
        final c = (cv - pv) / pv.abs();
        chg = '${c >= 0 ? '▲' : '▼'} ${fmtNum(c.abs() * 100, maxDec: 1)} %';
        up = c >= 0;
      }
    }
    final String vt;
    if (fmt == 'p') {
      vt = '${fmtNum(cv * 100, maxDec: 1)} %';
    } else if (fmt == 'i') {
      vt = fmtNum(cv, maxDec: 0);
    } else {
      vt = fmtCompact(cv);
    }
    res.kpis.add(KpiData(
      title: title,
      valueText: vt,
      icon: icon,
      pct: fmt == 'p',
      ring: fmt == 'p' ? cv.clamp(0.0, 1.0).toDouble() : 0.0,
      spark: spark,
      change: chg,
      good: up == null ? null : (up == (pol > 0)),
      comparable: pv != null && pol != 0,
      pol: pol,
    ));
  }

  if (cfg.m1 != null) {
    addK('Total ${h(cfg.m1)}', cur.t1, prev?.t1,
        pol: 1, icon: res.isSales ? 'money' : 'chart', spark: sp((p) => p.t1));
  }
  if (cfg.m2 != null) {
    addK('Total ${h(cfg.m2)}', cur.t2, prev?.t2,
        pol: costLike ? -1 : 1, icon: 'cost', spark: sp((p) => p.t2));
    addK('Marge %', marge(cur), prev == null ? null : marge(prev),
        pol: 1, icon: 'percent', spark: sp(marge), fmt: 'p');
  }
  addK(noun, cur.count.toDouble(), prev?.count.toDouble(),
      pol: 1, icon: 'records', spark: sp((p) => p.count.toDouble()), fmt: 'i');
  if (cfg.m1 != null) {
    addK('Moy. ${h(cfg.m1)}', moy(cur), prev == null ? null : moy(prev),
        pol: 1, icon: 'avg', spark: sp(moy));
  }
  if (cfg.bad != null) {
    addK('Total ${h(cfg.bad)}', cur.bad, prev?.bad,
        pol: -1, icon: 'alert', spark: sp((p) => p.bad), fmt: 'i');
  }
  if (cfg.dimA != null) {
    if (res.kpis.length < 6) {
      addK('Nombre de ${h(cfg.dimA).toLowerCase()}', res.byA.length.toDouble(), null,
          pol: 0, icon: 'pin', spark: const [], fmt: 'i');
    }
    if (res.kpis.length < 6 && cur.t1 != 0 && res.byA.isNotEmpty) {
      addK('Part du leader · ${h(cfg.dimA)}', res.byA.first.value / cur.t1, null,
          pol: 0, icon: 'trophy', spark: const [], fmt: 'p');
    }
  }
  if (res.kpis.length > 6) res.kpis = res.kpis.sublist(0, 6);

  // carte "a la une"
  res.eyebrow = 'À LA UNE  ·  ${res.periodTag}';
  final total = cur.t1;
  final mName = h(cfg.m1);
  if (res.byA.length >= 2 && total != 0) {
    final share = (res.byA[0].value + res.byA[1].value) / total * 100;
    res.headline =
        '${res.byA[0].key} et ${res.byA[1].key} concentrent ${fmtNum(share, maxDec: 0)} % du total ($mName).';
  } else if (res.byA.isNotEmpty) {
    res.headline = 'Top ${h(cfg.dimA).toLowerCase()} : ${res.byA[0].key}.';
  } else {
    res.headline = 'Aucune donnée pour les filtres actuels.';
  }
  if (res.series1.length >= 3) {
    final avg = res.series1.reduce((a, b) => a + b) / res.series1.length;
    var bi = 0;
    for (var i = 1; i < res.series1.length; i++) {
      if (res.series1[i] > res.series1[bi]) bi = i;
    }
    if (avg > 0) {
      res.headline +=
          ' ${monthLabel(res.months[bi])} est le pic à ${fmtCompact(res.series1[bi])}, ${fmtNum((res.series1[bi] / avg - 1) * 100, maxDec: 0)} % au-dessus de la moyenne.';
    }
  }
  if (res.byA.length >= 2) {
    final low = res.byA.last;
    res.subline =
        'Top ${h(cfg.dimA)} : ${res.byA.first.key} - ${fmtCompact(res.byA.first.value)} sur ${fmtCompact(total)}    Plus bas : ${low.key} - ${fmtCompact(low.value)}';
  }
  res.bigLabel = 'Total $mName  ·  ${res.periodTag}';
  res.bigValue = total.abs() >= 1e9 ? fmtCompact(total) : fmtNum(total, maxDec: 0);
  res.note = '${fmtNum(res.count.toDouble(), maxDec: 0)} ${noun.toLowerCase()} dans les filtres actuels';
  if (prev != null && prev.t1 != 0) {
    final c = (cur.t1 - prev.t1) / prev.t1.abs();
    res.pillText = '${c >= 0 ? '▲' : '▼'} ${fmtNum(c.abs() * 100, maxDec: 1)} %  vs ${res.prevTag}';
    res.pillGood = c >= 0;
    final ratio = cur.t1 / prev.t1;
    res.gaugeFrac = ratio.clamp(0.0, 1.0).toDouble();
    res.gaugePct = '${fmtNum(ratio * 100, maxDec: 0)} %';
    res.gaugeCap = 'de ${res.prevTag}';
  }

  // alertes
  final al = <AlertData>[];
  if (prev != null && prev.t1 != 0) {
    final c = (cur.t1 - prev.t1) / prev.t1.abs();
    final lvl = c < -0.10 ? 2 : (c < 0 ? 1 : 0);
    al.add(AlertData(lvl,
        '$mName ${c >= 0 ? '+' : '-'}${fmtNum(c.abs() * 100, maxDec: 1)} % vs ${res.prevTag}'));
  } else if (res.byA.isNotEmpty && total != 0) {
    final s = res.byA.first.value / total;
    al.add(AlertData(s >= 0.5 ? 2 : (s >= 0.35 ? 1 : 0),
        '${res.byA.first.key} (leader) représente ${fmtNum(s * 100, maxDec: 0)} % du total ($mName)'));
  } else {
    al.add(AlertData(0, 'Aucune donnée pour les filtres actuels'));
  }
  if (cfg.bad != null && cur.count > 0) {
    final rate = cur.bad / cur.count;
    al.add(AlertData(rate >= 0.15 ? 2 : (rate >= 0.08 ? 1 : 0),
        '${h(cfg.bad)} : ${fmtNum(rate * 100, maxDec: 1)} % par ligne'));
  } else if (res.byA.length > 3 && total != 0) {
    final top3 = res.byA.take(3).fold<double>(0, (p, e) => p + e.value) / total;
    al.add(AlertData(top3 >= 0.8 ? 2 : (top3 >= 0.6 ? 1 : 0),
        'Les 3 premiers (${h(cfg.dimA)}) pèsent ${fmtNum(top3 * 100, maxDec: 0)} %'));
  } else {
    al.add(AlertData(0, 'Concentration : trop peu d’éléments pour la mesurer'));
  }

  // qualite des donnees (sur toutes les donnees)
  var nonVirtual = 0;
  for (var c = 0; c < t.headers.length; c++) {
    if (!t.virtual[c]) nonVirtual++;
  }
  var blankRows = 0;
  var dupRows = 0;
  final seen = <String>{};
  for (final r in t.rows) {
    var blank = false;
    for (var c = 0; c < nonVirtual; c++) {
      final v = r[c];
      if (v == null || (v is String && v.trim().isEmpty)) {
        blank = true;
        break;
      }
    }
    if (blank) blankRows++;
    if (!seen.add(r.sublist(0, nonVirtual).join('|'))) dupRows++;
  }
  final issues = blankRows + dupRows;
  final n = t.rows.length;
  final dq = n == 0 ? 0.0 : issues / n;
  al.add(AlertData(
      dq >= 0.10 ? 2 : (issues > 0 ? 1 : 0),
      issues == 0
          ? 'Aucun problème de qualité des données'
          : '${fmtNum(issues.toDouble(), maxDec: 0)} problèmes de données (lignes vides ou doublons)'));

  // valeurs atypiques de la mesure principale (sur toutes les donnees)
  if (cfg.m1 != null && n > 4) {
    final vals = <double>[
      for (final r in t.rows)
        if (r[cfg.m1!] is double) r[cfg.m1!] as double
    ]..sort();
    if (vals.length > 4) {
      final q1 = vals[(vals.length * 0.25).floor()];
      final q3 = vals[math.min(vals.length - 1, (vals.length * 0.75).floor())];
      final lim = q3 + 3 * (q3 - q1);
      final out = vals.where((v) => v > lim).length;
      final rate = out / vals.length;
      al.add(AlertData(
          rate >= 0.05 ? 2 : (out > 0 ? 1 : 0),
          out == 0
              ? 'Aucune valeur atypique pour $mName'
              : '$out valeurs atypiques pour $mName'));
    }
  }
  while (al.length < 4) {
    al.add(AlertData(0, 'Contrôle non applicable'));
  }
  res.alerts = al;

  // sous-titre
  final parts = <String>[];
  if (t.dateCol != null && mKeys.isNotEmpty) {
    parts.add('${monthLabel(mKeys.first)} – ${monthLabel(mKeys.last)}');
  }
  parts.add('${fmtNum(res.count.toDouble(), maxDec: 0)} lignes');
  res.subtitle = parts.join('   ·   ');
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
