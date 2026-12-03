// Tableau de bord au design "Flagship" (comme la macro VBA) : barre latérale de filtres,
// carte "à la une", 6 KPI, graphiques, carte thermique, classement et alertes.

import 'package:flutter/material.dart';

import 'dash_charts.dart';
import 'dash_theme.dart';
import 'dashboard_logic.dart';
import 'format.dart';
import 'models.dart';
import 'table_data.dart';
import 'workbook.dart';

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
    final th = DashTheme.of(cfg.night, cfg.accent);
    final d = _D(context, wb, cfg, t, res, th);
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: cfg.night ? Brightness.dark : Brightness.light,
        colorSchemeSeed: th.primary,
      ),
      child: Material(color: th.bg, child: d.page()),
    );
  }
}

class _S {
  final int flex;
  final Widget child;
  _S(this.flex, this.child);
}

IconData _icon(String k) {
  switch (k) {
    case 'money':
      return Icons.payments_outlined;
    case 'cost':
      return Icons.account_balance_wallet_outlined;
    case 'percent':
      return Icons.percent;
    case 'records':
      return Icons.receipt_long_outlined;
    case 'avg':
      return Icons.calculate_outlined;
    case 'alert':
      return Icons.warning_amber_rounded;
    case 'trophy':
      return Icons.emoji_events_outlined;
    case 'pin':
      return Icons.place_outlined;
    default:
      return Icons.bar_chart_rounded;
  }
}

IconData _dimIcon(String header) {
  if (hasKw(header, ['region', 'ville', 'pays', 'zone', 'wilaya'])) return Icons.place_outlined;
  if (hasKw(header, ['produit', 'article', 'product'])) return Icons.sell_outlined;
  if (hasKw(header, ['vendeur', 'client', 'employe', 'agent', 'nom'])) return Icons.people_outline;
  if (hasKw(header, ['canal', 'channel', 'magasin'])) return Icons.storefront_outlined;
  if (hasKw(header, ['categorie', 'famille', 'type'])) return Icons.category_outlined;
  return Icons.label_outline;
}

String _initials(String s) {
  final t = s.trim();
  if (t.isEmpty) return '?';
  var r = t[0].toUpperCase();
  final i = t.indexOf(' ');
  if (i > 0 && i + 1 < t.length) r += t[i + 1].toUpperCase();
  return r;
}

String _mShort(String ym) {
  final p = ym.split('-');
  final m = int.tryParse(p.length > 1 ? p[1] : '') ?? 0;
  if (m < 1 || m > 12) return ym;
  return kMoisCourts[m - 1].replaceAll('.', '');
}

String _fmtHeat(double v) {
  if (v >= 1e6) return '${fmtNum(v / 1e6, maxDec: 1)}M';
  if (v >= 1e3) return '${fmtNum(v / 1e3, maxDec: 0)}K';
  return fmtNum(v, maxDec: 0);
}

class _D {
  final BuildContext context;
  final Workbook wb;
  final DashConfig cfg;
  final TableData t;
  final DashResult res;
  final DashTheme th;
  _D(this.context, this.wb, this.cfg, this.t, this.res, this.th);

  String h(int? c) => (c == null || c >= t.headers.length) ? '' : t.headers[c];

  // ------------------------------------------------------------------ page

