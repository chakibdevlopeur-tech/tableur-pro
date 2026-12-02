// Tableau de bord : filtres, indicateurs (KPI), graphiques, carte thermique.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dashboard_logic.dart';
import 'format.dart';
import 'models.dart';
import 'table_data.dart';
import 'workbook.dart';

const List<Color> kPalette = [
  Color(0xFF217346),
  Color(0xFF2F6FDE),
  Color(0xFFE8A317),
  Color(0xFFD1495B),
  Color(0xFF7B5EA7),
  Color(0xFF2A9D8F),
  Color(0xFF8D99AE),
  Color(0xFFEF7B45),
];

const String _all = '__all__';

class DashboardView extends StatelessWidget {
  final Workbook wb;
  final int sheetIndex;
  const DashboardView({super.key, required this.wb, required this.sheetIndex});

  @override
  Widget build(BuildContext context) {
    final sh = wb.sheets[sheetIndex];
    final cfg = sh.dash;
    final t = wb.tableData();
    if (cfg == null || t.rows.isEmpty || cfg.m1 == null || cfg.dimA == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Données insuffisantes : il faut au moins une colonne numérique et une colonne de catégories dans la première feuille.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final res = computeDash(t, cfg);
    String h(int? c) => c == null ? '' : t.headers[c];

    return LayoutBuilder(builder: (context, bc) {
      final w = bc.maxWidth - 32;
      final kpiPer = w > 1000 ? 6 : (w > 640 ? 3 : 2);
      final chartPer = w > 900 ? 2 : 1;
      double cw(int n) => (w - 12 * (n - 1)) / n;

      final kpis = <_Kpi>[
        _Kpi('Total ${h(cfg.m1)}', fmtCompact(res.total1), '${res.count} lignes', kPalette[0]),
        if (cfg.m2 != null)
          _Kpi('Total ${h(cfg.m2)}', fmtCompact(res.total2), '', kPalette[1]),
        if (cfg.m2 != null && res.total1 != 0)
          _Kpi(
              'Marge',
              '${fmtNum((res.total1 - res.total2) / res.total1 * 100, maxDec: 1)} %',
              fmtCompact(res.total1 - res.total2),
              kPalette[2]),
        _Kpi('Nombre de lignes', fmtNum(res.count.toDouble(), maxDec: 0), '', kPalette[4]),
        _Kpi(
            'Moyenne ${h(cfg.m1)} / ligne',
            res.count == 0 ? '0' : fmtCompact(res.total1 / res.count),
            '',
            kPalette[5]),
        if (cfg.bad != null)
          _Kpi(
              'Total ${h(cfg.bad)}',
              fmtNum(res.totalBad, maxDec: 0),
              res.count == 0
                  ? ''
                  : '${fmtNum(res.badRows / res.count * 100, maxDec: 1)} % des lignes',
              kPalette[3])
        else if (res.byA.isNotEmpty)
          _Kpi('Leader ${h(cfg.dimA)}', res.byA.first.key, fmtCompact(res.byA.first.value),
              kPalette[3]),
      ];

      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tableau de bord',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(
                'Généré automatiquement à partir de la feuille « ${wb.sheets[wb.dataSheet].name} » · ${t.rows.length} lignes',
                style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            _filters(t, cfg),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final k in kpis) SizedBox(width: cw(kpiPer), child: _kpiCard(k)),
              ],
            ),
            const SizedBox(height: 12),
            if (res.count == 0)
              const Panel(
                title: 'Aucune donnée',
                child: Text('Aucune ligne ne correspond aux filtres choisis.'),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: cw(chartPer),
                    child: Panel(
                      title: '${h(cfg.m1)} par ${h(cfg.dimA).toLowerCase()}',
                      child: HBars(items: res.byA.take(10).toList(), color: kPalette[0]),
                    ),
                  ),
                  if (res.months.isNotEmpty)
                    SizedBox(
                      width: cw(chartPer),
                      child: Panel(
                        title:
                            'Évolution mensuelle · ${h(cfg.m1)}${cfg.m2 != null ? ' et ${h(cfg.m2)}' : ''}',
                        child: Column(
                          children: [
                            SizedBox(
                              height: 220,
                              child: CustomPaint(
                                size: Size.infinite,
                                painter: LineChartPainter(
                                  [for (final m in res.months) monthLabel(m)],
                                  [res.series1, if (cfg.m2 != null) res.series2],
                                  [kPalette[0], kPalette[1]],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(children: [
                              _legendDot(kPalette[0], h(cfg.m1)),
                              if (cfg.m2 != null) ...[
                                const SizedBox(width: 14),
                                _legendDot(kPalette[1], h(cfg.m2)),
                              ],
                            ]),
                          ],
                        ),
                      ),
                    ),
                  if (cfg.dimB != null && res.byB.isNotEmpty)
                    SizedBox(
                      width: cw(chartPer),
                      child: Panel(
                        title: 'Répartition par ${h(cfg.dimB).toLowerCase()}',
                        child: _donut(res.byB),
                      ),
                    ),
                  if (cfg.dimC != null && res.byC.isNotEmpty)
                    SizedBox(
                      width: cw(chartPer),
                      child: Panel(
                        title: 'Top 5 · ${h(cfg.dimC)}',
                        child: HBars(
                          items: res.byC.take(5).toList(),
                          color: kPalette[2],
                          rank: true,
                        ),
                      ),
                    ),
                  if (res.heatRows.isNotEmpty)
                    SizedBox(
                      width: w,
                      child: Panel(
                        title:
                            'Carte thermique · ${h(cfg.dimA)} × ${h(cfg.dimB)} (${h(cfg.m1)})',
                        child: _heat(res),
                      ),
                    ),
                  if (res.insights.isNotEmpty)
                    SizedBox(
                      width: w,
                      child: Panel(
                        title: 'À retenir',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final s in res.insights)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.bolt, size: 18, color: Color(0xFFE8A317)),
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(s)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            if (wb.isAdmin) ...[
              const SizedBox(height: 12),
              _adminPanel(t, cfg),
            ],
            const SizedBox(height: 24),
          ],
        ),
      );
    });
  }

  // ------------------------------------------------------------------ pieces

  Widget _kpiCard(_Kpi k) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 52,
            decoration: BoxDecoration(color: k.color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 4),
                Text(k.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(k.sub.isEmpty ? ' ' : k.sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: k.color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  Widget _donut(List<MapEntry<String, double>> items) {
    final shown = items.take(7).toList();
    final total = items.fold<double>(0.0, (p, e) => p + (e.value < 0 ? 0.0 : e.value));
    return Row(
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: CustomPaint(
            painter: DonutPainter(
              [for (final e in shown) (e.value < 0 ? 0.0 : e.value)],
              kPalette,
            ),
            child: Center(
              child: Text(fmtCompact(total),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < shown.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: kPalette[i % kPalette.length], shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(shown[i].key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12))),
                    Text(
                        total > 0
                            ? '${fmtNum(shown[i].value / total * 100, maxDec: 1)} %'
                            : '',
                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ]),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heat(DashResult res) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const FixedColumnWidth(92),
        columnWidths: const {0: FixedColumnWidth(130)},
        border: TableBorder.all(color: const Color(0xFFEDEDED)),
        children: [
          TableRow(children: [
            const SizedBox(height: 28),
            for (final c in res.heatCols)
              Container(
                height: 28,
                alignment: Alignment.center,
                child: Text(c,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
          ]),
          for (final r in res.heatRows)
            TableRow(children: [
              Container(
                height: 30,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 8),
                child: Text(r,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              for (final c in res.heatCols)
                Builder(builder: (context) {
                  final v = res.heat[r]?[c] ?? 0;
                  final a = res.heatMax <= 0 ? 0.0 : (v / res.heatMax).clamp(0.0, 1.0).toDouble();
                  return Container(
                    height: 30,
                    alignment: Alignment.center,
                    color: Color.fromARGB((20 + 190 * a).round(), 33, 115, 70),
                    child: Text(fmtCompact(v),
                        style: TextStyle(
                            fontSize: 12,
                            color: a > 0.6 ? Colors.white : Colors.black87)),
                  );
                }),
            ]),
        ],
      ),
    );
  }

  Widget _filters(TableData t, DashConfig cfg) {
    final cols = <int>[];
    for (var c = 0; c < t.headers.length; c++) {
      if (t.kinds[c] != ColKind.text) continue;
      if (t.virtual[c] && t.headers[c] != 'Année') continue;
      final d = t.distinct(c).length;
      if (d >= 2 && d <= 30) cols.add(c);
    }
    // l'annee en premier
    cols.sort((a, b) {
      final va = t.virtual[a] ? 0 : 1;
      final vb = t.virtual[b] ? 0 : 1;
      return va != vb ? va.compareTo(vb) : a.compareTo(b);
    });
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.filter_alt_outlined, color: Colors.black54),
        for (final c in cols)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: cfg.filters.containsKey(c) ? const Color(0xFFE4F1EA) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: cfg.filters.containsKey(c)
                      ? const Color(0xFF217346)
                      : const Color(0xFFD0D0D0)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: cfg.filters[c] ?? _all,
                isDense: true,
                items: [
                  DropdownMenuItem(value: _all, child: Text('${t.headers[c]} : tous')),
                  for (final v in t.distinct(c))
                    DropdownMenuItem(value: v, child: Text(v.isEmpty ? '(vide)' : v)),
                ],
                onChanged: (v) {
                  if (v == null || v == _all) {
                    cfg.filters.remove(c);
                  } else {
                    cfg.filters[c] = v;
                  }
                  wb.refresh();
                },
              ),
            ),
          ),
        if (cfg.filters.isNotEmpty)
          TextButton.icon(
            onPressed: () {
              cfg.filters.clear();
              wb.refresh();
            },
            icon: const Icon(Icons.clear, size: 16),
            label: const Text('Réinitialiser'),
          ),
      ],
    );
  }

  Widget _adminPanel(TableData t, DashConfig cfg) {
    final nums = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.number) MapEntry(c, t.headers[c])
    ];
    final cats = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.text && t.distinct(c).length >= 2 && t.distinct(c).length <= 60)
          MapEntry(c, t.headers[c])
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.settings_outlined),
        title: const Text('Paramètres de la macro (admin uniquement)'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _drop('Mesure principale', cfg.m1, nums, false, (v) => cfg.m1 = v),
                _drop('Mesure secondaire', cfg.m2, nums, true, (v) => cfg.m2 = v),
                _drop('Mesure négative', cfg.bad, nums, true, (v) => cfg.bad = v),
                _drop('Axe 1 (barres)', cfg.dimA, cats, false, (v) => cfg.dimA = v),
                _drop('Axe 2 (anneau)', cfg.dimB, cats, true, (v) => cfg.dimB = v),
                _drop('Axe 3 (top 5)', cfg.dimC, cats, true, (v) => cfg.dimC = v),
                OutlinedButton.icon(
                  onPressed: () {
                    final n = autoDetect(t);
                    cfg.m1 = n.m1;
                    cfg.m2 = n.m2;
                    cfg.bad = n.bad;
                    cfg.dimA = n.dimA;
                    cfg.dimB = n.dimB;
                    cfg.dimC = n.dimC;
                    cfg.filters.clear();
                    wb.refresh();
                  },
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Détection automatique'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drop(String label, int? value, List<MapEntry<int, String>> items, bool allowNone,
      void Function(int?) set) {
    final valid = items.any((e) => e.key == value);
    return SizedBox(
      width: 200,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: valid ? value : -1,
            isDense: true,
            isExpanded: true,
            items: [
              if (allowNone || !valid) const DropdownMenuItem(value: -1, child: Text('—')),
              for (final e in items) DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) {
              set(v == null || v < 0 ? null : v);
              wb.refresh();
            },
          ),
        ),
      ),
    );
  }
}

