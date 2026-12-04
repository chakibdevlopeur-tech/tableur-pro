// Graphiques dessines a la main (sans dependance) : tendance, anneau, jauge, mini-courbe, barres.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'dash_theme.dart';
import '../../core/format.dart';

TextPainter _tp(String s, double size, Color c, {FontWeight w = FontWeight.normal}) {
  return TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: c, fontWeight: w)),
    textDirection: TextDirection.ltr,
  )..layout();
}

void _dashedLine(Canvas canvas, Offset a, Offset b, Paint p, {double dash = 4, double gap = 4}) {
  final total = (b - a).distance;
  if (total <= 0) return;
  final dir = (b - a) / total;
  var d = 0.0;
  while (d < total) {
    final e = math.min(d + dash, total);
    canvas.drawLine(a + dir * d, a + dir * e, p);
    d += dash + gap;
  }
}

Path _smooth(List<Offset> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts[0].dx, pts[0].dy);
  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = pts[math.max(i - 1, 0)];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = pts[math.min(i + 2, pts.length - 1)];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path;
}

double _niceMax(double mx) {
  if (mx <= 0) return 1;
  final e = math.pow(10, (math.log(mx) / math.ln10).floor()).toDouble();
  final f = mx / e;
  final nf = f <= 1 ? 1.0 : (f <= 2 ? 2.0 : (f <= 2.5 ? 2.5 : (f <= 5 ? 5.0 : 10.0)));
  return nf * e;
}

// ------------------------------------------------------------------ tendance

/// Aire lumineuse sous une courbe lisse, moyenne en pointilles, pic et derniere valeur reperes.
class TrendPainter extends CustomPainter {
  final List<String> labels;
  final List<double> s1;
  final List<double> s2;
  final DashTheme th;
  final double t;
  TrendPainter(this.labels, this.s1, this.s2, this.th, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const l = 46.0, r = 16.0, top = 26.0, b = 24.0;
    final w = size.width - l - r;
    final h = size.height - top - b;
    final n = s1.length;
    if (w <= 0 || h <= 0 || n == 0) return;
    var mx = 0.0;
    for (final v in s1) {
      if (v > mx) mx = v;
    }
    for (final v in s2) {
      if (v > mx) mx = v;
    }
    final maxV = _niceMax(mx);
    double xAt(int i) => n == 1 ? l + w / 2 : l + w * i / (n - 1);
    double yAt(double v) => top + h - h * (v / maxV) * t;

    final grid = Paint()
      ..color = th.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + h - h * i / 4;
      _dashedLine(canvas, Offset(l, y), Offset(l + w, y), grid, dash: 3, gap: 4);
      final tp = _tp(fmtCompact(maxV * i / 4), 10, th.ink2);
      tp.paint(canvas, Offset(l - 8 - tp.width, y - tp.height / 2));
    }

    final col1 = th.primary;
    final pts = [for (var i = 0; i < n; i++) Offset(xAt(i), yAt(s1[i]))];

    // aire
    if (n > 1) {
      final area = _smooth(pts)
        ..lineTo(xAt(n - 1), top + h)
        ..lineTo(xAt(0), top + h)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, top),
            Offset(0, top + h),
            [col1.withAlpha(th.night ? 120 : 90), col1.withAlpha(0)],
          ),
      );
    }

    // moyenne
    final avg = s1.fold<double>(0, (p, e) => p + e) / n;
    final ya = yAt(avg);
    _dashedLine(
        canvas,
        Offset(l, ya),
        Offset(l + w, ya),
        Paint()
          ..color = th.ink2
          ..strokeWidth = 1.2);
    final avgTp = _tp('moy. ${fmtCompact(avg)}', 9.5, th.ink2);
    avgTp.paint(canvas, Offset(l + w - avgTp.width, ya - avgTp.height - 2));

    // seconde serie
    if (s2.length == n && n > 1) {
      final p2 = [for (var i = 0; i < n; i++) Offset(xAt(i), yAt(s2[i]))];
      canvas.drawPath(
        _smooth(p2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = th.accent,
      );
    }

    // ligne principale (avec halo la nuit)
    final line = _smooth(pts);
    if (th.night) {
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = col1.withAlpha(70)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = col1,
    );

    // pic et derniere valeur
    if (n > 1 && t >= 0.99) {
      var bi = 0;
      for (var i = 1; i < n; i++) {
        if (s1[i] > s1[bi]) bi = i;
      }
      void marker(int i, Color bg, String text) {
        final p = pts[i];
        canvas.drawCircle(p, 5, Paint()..color = th.card);
        canvas.drawCircle(p, 3.6, Paint()..color = bg);
        final tp = _tp(text, 10, th.onColor(bg), w: FontWeight.w700);
        final rw = tp.width + 12;
        var x = p.dx - rw / 2;
        x = math.max(l, math.min(l + w - rw, x));
        final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(x, p.dy - 26, rw, 18), const Radius.circular(9));
        canvas.drawRRect(rect, Paint()..color = bg);
        tp.paint(canvas, Offset(x + 6, p.dy - 26 + (18 - tp.height) / 2));
      }

      marker(bi, th.accent, fmtCompact(s1[bi]));
      if (bi != n - 1) marker(n - 1, th.primary, fmtCompact(s1[n - 1]));
    }

    // axe des mois
    final step = math.max(1, (n / 8).ceil());
    for (var i = 0; i < n; i += step) {
      final tp = _tp(labels[i], 10, th.ink2);
      tp.paint(canvas, Offset(xAt(i) - tp.width / 2, top + h + 8));
    }
  }

  @override
  bool shouldRepaint(covariant TrendPainter old) => true;
}

// -------------------------------------------------------------------- anneaux