  Widget page() {
    return LayoutBuilder(builder: (context, bc) {
      final wide = bc.maxWidth >= 1100;
      final main = _main(wide);
      if (!wide) return main;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 239,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 0, 10),
              child: _sidebar(),
            ),
          ),
          Expanded(child: main),
        ],
      );
    });
  }

  Widget _main(bool wide) {
    return LayoutBuilder(builder: (context, bc) {
      final w = bc.maxWidth - 24;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        child: Stack(
          children: [
            ..._glows(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 12),
                if (!wide) ...[_filtersCard(), const SizedBox(height: 12)],
                _row(wide, 276, [_S(720, _story()), _S(471, _cardA())]),
                const SizedBox(height: 12),
                _kpiRow(wide, w),
                const SizedBox(height: 12),
                _row(wide, 300, [_S(790, _cardTrend()), _S(401, _cardDonut())]),
                const SizedBox(height: 12),
                _row(wide, 290, [_S(600, _cardHeat()), _S(591, _cardC())]),
                const SizedBox(height: 12),
                _row(wide, 262, [_S(600, _cardAlerts()), _S(591, _cardLeader())]),
                const SizedBox(height: 14),
                Text(
                  'Prototype Tableur Pro · données fictives · les graphiques suivent les filtres de la barre latérale.',
                  style: TextStyle(fontSize: 10.5, color: th.ink2),
                ),
                if (wb.isAdmin) ...[const SizedBox(height: 14), _adminPanel()],
              ],
            ),
          ],
        ),
      );
    });
  }

  /// Lueurs de couleur derriere les cartes (aurore).
  List<Widget> _glows() {
    Widget glow(double x, double y, double w, double hh, Color c, int alpha) {
      return Positioned(
        left: x,
        top: y,
        width: w,
        height: hh,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(colors: [c.withAlpha(alpha), c.withAlpha(0)]),
            ),
          ),
        ),
      );
    }

    final a1 = th.night ? 120 : 55;
    return [
      glow(-40, -60, 700, 340, th.g1, a1),
      glow(640, -40, 560, 300, th.g2, a1),
      glow(380, 330, 620, 340, th.accent, th.night ? 60 : 30),
      glow(60, 640, 480, 260, th.g2, th.night ? 55 : 28),
    ];
  }

  Widget _row(bool wide, double height, List<_S> slots) {
    if (wide) {
      return SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(flex: slots[i].flex, child: slots[i].child),
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < slots.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          SizedBox(height: height, width: double.infinity, child: slots[i].child),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------- en-tête

  Widget _pill({IconData? icon, required String text, VoidCallback? onTap, bool signature = false}) {
    final fg = signature ? Colors.white : th.ink;
    final child = Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        gradient: signature ? LinearGradient(colors: [th.g1, th.g2]) : null,
        color: signature ? null : th.glass,
        borderRadius: BorderRadius.circular(18),
        border: signature ? null : Border.all(color: th.line, width: .75),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 17, color: signature ? Colors.white : th.primary),
          if (icon != null) const SizedBox(width: 7),
          Text(text, style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
    if (onTap == null) return child;
    return InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: child);
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 10,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(res.title,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: th.ink)),
                const SizedBox(height: 2),
                Text('${res.subtitle}   ·   ${wb.sheets[wb.dataSheet].name}',
                    style: TextStyle(fontSize: 11, color: th.ink2)),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _pill(icon: Icons.calendar_month_outlined, text: 'Affichage : ${res.periodTag}'),
                _pill(
                  icon: Icons.play_arrow_rounded,
                  text: 'Animer',
                  onTap: () {
                    cfg.anim++;
                    wb.refresh();
                  },
                ),
                _pill(
                  icon: Icons.palette_outlined,
                  text: 'Design',
                  signature: true,
                  onTap: _openDesign,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: th.line),
      ],
    );
  }

  void _openDesign() {
    showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: wb,
        builder: (ctx2, _) {
          return AlertDialog(
            title: const Text('Design du tableau de bord'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Fond'),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, children: [
                    ChoiceChip(
                      label: const Text('Nuit'),
                      avatar: const Icon(Icons.dark_mode_outlined, size: 16),
                      selected: cfg.night,
                      onSelected: (_) {
                        cfg.night = true;
                        wb.refresh();
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Jour'),
                      avatar: const Icon(Icons.light_mode_outlined, size: 16),
                      selected: !cfg.night,
                      onSelected: (_) {
                        cfg.night = false;
                        wb.refresh();
                      },
                    ),
                  ]),
                  const SizedBox(height: 16),
                  const Text('Jeu de couleurs'),
                  const SizedBox(height: 8),
                  Wrap(spacing: 12, runSpacing: 10, children: [
                    for (final a in kAccents)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          cfg.accent = a;
                          wb.refresh();
                        },
                        child: Container(
                          width: 62,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: cfg.accent == a ? DashTheme.of(false, a).primary : Colors.black26,
                              width: cfg.accent == a ? 2 : 1,
                            ),
                          ),
                          child: Column(children: [
                            Container(
                              height: 26,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  DashTheme.of(false, a).g1,
                                  DashTheme.of(false, a).g2,
                                ]),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(accentLabel(a), style: const TextStyle(fontSize: 10.5)),
                          ]),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: const Text('Fermer')),
            ],
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------------- cartes

  Widget _card(
      {required Widget child,
      EdgeInsets padding = const EdgeInsets.all(16),
      Gradient? gradient,
      double radius = 18}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? th.glass : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: gradient == null ? Border.all(color: th.line, width: .75) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(th.night ? 80 : 20),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _head(IconData icon, String title, String sub, {Widget? trailing}) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: th.primary.withAlpha(36),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: th.primary.withAlpha(60), width: .75),
          ),
          child: Icon(icon, size: 18, color: th.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: th.ink)),
              if (sub.isNotEmpty)
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: th.ink2)),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _cardWith(IconData icon, String title, String sub, Widget body, {Widget? trailing}) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _head(icon, title, sub, trailing: trailing),
          const SizedBox(height: 10),
          Expanded(child: body),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- à la une

  Widget _story() {
    final gauge = res.gaugeFrac;
    return LayoutBuilder(builder: (context, bc) {
      final showGauge = gauge != null && bc.maxWidth >= 560;
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [th.g1, th.mix(th.g1, th.g2, .55), th.g2],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: th.g1.withAlpha(th.night ? 90 : 60),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -80,
                width: 300,
                height: 300,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                        colors: [Colors.white.withAlpha(70), Colors.white.withAlpha(0)]),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 16, showGauge ? 232 : 24, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(res.eyebrow,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withAlpha(200))),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 72,
                      child: Text(res.headline,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 18,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                    SizedBox(
                      height: 32,
                      child: Text(res.subline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10, color: Colors.white.withAlpha(190), height: 1.3)),
                    ),
                    const Spacer(),
                    Text(res.bigLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5, color: Colors.white.withAlpha(190))),
                    SizedBox(
                      height: 54,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(res.bigValue,
                            style: const TextStyle(
                                fontSize: 44, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (res.pillText != null)
                      Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(240),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(res.pillText!,
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: (res.pillGood ?? true)
                                    ? const Color(0xFF047857)
                                    : const Color(0xFFC42646))),
                      )
                    else
                      Text(res.note,
                          style: TextStyle(fontSize: 10.5, color: Colors.white.withAlpha(200))),
                  ],
                ),
              ),
              if (showGauge)
                Positioned(
                  right: 26,
                  top: 70,
                  width: 184,
                  height: 140,
                  child: Grow(
                    replay: cfg.anim,
                    builder: (context, tt) => Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: GaugePainter(gauge, tt)),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 52,
                          child: Text(res.gaugePct,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 86,
                          child: Text(res.gaugeCap,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 10, color: Colors.white.withAlpha(200))),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _cardA() {
    return _cardWith(
      _dimIcon(h(cfg.dimA)),
      '${h(cfg.m1)} par ${h(cfg.dimA).toLowerCase()}',
      'Top 10  ·  ${h(cfg.m1)}',
      SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: BarList(items: res.byA.take(10).toList(), th: th, replay: cfg.anim, rowHeight: 18),
      ),
    );
  }

  // ------------------------------------------------------------------- KPI

  Widget _kpiRow(bool wide, double w) {
    final k = res.kpis;
    if (wide) {
      return SizedBox(
        height: 134,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < k.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: _kpiTile(k[i], i)),
            ],
          ],
        ),
      );
    }
    final per = w > 640 ? 3 : 2;
    final tw = (w - 12 * (per - 1)) / per;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (var i = 0; i < k.length; i++) SizedBox(width: tw, height: 134, child: _kpiTile(k[i], i)),
      ],
    );
  }

  Widget _kpiTile(KpiData k, int i) {
    final color = th.seriesAt(i);
    Color chipColor = th.ink2;
    if (k.good != null) chipColor = k.good! ? th.pos : th.bad;
    final hasChip = k.change != null;
    final note = (!k.comparable && k.pol != 0) ? 'Choisissez une année pour comparer' : '';
    return _card(
      padding: EdgeInsets.zero,
      radius: 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned(
              left: 14,
              right: 14,
              top: 0,
              height: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [color.withAlpha(0), color, color.withAlpha(0)]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color.withAlpha(40),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_icon(k.icon), size: 18, color: color),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(k.title.toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 9,
                                letterSpacing: .8,
                                fontWeight: FontWeight.w600,
                                color: th.ink2)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(k.valueText,
                                    style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w800,
                                        color: th.ink)),
                              ),
                              const SizedBox(height: 3),
                              if (hasChip)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: th.surf2,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(k.change!,
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: chipColor)),
                                )
                              else if (note.isNotEmpty)
                                Text(note, style: TextStyle(fontSize: 8.5, color: th.ink2)),
                            ],
                          ),
                        ),
                        if (k.pct)
                          SizedBox(
                            width: 62,
                            height: 62,
                            child: Grow(
                              replay: cfg.anim,
                              builder: (context, tt) => CustomPaint(
                                painter: RingPainter(
                                    k.ring, color, th.surf2, 7, tt, th.night),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!k.pct && k.spark.length > 1)
                    SizedBox(
                      height: 26,
                      width: double.infinity,
                      child: Grow(
                        replay: cfg.anim,
                        builder: (context, tt) => CustomPaint(
                          painter: SparkPainter(k.spark, color, tt),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------- tendance, anneau

  Widget _legendDot(Color c, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(fontSize: 11, color: th.ink2)),
    ]);
  }

  Widget _cardTrend() {
    final two = cfg.m2 != null;
    final labels = [for (final m in res.months) monthLabel(m)];
    return _cardWith(
      Icons.calendar_month_outlined,
      '${h(cfg.m1)}${two ? ' et ${h(cfg.m2)}' : ''} au fil du temps',
      'Moyenne, pic et dernière valeur repérés',
      res.months.isEmpty
          ? Center(child: Text('Pas de dates dans les données', style: TextStyle(color: th.ink2)))
          : Column(
              children: [
                Expanded(
                  child: Grow(
                    replay: cfg.anim,
                    builder: (context, tt) => SizedBox.expand(
                      child: CustomPaint(
                        painter: TrendPainter(
                            labels, res.series1, two ? res.series2 : const <double>[], th, tt),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  _legendDot(th.primary, h(cfg.m1)),
                  if (two) ...[const SizedBox(width: 14), _legendDot(th.accent, h(cfg.m2))],
                ]),
              ],
            ),
    );
  }

  Widget _cardDonut() {
    final items = res.byB.take(7).toList();
    var total = 0.0;
    for (final e in res.byB) {
      if (e.value > 0) total += e.value;
    }
    return _cardWith(
      Icons.pie_chart_outline,
      'Part de ${h(cfg.m1)} par ${h(cfg.dimB).toLowerCase()}',
      'Part du total  ·  ${h(cfg.m1)}',
      items.isEmpty
          ? Center(child: Text('Aucune donnée', style: TextStyle(color: th.ink2)))
          : Row(
              children: [
                SizedBox(
                  width: 168,
                  height: 168,
                  child: Grow(
                    replay: cfg.anim,
                    builder: (context, tt) => Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: DonutPainter(
                              [for (final e in items) e.value < 0 ? 0.0 : e.value],
                              th.series,
                              th.surf2,
                              tt,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(fmtCompact(total),
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w800, color: th.ink)),
                            SizedBox(
                              width: 90,
                              child: Text(h(cfg.m1),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 9.5, color: th.ink2)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration:
                                  BoxDecoration(color: th.seriesAt(i), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              flex: 5,
                              child: Text(items[i].key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: th.ink)),
                            ),
                            Expanded(
                              flex: 4,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: LinearProgressIndicator(
                                    value: total <= 0
                                        ? 0.0
                                        : (items[i].value / total).clamp(0.0, 1.0).toDouble(),
                                    minHeight: 5,
                                    backgroundColor: th.surf2,
                                    valueColor: AlwaysStoppedAnimation<Color>(th.seriesAt(i)),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                  total <= 0
                                      ? ''
                                      : '${fmtNum(items[i].value / total * 100, maxDec: 1)} %',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontSize: 11, color: th.ink2)),
                            ),
                          ]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ------------------------------------------------- carte thermique, carte C

  Color _scale(double v, double mn, double med, double mx) {
    final low = th.mix(th.card, th.primary, .12);
    final mid = th.mix(th.card, th.primary, .5);
    if (v <= med) {
      final d = med - mn;
      final k = d <= 0 ? 0.0 : (v - mn) / d;
      return Color.lerp(low, mid, k.clamp(0.0, 1.0).toDouble()) ?? low;
    }
    final d = mx - med;
    final k = d <= 0 ? 1.0 : (v - med) / d;
    return Color.lerp(mid, th.primary, k.clamp(0.0, 1.0).toDouble()) ?? mid;
  }

  Widget _cardHeat() {
    final cols = res.heatCols;
    final rows = res.heatRows;
    final legend = Row(mainAxisSize: MainAxisSize.min, children: [
      Text('Bas', style: TextStyle(fontSize: 10, color: th.ink2)),
      const SizedBox(width: 6),
      Container(
        width: 70,
        height: 7,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [th.mix(th.card, th.primary, .12), th.primary]),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 6),
      Text('Haut', style: TextStyle(fontSize: 10, color: th.ink2)),
    ]);

    Widget body;
    if (rows.isEmpty || cols.isEmpty) {
      body = Center(child: Text('Pas de dates dans les données', style: TextStyle(color: th.ink2)));
    } else {
      final vals = <double>[
        for (final r in rows)
          for (final c in cols) res.heat[r]?[c] ?? 0.0
      ]..sort();
      final mn = vals.first;
      final mx = vals.last;
      final med = vals[vals.length ~/ 2];
      body = Column(
        children: [
          SizedBox(
            height: 18,
            child: Row(children: [
              const SizedBox(width: 84),
              for (final c in cols)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_mShort(c), style: TextStyle(fontSize: 9, color: th.ink2)),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Column(
              children: [
                for (final r in rows)
                  Expanded(
                    child: Row(children: [
                      SizedBox(
                        width: 84,
                        child: Text(r,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: th.ink)),
                      ),
                      for (final c in cols)
                        Expanded(
                          child: Builder(builder: (context) {
                            final v = res.heat[r]?[c] ?? 0.0;
                            final bg = _scale(v, mn, med, mx);
                            return Container(
                              margin: const EdgeInsets.all(1.5),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(_fmtHeat(v),
                                    style: TextStyle(
                                        fontSize: 8.5,
                                        color: v >= med ? th.onColor(bg) : th.ink)),
                              ),
                            );
                          }),
                        ),
                    ]),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return _cardWith(
      Icons.grid_view_rounded,
      '${h(cfg.dimA)} par mois',
      'Plus foncé = plus élevé',
      body,
      trailing: legend,
    );
  }

  Widget _cardC() {
    return _cardWith(
      Icons.warning_amber_rounded,
      '${res.dField} par ${h(cfg.dimD).toLowerCase()}',
      'Ligne pointillée : la moyenne',
      SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: BarList(
          items: res.byD.take(8).toList(),
          th: th,
          replay: cfg.anim,
          showAvg: true,
          rowHeight: 24,
        ),
      ),
    );
  }

  // ------------------------------------------------------- alertes, classement

  Widget _cardAlerts() {
    Widget tile(AlertData a) {
      final c = th.levelColor(a.level);
      final word = a.level >= 2 ? 'Critique' : (a.level == 1 ? 'Attention' : 'OK');
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
        decoration: BoxDecoration(
          color: th.surf2,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.circle, size: 11, color: c),
              const Spacer(),
              Text(word, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: c)),
            ]),
            const SizedBox(height: 4),
            Expanded(
              child: Text(a.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: th.ink)),
            ),
          ],
        ),
      );
    }

    final al = res.alerts;
    return _cardWith(
      Icons.notifications_none_rounded,
      'Alertes',
      'Contrôles automatiques',
      Column(
        children: [
          Expanded(
            child: Row(children: [
              Expanded(child: tile(al[0])),
              const SizedBox(width: 10),
              Expanded(child: tile(al[1])),
            ]),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Row(children: [
              Expanded(child: tile(al[2])),
              const SizedBox(width: 10),
              Expanded(child: tile(al[3])),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _cardLeader() {
    final items = res.byC.take(5).toList();
    final total = res.cur.t1;
    var mx = 0.0;
    for (final e in items) {
      if (e.value > mx) mx = e.value;
    }
    return _cardWith(
      Icons.emoji_events_outlined,
      'Classement ${h(cfg.dimC)} (${h(cfg.m1)})',
      'Leaders et leur part',
      items.isEmpty
          ? Center(child: Text('Aucune donnée', style: TextStyle(color: th.ink2)))
          : Grow(
              replay: cfg.anim,
              builder: (context, tt) => Column(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          border: i < items.length - 1
                              ? Border(bottom: BorderSide(color: th.line, width: .75))
                              : null,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? th.primary
                                    : th.mix(th.card, th.seriesAt(i), .2),
                                shape: BoxShape.circle,
                              ),
                              child: Text(_initials(items[i].key),
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: i == 0 ? th.onColor(th.primary) : th.seriesAt(i))),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(items[i].key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: th.ink)),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: mx <= 0
                                          ? 0.0
                                          : ((items[i].value / mx) * tt).clamp(0.0, 1.0).toDouble(),
                                      minHeight: 5,
                                      backgroundColor: th.surf2,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(th.seriesAt(i)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 78,
                              child: Text(fmtNum(items[i].value, maxDec: 0),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: th.ink)),
                            ),
                            SizedBox(
                              width: 52,
                              child: Text(
                                  total <= 0
                                      ? ''
                                      : '${fmtNum(items[i].value / total * 100, maxDec: 1)} %',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontSize: 10.5, color: th.ink2)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  // ----------------------------------------------------------- barre latérale

  List<int> _filterCols() {
    final cols = <int>[];
    for (var c = 0; c < t.headers.length; c++) {
      if (t.kinds[c] != ColKind.text) continue;
      if (t.virtual[c] && t.headers[c] != 'Année') continue;
      final d = t.distinct(c).length;
      if (d >= 2 && d <= 30) cols.add(c);
    }
    cols.sort((a, b) {
      final va = t.virtual[a] ? 0 : 1;
      final vb = t.virtual[b] ? 0 : 1;
      return va != vb ? va.compareTo(vb) : a.compareTo(b);
    });
    return cols;
  }

  void _toggle(int c, String v) {
    final s = cfg.filters.putIfAbsent(c, () => <String>{});
    if (!s.add(v)) s.remove(v);
    if (s.isEmpty) cfg.filters.remove(c);
    wb.refresh();
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? th.mix(th.card, th.primary, .22) : th.surf2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? th.primary : Colors.transparent, width: 1),
        ),
        child: Text(label.isEmpty ? '(vide)' : label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? th.ink : th.ink2)),
      ),
    );
  }

  List<Widget> _filterGroups() {
    final out = <Widget>[];
    for (final c in _filterCols()) {
      final sel = cfg.filters[c] ?? <String>{};
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(t.headers[c],
                    style: TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w700, color: th.ink)),
              ),
              if (sel.isNotEmpty)
                InkWell(
                  onTap: () {
                    cfg.filters.remove(c);
                    wb.refresh();
                  },
                  child: Icon(Icons.close, size: 15, color: th.ink2),
                ),
            ]),
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final v in t.distinct(c)) _chip(v, sel.contains(v), () => _toggle(c, v)),
              ],
            ),
          ],
        ),
      ));
    }
    return out;
  }

  Widget _sideButton(String text, IconData icon, VoidCallback onTap, {bool signature = false}) {
    final fg = signature ? Colors.white : th.ink;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: signature ? LinearGradient(colors: [th.g1, th.g2]) : null,
          color: signature ? null : th.surf2,
          borderRadius: BorderRadius.circular(10),
          border: signature ? null : Border.all(color: th.line, width: .75),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 7),
            Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String text, {bool active = false, VoidCallback? onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 32,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? th.mix(th.card, th.primary, .18) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: active ? th.primary.withAlpha(110) : Colors.transparent, width: 1),
        ),
        child: Row(children: [
          Icon(icon, size: 17, color: active ? th.primary : th.ink2),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? th.ink : th.ink2)),
          ),
        ]),
      ),
    );
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what : prévu dans une prochaine étape.')));
  }

  Widget _sidebar() {
    return Container(
      decoration: BoxDecoration(
        color: th.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: th.line, width: .75),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(th.night ? 80 : 20),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [th.g1, th.g2]),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                    res.isSales ? Icons.shopping_bag_outlined : Icons.insights_outlined,
                    color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Universel',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800, color: th.ink)),
                    Text('Tableau de bord', style: TextStyle(fontSize: 10, color: th.ink2)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _navItem(Icons.grid_view_rounded, 'Tableau de bord', active: true),
            _navItem(Icons.description_outlined, 'Synthèse', onTap: () => _soon('Synthèse')),
            _navItem(Icons.verified_user_outlined, 'Qualité des données',
                onTap: () => _soon('Qualité des données')),
            _navItem(Icons.table_chart_outlined, 'Données', onTap: () {
              wb.selectSheet(wb.dataSheet);
            }),
            const SizedBox(height: 8),
            Container(height: 1, color: th.line),
            const SizedBox(height: 12),
            Text('FILTRES',
                style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: th.ink2)),
            const SizedBox(height: 10),
            ..._filterGroups(),
            _sideButton('Réinitialiser', Icons.filter_alt_off_outlined, () {
              cfg.filters.clear();
              wb.refresh();
            }),
            const SizedBox(height: 8),
            _sideButton('Actualiser', Icons.refresh_rounded, () {
              cfg.anim++;
              wb.refresh();
            }, signature: true),
            const SizedBox(height: 14),
            Text('À propos des données',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: th.ink)),
            const SizedBox(height: 3),
            Text(
                '${fmtNum(t.rows.length.toDouble(), maxDec: 0)} lignes · « ${wb.sheets[wb.dataSheet].name} »',
                style: TextStyle(fontSize: 10.5, color: th.ink2)),
          ],
        ),
      ),
    );
  }

  /// Version étroite (téléphone) : les filtres sont dans une carte repliable.
  Widget _filtersCard() {
    return _card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          leading: Icon(Icons.filter_alt_outlined, color: th.primary),
          title: Text('Filtres', style: TextStyle(fontWeight: FontWeight.w700, color: th.ink)),
          childrenPadding: const EdgeInsets.only(bottom: 12),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _filterGroups(),
              ),
            ),
            _sideButton('Réinitialiser', Icons.filter_alt_off_outlined, () {
              cfg.filters.clear();
              wb.refresh();
            }),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------- réglages admin

  Widget _adminPanel() {
    final nums = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.number) MapEntry(c, t.headers[c])
    ];
    final cats = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.text && t.distinct(c).length >= 2 && t.distinct(c).length <= 60)
          MapEntry(c, t.headers[c])
    ];
    return _card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          leading: Icon(Icons.settings_outlined, color: th.primary),
          title: Text('Paramètres de la macro (admin uniquement)',
              style: TextStyle(fontWeight: FontWeight.w700, color: th.ink)),
          childrenPadding: const EdgeInsets.only(bottom: 14),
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
                  _drop('Axe 1 (barres, carte thermique)', cfg.dimA, cats, false,
                      (v) => cfg.dimA = v),
                  _drop('Axe 2 (anneau)', cfg.dimB, cats, true, (v) => cfg.dimB = v),
                  _drop('Axe 3 (classement)', cfg.dimC, cats, true, (v) => cfg.dimC = v),
                  _drop('Axe 4 (mesure négative)', cfg.dimD, cats, true, (v) => cfg.dimD = v),
                  OutlinedButton.icon(
                    onPressed: () {
                      cfg.copyDetected(autoDetect(t));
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
      ),
    );
  }

  Widget _drop(String label, int? value, List<MapEntry<int, String>> items, bool allowNone,
      void Function(int?) set) {
    final valid = items.any((e) => e.key == value);
    return SizedBox(
      width: 220,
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