class _Kpi {
  final String label, value, sub;
  final Color color;
  _Kpi(this.label, this.value, this.sub, this.color);
}

// ------------------------------------------------------------------- widgets

class Panel extends StatelessWidget {
  final String title;
  final Widget child;
  const Panel({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class HBars extends StatelessWidget {
  final List<MapEntry<String, double>> items;
  final Color color;
  final bool rank;
  const HBars({super.key, required this.items, required this.color, this.rank = false});

  @override
  Widget build(BuildContext context) {
    var mx = 0.0;
    for (final e in items) {
      if (e.value > mx) mx = e.value;
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                if (rank)
                  SizedBox(
                    width: 22,
                    child: Text('${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black45)),
                  ),
                SizedBox(
                  width: 96,
                  child: Text(items[i].key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 14,
                        decoration: BoxDecoration(
                            color: const Color(0xFFF0F0F0),
                            borderRadius: BorderRadius.circular(4)),
                      ),
                      FractionallySizedBox(
                        widthFactor: mx <= 0 ? 0.0 : (items[i].value / mx).clamp(0.0, 1.0).toDouble(),
                        child: Container(
                          height: 14,
                          decoration: BoxDecoration(
                              color: color, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(fmtCompact(items[i].value),
                      textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  DonutPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (p, e) => p + e);
    if (total <= 0) return;
    final stroke = size.shortestSide * 0.2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.shortestSide / 2 - stroke / 2,
    );
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i % colors.length];
      canvas.drawArc(rect, start, math.max(0.0, sweep - (values.length > 1 ? 0.02 : 0.0)), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) => true;
}

class LineChartPainter extends CustomPainter {
  final List<String> labels;
  final List<List<double>> series;
  final List<Color> colors;
  LineChartPainter(this.labels, this.series, this.colors);

  void _text(Canvas c, String s, Offset o, {bool right = false, bool center = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: const TextStyle(fontSize: 10, color: Color(0xFF777777))),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = o.dx;
    if (right) dx -= tp.width;
    if (center) dx -= tp.width / 2;
    tp.paint(c, Offset(dx, o.dy - tp.height / 2));
  }

  double _nice(double mx) {
    final e = math.pow(10, (math.log(mx) / math.ln10).floor()).toDouble();
    final f = mx / e;
    final nf = f <= 1 ? 1.0 : (f <= 2 ? 2.0 : (f <= 2.5 ? 2.5 : (f <= 5 ? 5.0 : 10.0)));
    return nf * e;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const l = 52.0, r = 10.0, t = 10.0, b = 26.0;
    final w = size.width - l - r;
    final h = size.height - t - b;
    if (w <= 0 || h <= 0 || labels.isEmpty) return;
    var mx = 0.0;
    for (final s in series) {
      for (final v in s) {
        if (v > mx) mx = v;
      }
    }
    if (mx <= 0) mx = 1;
    final top = _nice(mx);
    final grid = Paint()
      ..color = const Color(0xFFE6E6E6)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = t + h - h * i / 4;
      canvas.drawLine(Offset(l, y), Offset(l + w, y), grid);
      _text(canvas, fmtCompact(top * i / 4), Offset(l - 6, y), right: true);
    }
    final n = labels.length;
    double xAt(int i) => n == 1 ? l + w / 2 : l + w * i / (n - 1);
    double yAt(double v) => t + h - h * (v / top);

    for (var k = 0; k < series.length; k++) {
      final s = series[k];
      if (s.isEmpty) continue;
      final color = colors[k % colors.length];
      final path = Path();
      for (var i = 0; i < s.length; i++) {
        final x = xAt(i);
        final y = yAt(s[i]);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      if (k == 0 && s.length > 1) {
        final area = Path.from(path)
          ..lineTo(xAt(s.length - 1), t + h)
          ..lineTo(xAt(0), t + h)
          ..close();
        canvas.drawPath(area, Paint()..color = color.withAlpha(30));
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
      if (s.length <= 30) {
        for (var i = 0; i < s.length; i++) {
          canvas.drawCircle(Offset(xAt(i), yAt(s[i])), 2.6, Paint()..color = color);
        }
      }
    }
    final step = math.max(1, (n / 7).ceil());
    for (var i = 0; i < n; i += step) {
      _text(canvas, labels[i], Offset(xAt(i), t + h + 14), center: true);
    }
  }

  @override
  bool shouldRepaint(covariant LineChartPainter old) => true;
}