/// Anneau de pourcentage (KPI) : part remplie dans la couleur de la tuile.
class RingPainter extends CustomPainter {
  final double frac;
  final Color color;
  final Color track;
  final double stroke;
  final double t;
  final bool glow;
  RingPainter(this.frac, this.color, this.track, this.stroke, this.t, this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.shortestSide / 2 - stroke / 2 - 2,
    );
    canvas.drawArc(
        rect,
        0,
        2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track);
    final sweep = 2 * math.pi * frac.clamp(0.0, 1.0) * t;
    if (sweep <= 0) return;
    if (glow) {
      canvas.drawArc(
          rect,
          -math.pi / 2,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke + 3
            ..strokeCap = StrokeCap.round
            ..color = color.withAlpha(80)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color);
  }

  @override
  bool shouldRepaint(covariant RingPainter old) => true;
}

/// Anneau fin multi-couleurs (repartition).
class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final Color track;
  final double t;
  DonutPainter(this.values, this.colors, this.track, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (p, e) => p + e);
    final stroke = size.shortestSide * 0.13;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.shortestSide / 2 - stroke / 2 - 2,
    );
    canvas.drawArc(
        rect,
        0,
        2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total * t;
      final gap = values.length > 1 ? 0.035 : 0.0;
      if (sweep > gap) {
        canvas.drawArc(
            rect,
            start + gap / 2,
            sweep - gap,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke
              ..strokeCap = StrokeCap.butt
              ..color = colors[i % colors.length]);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) => true;
}

/// Jauge en demi-cercle blanche (carte "a la une").
class GaugePainter extends CustomPainter {
  final double frac;
  final double t;
  GaugePainter(this.frac, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height * 0.62),
      radius: size.width / 2 - stroke,
    );
    canvas.drawArc(
        rect,
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withAlpha(60));
    final sweep = math.pi * frac.clamp(0.0, 1.0) * t;
    if (sweep > 0) {
      canvas.drawArc(
          rect,
          math.pi,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter old) => true;
}

/// Mini-courbe en aire avec un point final (tuiles KPI).
class SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  final double t;
  SparkPainter(this.v, this.color, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    var mn = v.reduce(math.min);
    var mx = v.reduce(math.max);
    if (mx - mn < 1e-9) {
      mn = mn - 1;
      mx = mx + 1;
    }
    const pad = 4.0;
    final w = size.width - 2 * pad;
    final h = size.height - 2 * pad;
    final pts = [
      for (var i = 0; i < v.length; i++)
        Offset(pad + w * i / (v.length - 1), pad + h - h * ((v[i] - mn) / (mx - mn)) * t)
    ];
    final line = _smooth(pts);
    final area = _smooth(pts)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, 0),
            Offset(0, size.height),
            [color.withAlpha(70), color.withAlpha(0)],
          ));
    canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = color);
    canvas.drawCircle(pts.last, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant SparkPainter old) => true;
}

class _AvgLinePainter extends CustomPainter {
  final double frac;
  final Color color;
  _AvgLinePainter(this.frac, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * frac.clamp(0.0, 1.0);
    _dashedLine(
        canvas,
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = color
          ..strokeWidth = 1.4,
        dash: 4,
        gap: 3);
  }

  @override
  bool shouldRepaint(covariant _AvgLinePainter old) => true;
}

// ---------------------------------------------------------------------- barres

/// Anime une valeur de 0 a 1 (relance quand [replay] change).
class Grow extends StatelessWidget {
  final int replay;
  final Widget Function(BuildContext, double) builder;
  const Grow({super.key, required this.replay, required this.builder});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('grow$replay'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => builder(context, t),
    );
  }
}

/// Classement en barres sur piste grise, couleurs variees, moyenne optionnelle en pointilles.
class BarList extends StatelessWidget {
  final List<MapEntry<String, double>> items;
  final DashTheme th;
  final int replay;
  final bool showAvg;
  final double rowHeight;
  final double labelWidth;
  const BarList({
    super.key,
    required this.items,
    required this.th,
    required this.replay,
    this.showAvg = false,
    this.rowHeight = 22,
    this.labelWidth = 92,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text('Aucune donnée', style: TextStyle(color: th.ink2));
    }
    var mx = 0.0;
    var sum = 0.0;
    for (final e in items) {
      if (e.value > mx) mx = e.value;
      sum += e.value;
    }
    final avg = sum / items.length;
    final labelW = labelWidth;
    const valueW = 62.0;
    return Grow(
      replay: replay,
      builder: (context, t) {
        return Stack(
          children: [
            Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  SizedBox(
                    height: rowHeight,
                    child: Row(
                      children: [
                        SizedBox(
                          width: labelW,
                          child: Text(items[i].key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: th.ink)),
                        ),
                        Expanded(
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              Container(
                                height: 10,
                                decoration: BoxDecoration(
                                  color: th.surf2,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              FractionallySizedBox(
                                widthFactor: mx <= 0
                                    ? 0.0
                                    : ((items[i].value / mx) * t).clamp(0.0, 1.0).toDouble(),
                                child: Container(
                                  height: 10,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      th.seriesAt(i).withAlpha(150),
                                      th.seriesAt(i),
                                    ]),
                                    borderRadius: BorderRadius.circular(5),
                                    boxShadow: th.night
                                        ? [
                                            BoxShadow(
                                                color: th.seriesAt(i).withAlpha(70),
                                                blurRadius: 8)
                                          ]
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: valueW,
                          child: Text(fmtCompact(items[i].value),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: th.ink)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (showAvg && mx > 0)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(left: labelW, right: valueW),
                  child: CustomPaint(painter: _AvgLinePainter((avg / mx) * t, th.ink2)),
                ),
              ),
          ],
        );
      },
    );
  }
}
