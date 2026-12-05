// Tableau de bord « Flagship » : carte à la une, 6 indicateurs, courbes, anneau,
// carte thermique, classement et alertes. Les chiffres viennent de dash_donnees.dart.

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../state/app_state.dart';
import '../dashboard/dash_charts.dart';
import '../dashboard/dash_donnees.dart';
import '../dashboard/dash_theme.dart';
import '../widgets/composants.dart';

class PageTableauBord extends StatefulWidget {
  final AppState app;
  const PageTableauBord({super.key, required this.app});

  @override
  State<PageTableauBord> createState() => _PageTableauBordState();
}

class _PageTableauBordState extends State<PageTableauBord> {
  String _structure = '';
  String _budget = ''; // '' = toutes les dépenses ; sinon code d'un budget

  AppState get app => widget.app;
  DashTheme get th => app.th;

  @override
  Widget build(BuildContext context) {
    final d = calculerTableauDeBord(
      depot: app.depot,
      droits: app.droits,
      idExercice: app.idExercice,
      structure: _structure,
      budget: _budget,
    );
    return LayoutBuilder(builder: (context, bc) {
      final large = bc.maxWidth >= 980;
      final w = bc.maxWidth - 28;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        child: Stack(
          children: [
            ..._lueurs(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _entete(d),
                const SizedBox(height: 12),
                _ligne(large, 270, [_Part(720, _histoire(d)), _Part(471, _carteBarres(d))]),
                const SizedBox(height: 12),
                _ligneKpi(large, w, d),
                const SizedBox(height: 12),
                _ligne(large, 300, [_Part(790, _carteTendance(d)), _Part(401, _carteAnneau(d))]),
                const SizedBox(height: 12),
                _ligne(large, 300, [_Part(600, _carteChaleur(d)), _Part(591, _carteReste(d))]),
                const SizedBox(height: 12),
                _ligne(large, 262, [_Part(600, _carteAlertes(d)), _Part(591, _carteClassement(d))]),
                const SizedBox(height: 12),
                Text(
                  d.recette
                      ? 'Recettes : l\'objectif est suivi séparément des dépenses ; recouvré = opérations comptabilisées.'
                      : 'Chiffres calculés en direct : budget actuel = notifié + mouvements validés ; '
                          'engagé = fiches visées ; consommé = opérations comptabilisées. Les recettes sont à part.',
                  style: TextStyle(fontSize: 10.5, color: th.ink2),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  // ------------------------------------------------------------ décor

  List<Widget> _lueurs() {
    Widget lueur(double x, double y, double l, double h, Color c, int alpha) => Positioned(
          left: x,
          top: y,
          width: l,
          height: h,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(colors: [c.withAlpha(alpha), c.withAlpha(0)]),
              ),
            ),
          ),
        );
    final a = th.night ? 110 : 50;
    return [
      lueur(-40, -60, 700, 340, th.g1, a),
      lueur(640, -40, 560, 300, th.g2, a),
      lueur(380, 330, 620, 340, th.accent, th.night ? 55 : 28),
    ];
  }

  Widget _ligne(bool large, double hauteur, List<_Part> parts) {
    if (large) {
      return SizedBox(
        height: hauteur,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(flex: parts[i].flex, child: parts[i].enfant),
          ],
        ]),
      );
    }
    return Column(children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        SizedBox(height: hauteur, width: double.infinity, child: parts[i].enfant),
      ],
    ]);
  }

  Widget _carte({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) =>
      Carte(th: th, padding: padding, child: child);

  Widget _titreCarte(IconData icone, String titre, String sous, {Widget? droite}) {
    return Row(children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: th.primary.withAlpha(36),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: th.primary.withAlpha(60), width: .75),
        ),
        child: Icon(icone, size: 18, color: th.primary),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: th.ink)),
          if (sous.isNotEmpty)
            Text(sous, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: th.ink2)),
        ]),
      ),
      if (droite != null) droite,
    ]);
  }

  Widget _carteAvec(IconData icone, String titre, String sous, Widget corps, {Widget? droite}) {
    return _carte(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _titreCarte(icone, titre, sous, droite: droite),
        const SizedBox(height: 10),
        Expanded(child: corps),
      ]),
    );
  }

  // ----------------------------------------------------------- en-tête

  Widget _entete(DonneesTableauDeBord d) {
    final structures = app.droits.structuresVisibles();
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      spacing: 12,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(d.recette ? 'Tableau de bord — recettes' : 'Tableau de bord budgétaire',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: th.ink)),
          const SizedBox(height: 2),
          Text(
              '${d.nomVue}  ·  Exercice ${d.exercice.annee}  ·  ${d.exercice.statutCycle}  ·  '
              '${d.plusieursStructures ? '${d.codesStructures.length} structures' : app.depot.nomStructure(d.codesStructures.first)}',
              style: TextStyle(fontSize: 11, color: th.ink2)),
        ]),
        Wrap(spacing: 10, runSpacing: 8, children: [
          _choixBudget(),
          if (structures.length > 1)
            SizedBox(
              width: 250,
              child: FiltreChoix(
                th: th,
                label: 'Structure',
                valeur: _structure,
                options: [for (final s in structures) MapEntry(s.code, '${s.code} — ${s.nom}')],
                onChanged: (v) => setState(() => _structure = v),
                largeur: 250,
              ),
            ),
          BoutonAction(th: th, texte: 'Animer', icone: Icons.play_arrow_rounded, onTap: app.rejouerAnimations),
          BoutonAction(th: th, principal: true, texte: 'Design', icone: Icons.palette_outlined, onTap: _ouvrirDesign),
        ]),
      ],
    );
  }

  /// Choix de la vue : toutes les dépenses (sans recettes) ou un budget précis.
  /// Les recettes (ex : recouvrement) ne sont jamais additionnées aux dépenses.
  Widget _choixBudget() {
    final budgets = app.budgets();
    final valide = _budget.isEmpty || budgets.any((b) => b.codeBudget == _budget);
    return SizedBox(
      width: 290,
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Budget affiché'),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: valide ? _budget : '',
            isDense: true,
            isExpanded: true,
            items: [
              const DropdownMenuItem(value: '', child: Text('Dépenses — tous les budgets')),
              for (final b in budgets)
                DropdownMenuItem(
                  value: b.codeBudget,
                  child: Text('${b.intitule}${b.estRecette ? '  (recettes)' : ''}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _budget = v ?? ''),
          ),
        ),
      ),
    );
  }

  void _ouvrirDesign() {
    showDialog<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: app,
        builder: (ctx2, _) => AlertDialog(
          title: const Text('Design de l\'application'),
          content: SizedBox(
            width: 360,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Fond'),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('Nuit'),
                  avatar: const Icon(Icons.dark_mode_outlined, size: 16),
                  selected: app.nuit,
                  onSelected: (_) {
                    if (!app.nuit) app.basculerNuit();
                  },
                ),
                ChoiceChip(
                  label: const Text('Jour'),
                  avatar: const Icon(Icons.light_mode_outlined, size: 16),
                  selected: !app.nuit,
                  onSelected: (_) {
                    if (app.nuit) app.basculerNuit();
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
                    onTap: () => app.changerAccent(a),
                    child: Container(
                      width: 62,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: app.accent == a ? DashTheme.of(false, a).primary : Colors.black26,
                          width: app.accent == a ? 2 : 1,
                        ),
                      ),
                      child: Column(children: [
                        Container(
                          height: 26,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [DashTheme.of(false, a).g1, DashTheme.of(false, a).g2]),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(accentLabel(a), style: const TextStyle(fontSize: 10.5)),
                      ]),
                    ),
                  ),
              ]),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: const Text('Fermer'))],
        ),
      ),
    );
  }

  // ----------------------------------------------------------- à la une

  Widget _histoire(DonneesTableauDeBord d) {
    final t = d.totaux;
    return LayoutBuilder(builder: (context, bc) {
      final jauge = bc.maxWidth >= 560;
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [th.g1, th.mix(th.g1, th.g2, .55), th.g2],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: th.g1.withAlpha(th.night ? 90 : 60), blurRadius: 26, offset: const Offset(0, 10)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(children: [
            Positioned(
              right: -50,
              top: -80,
              width: 300,
              height: 300,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(colors: [Colors.white.withAlpha(70), Colors.white.withAlpha(0)]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, jauge ? 232 : 24, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 9.5, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: Colors.white.withAlpha(200))),
                const SizedBox(height: 6),
                SizedBox(
                  height: 72,
                  child: Text(d.titreHistoire,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                SizedBox(
                  height: 32,
                  child: Text(d.detailHistoire,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: Colors.white.withAlpha(190), height: 1.3)),
                ),
                const Spacer(),
                Text(d.libReste, style: TextStyle(fontSize: 9.5, color: Colors.white.withAlpha(190))),
                SizedBox(
                  height: 54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('${fmtCompact(t.reste < 0 && d.recette ? 0 : t.reste)} ${d.devise}',
                        style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white.withAlpha(240), borderRadius: BorderRadius.circular(12)),
                  child: Text(d.recette ? 'Réalisé : ${fmtPct(t.tauxConso, dec: 0)} de l\'objectif' : 'Engagé : ${fmtPct(t.tauxEngage, dec: 0)} du budget',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF3730A3))),
                ),
              ]),
            ),
            if (jauge)
              Positioned(
                right: 26,
                top: 70,
                width: 184,
                height: 140,
                child: Grow(
                  replay: app.animation,
                  builder: (context, tt) => Stack(children: [
                    Positioned.fill(child: CustomPaint(painter: GaugePainter(t.tauxConso.clamp(0.0, 1.0).toDouble(), tt))),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 52,
                      child: Text(fmtPct(t.tauxConso, dec: 0),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 86,
                      child: Text(d.recette ? 'recouvré' : 'consommé',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: Colors.white.withAlpha(200))),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      );
    });
  }

  Widget _carteBarres(DonneesTableauDeBord d) {
    return _carteAvec(
      Icons.bar_chart_rounded,
      d.titreBarres,
      'Top 10  ·  montants ${d.recette ? 'recouvrés' : 'consommés'}',
      SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: BarList(
          items: d.barres.take(10).toList(),
          th: th,
          replay: app.animation,
          rowHeight: 18,
          labelWidth: d.plusieursStructures ? 70 : 150,
        ),
      ),
    );
  }

  // --------------------------------------------------------------- KPI

  Widget _ligneKpi(bool large, double w, DonneesTableauDeBord d) {
    final k = d.kpis;
    if (large) {
      return SizedBox(
        height: 134,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < k.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: _tuile(k[i], i)),
          ],
        ]),
      );
    }
    final par = w > 640 ? 3 : 2;
    final lt = (w - 12 * (par - 1)) / par;
    return Wrap(spacing: 12, runSpacing: 12, children: [
      for (var i = 0; i < k.length; i++) SizedBox(width: lt, height: 134, child: _tuile(k[i], i)),
    ]);
  }

  IconData _icone(String k) {
    switch (k) {
      case 'money':
        return Icons.payments_outlined;
      case 'chart':
        return Icons.account_balance_outlined;
      case 'records':
        return Icons.assignment_turned_in_outlined;
      case 'percent':
        return Icons.percent;
      case 'wallet':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.warning_amber_rounded;
    }
  }

  Widget _tuile(Kpi k, int i) {
    final c = th.seriesAt(i);
    final couleurPuce = k.bon == null ? th.ink2 : (k.bon! ? th.pos : th.bad);
    return Carte(
      th: th,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          Positioned(
            left: 14,
            right: 14,
            top: 0,
            height: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(colors: [c.withAlpha(0), c, c.withAlpha(0)])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: c.withAlpha(40), shape: BoxShape.circle),
                  child: Icon(_icone(k.icone), size: 18, color: c),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(k.titre.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, letterSpacing: .8, fontWeight: FontWeight.w600, color: th.ink2)),
                ),
              ]),
              const SizedBox(height: 6),
              Expanded(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(k.valeur, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: th.ink)),
                      ),
                      const SizedBox(height: 3),
                      if (k.puce != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: th.surf2, borderRadius: BorderRadius.circular(10)),
                          child: Text(k.puce!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: couleurPuce)),
                        ),
                    ]),
                  ),
                  if (k.anneau != null)
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: Grow(
                        replay: app.animation,
                        builder: (context, tt) => CustomPaint(painter: RingPainter(k.anneau!, c, th.surf2, 7, tt, th.night)),
                      ),
                    ),
                ]),
              ),
              if (k.anneau == null && k.courbe.length > 1)
                SizedBox(
                  height: 26,
                  width: double.infinity,
                  child: Grow(
                    replay: app.animation,
                    builder: (context, tt) => CustomPaint(painter: SparkPainter(k.courbe, c, tt)),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  // ------------------------------------------------------ tendance, anneau

  Widget _legende(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(t, style: TextStyle(fontSize: 11, color: th.ink2)),
      ]);

  Widget _carteTendance(DonneesTableauDeBord d) {
    final mois = d.exercice.enExecution ? DateTime.now().month : 12;
    final n = mois.clamp(1, 12).toInt();
    final labels = [for (var i = 0; i < n; i++) kMoisCourts[i]];
    return _carteAvec(
      Icons.show_chart_rounded,
      'Consommation et engagements par mois',
      'Moyenne, pic et dernière valeur repérés',
      Column(children: [
        Expanded(
          child: Grow(
            replay: app.animation,
            builder: (context, tt) => SizedBox.expand(
              child: CustomPaint(
                painter: TrendPainter(labels, d.moisConso.take(n).toList(), d.moisEngage.take(n).toList(), th, tt),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(children: [
          _legende(th.primary, d.libConso),
          const SizedBox(width: 14),
          _legende(th.accent, d.libSerie2),
        ]),
      ]),
    );
  }

  Widget _carteAnneau(DonneesTableauDeBord d) {
    final items = d.volets.take(6).toList();
    var total = 0.0;
    for (final e in items) {
      if (e.value > 0) total += e.value;
    }
    return _carteAvec(
      Icons.pie_chart_outline,
      d.titreVolets,
      'Part du ${d.recette ? 'objectif' : 'budget actuel'}',
      items.isEmpty
          ? Center(child: Text('Aucune donnée', style: TextStyle(color: th.ink2)))
          : Row(children: [
              SizedBox(
                width: 150,
                height: 150,
                child: Grow(
                  replay: app.animation,
                  builder: (context, tt) => Stack(alignment: Alignment.center, children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: DonutPainter([for (final e in items) e.value < 0 ? 0.0 : e.value], th.series, th.surf2, tt),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(fmtCompact(total), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: th.ink)),
                      Text('budget actuel', style: TextStyle(fontSize: 9.5, color: th.ink2)),
                    ]),
                  ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Container(width: 9, height: 9, decoration: BoxDecoration(color: th.seriesAt(i), shape: BoxShape.circle)),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(items[i].key,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: th.ink)),
                        ),
                        const SizedBox(width: 6),
                        Text(total <= 0 ? '' : fmtPct(items[i].value / total, dec: 0),
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: th.ink2)),
                      ]),
                    ),
                ]),
              ),
            ]),
    );
  }

  // ----------------------------------------------- carte thermique, reste

  Color _echelle(double v, double mn, double med, double mx) {
    final bas = th.mix(th.card, th.primary, .12);
    final milieu = th.mix(th.card, th.primary, .5);
    if (v <= med) {
      final dd = med - mn;
      final k = dd <= 0 ? 0.0 : (v - mn) / dd;
      return Color.lerp(bas, milieu, k.clamp(0.0, 1.0).toDouble()) ?? bas;
    }
    final dd = mx - med;
    final k = dd <= 0 ? 1.0 : (v - med) / dd;
    return Color.lerp(milieu, th.primary, k.clamp(0.0, 1.0).toDouble()) ?? milieu;
  }

  String _court(double v) {
    if (v <= 0) return '';
    if (v >= 1e6) return '${fmtNum(v / 1e6, maxDec: 1)}M';
    if (v >= 1e3) return '${fmtNum(v / 1e3, maxDec: 0)}K';
    return fmtNum(v, maxDec: 0);
  }

  Widget _carteChaleur(DonneesTableauDeBord d) {
    final lignes = d.chaleurLignes.take(8).toList();
    final valeurs = <double>[
      for (final l in lignes)
        for (final v in d.chaleur[l]!) v
    ]..sort();
    Widget corps;
    if (lignes.isEmpty || valeurs.isEmpty) {
      corps = Center(child: Text('Aucune consommation enregistrée', style: TextStyle(color: th.ink2)));
    } else {
      final mn = valeurs.first, mx = valeurs.last, med = valeurs[valeurs.length ~/ 2];
      corps = Column(children: [
        SizedBox(
          height: 18,
          child: Row(children: [
            SizedBox(width: d.plusieursStructures ? 52 : 120),
            for (final m in kMoisCourts)
              Expanded(
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(m.replaceAll('.', ''), style: TextStyle(fontSize: 9, color: th.ink2))),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Column(children: [
            for (final l in lignes)
              Expanded(
                child: Row(children: [
                  SizedBox(
                    width: d.plusieursStructures ? 52 : 120,
                    child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: th.ink)),
                  ),
                  for (var m = 0; m < 12; m++)
                    Expanded(
                      child: Builder(builder: (context) {
                        final v = d.chaleur[l]![m];
                        final bg = _echelle(v, mn, med, mx);
                        return Container(
                          margin: const EdgeInsets.all(1.5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(_court(v),
                                style: TextStyle(fontSize: 8.5, color: v >= med ? th.onColor(bg) : th.ink)),
                          ),
                        );
                      }),
                    ),
                ]),
              ),
          ]),
        ),
      ]);
    }
    return _carteAvec(
      Icons.grid_view_rounded,
      d.titreChaleur,
      'Plus foncé = plus élevé',
      corps,
    );
  }

  Widget _carteReste(DonneesTableauDeBord d) {
    return _carteAvec(
      Icons.savings_outlined,
      '${d.libReste} par chapitre',
      'Ligne pointillée : la moyenne',
      SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: BarList(
          items: d.resteParChapitre.take(8).toList(),
          th: th,
          replay: app.animation,
          showAvg: true,
          rowHeight: 26,
          labelWidth: 150,
        ),
      ),
    );
  }

  // ------------------------------------------------- alertes, classement

  Widget _carteAlertes(DonneesTableauDeBord d) {
    Widget tuile(AlerteTableau a) {
      final c = th.levelColor(a.niveau);
      final mot = a.niveau >= 2 ? 'Critique' : (a.niveau == 1 ? 'Attention' : 'OK');
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
        decoration: BoxDecoration(color: th.surf2, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.circle, size: 11, color: c),
            const Spacer(),
            Text(mot, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: c)),
          ]),
          const SizedBox(height: 4),
          Expanded(
            child: Text(a.texte,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: th.ink)),
          ),
        ]),
      );
    }

    final a = d.alertes;
    return _carteAvec(
      Icons.notifications_none_rounded,
      'Alertes',
      'Contrôles automatiques',
      Column(children: [
        Expanded(child: Row(children: [Expanded(child: tuile(a[0])), const SizedBox(width: 10), Expanded(child: tuile(a[1]))])),
        const SizedBox(height: 10),
        Expanded(child: Row(children: [Expanded(child: tuile(a[2])), const SizedBox(width: 10), Expanded(child: tuile(a[3]))])),
      ]),
    );
  }

  String _initiales(String s) {
    final t = s.trim();
    if (t.isEmpty) return '?';
    var r = t[0].toUpperCase();
    final i = t.indexOf(' ');
    if (i > 0 && i + 1 < t.length) r += t[i + 1].toUpperCase();
    return r;
  }

  Widget _carteClassement(DonneesTableauDeBord d) {
    final items = d.classement;
    var mx = 0.0;
    for (final e in items) {
      if (e.consomme > mx) mx = e.consomme;
    }
    return _carteAvec(
      Icons.emoji_events_outlined,
      d.titreClassement,
      'Leaders et taux de consommation',
      items.isEmpty
          ? Center(child: Text('Aucune donnée', style: TextStyle(color: th.ink2)))
          : Grow(
              replay: app.animation,
              builder: (context, tt) => Column(children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: i < items.length - 1 ? Border(bottom: BorderSide(color: th.line, width: .75)) : null,
                      ),
                      child: Row(children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == 0 ? th.primary : th.mix(th.card, th.seriesAt(i), .2),
                            shape: BoxShape.circle,
                          ),
                          child: Text(_initiales(items[i].nom),
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: i == 0 ? th.onColor(th.primary) : th.seriesAt(i))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(items[i].nom,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: th.ink)),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: mx <= 0 ? 0.0 : ((items[i].consomme / mx) * tt).clamp(0.0, 1.0).toDouble(),
                                minHeight: 5,
                                backgroundColor: th.surf2,
                                valueColor: AlwaysStoppedAnimation<Color>(th.seriesAt(i)),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 84,
                          child: Text(fmtMontant(items[i].consomme),
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: th.ink)),
                        ),
                        SizedBox(
                          width: 52,
                          child: Text(fmtPct(items[i].taux, dec: 0),
                              textAlign: TextAlign.right, style: TextStyle(fontSize: 10.5, color: th.ink2)),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
    );
  }
}

class _Part {
  final int flex;
  final Widget enfant;
  _Part(this.flex, this.enfant);
}
