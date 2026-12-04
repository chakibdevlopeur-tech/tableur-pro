// Structure générale : menu latéral, barre du haut (exercice, utilisateur de démo) et page courante.

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../state/app_state.dart';
import 'dashboard/dash_theme.dart';
import 'pages/page_budget.dart';
import 'pages/page_documents.dart';
import 'pages/page_engagements.dart';
import 'pages/page_execution.dart';
import 'pages/page_mouvements.dart';
import 'pages/page_parametrage.dart';
import 'pages/page_tableau_bord.dart';

class _Entree {
  final PageId page;
  final IconData icone;
  final String titre;
  const _Entree(this.page, this.icone, this.titre);
}

const List<_Entree> _menu = [
  _Entree(PageId.tableauDeBord, Icons.dashboard_outlined, 'Tableau de bord'),
  _Entree(PageId.budget, Icons.account_balance_outlined, 'Budget'),
  _Entree(PageId.mouvements, Icons.swap_horiz, 'Mouvements'),
  _Entree(PageId.engagements, Icons.assignment_turned_in_outlined, 'Engagements'),
  _Entree(PageId.execution, Icons.payments_outlined, 'Exécution'),
  _Entree(PageId.documents, Icons.print_outlined, 'Situations et documents'),
  _Entree(PageId.parametrage, Icons.settings_outlined, 'Paramétrage'),
];

class Coque extends StatelessWidget {
  final AppState app;
  const Coque({super.key, required this.app});

  Widget _page() {
    switch (app.page) {
      case PageId.tableauDeBord:
        return PageTableauBord(app: app);
      case PageId.budget:
        return PageBudget(app: app);
      case PageId.mouvements:
        return PageMouvements(app: app);
      case PageId.engagements:
        return PageEngagements(app: app);
      case PageId.execution:
        return PageExecution(app: app);
      case PageId.documents:
        return PageDocuments(app: app);
      case PageId.parametrage:
        return PageParametrage(app: app);
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return LayoutBuilder(builder: (context, bc) {
      final large = bc.maxWidth >= 1000;
      final corps = Column(children: [
        _barreHaut(context, large),
        Expanded(child: KeyedSubtree(key: ValueKey('${app.page}-${app.idExercice}-${app.utilisateur.id}'), child: _page())),
      ]);
      return Scaffold(
        backgroundColor: th.bg,
        drawer: large ? null : Drawer(backgroundColor: th.card, child: SafeArea(child: _menuLateral(context, fermer: true))),
        body: SafeArea(
          child: large
              ? Row(children: [
                  SizedBox(width: 232, child: Padding(padding: const EdgeInsets.fromLTRB(10, 10, 0, 10), child: _cadreMenu(context))),
                  Expanded(child: corps),
                ])
              : corps,
        ),
      );
    });
  }

  Widget _cadreMenu(BuildContext context) {
    final th = app.th;
    return Container(
      decoration: BoxDecoration(
        color: th.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: th.line, width: .75),
      ),
      child: _menuLateral(context),
    );
  }

  Widget _menuLateral(BuildContext context, {bool fermer = false}) {
    final th = app.th;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [th.g1, th.g2]), borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(AppConfig.nomAppli,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: th.ink)),
          ),
        ]),
        const SizedBox(height: 18),
        for (final e in _menu) _element(context, e, fermer),
        const SizedBox(height: 14),
        Container(height: 1, color: th.line),
        const SizedBox(height: 10),
        Text('Prototype · données fictives', style: TextStyle(fontSize: 10.5, color: th.ink2)),
      ],
    );
  }

  Widget _element(BuildContext context, _Entree e, bool fermer) {
    final th = app.th;
    final actif = app.page == e.page;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        if (fermer) Navigator.of(context).pop();
        app.allerA(e.page);
      },
      child: Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: actif ? th.mix(th.card, th.primary, .18) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: actif ? th.primary.withAlpha(110) : Colors.transparent),
        ),
        child: Row(children: [
          Icon(e.icone, size: 19, color: actif ? th.primary : th.ink2),
          const SizedBox(width: 10),
          Expanded(
            child: Text(e.titre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: actif ? FontWeight.w700 : FontWeight.w500, color: actif ? th.ink : th.ink2)),
          ),
        ]),
      ),
    );
  }

  Widget _barreHaut(BuildContext context, bool large) {
    final th = app.th;
    final exercices = [...app.depot.exercices]..sort((a, b) => b.annee.compareTo(a.annee));
    final utilisateurs = app.depot.utilisateurs.where((u) => u.actif && u.nom.isNotEmpty).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(children: [
        if (!large)
          Builder(
            builder: (ctx) => IconButton(
              icon: Icon(Icons.menu, color: th.ink),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
        const Spacer(),
        // Exercice
        _liste<String>(
          th: th,
          icone: Icons.event_note_outlined,
          valeur: app.idExercice,
          items: [for (final e in exercices) DropdownMenuItem(value: e.id, child: Text('Exercice ${e.annee}'))],
          onChanged: (v) {
            if (v != null) app.changerExercice(v);
          },
          largeur: 150,
        ),
        const SizedBox(width: 8),
        // Utilisateur (simulation de connexion pour la démo)
        _liste<String>(
          th: th,
          icone: Icons.person_outline,
          valeur: app.utilisateur.id,
          items: [
            for (final u in utilisateurs)
              DropdownMenuItem(value: u.id, child: Text('${u.nom} · ${u.role}', overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) {
            if (v != null) app.changerUtilisateur(v);
          },
          largeur: large ? 290 : 190,
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: app.nuit ? 'Passer en mode jour' : 'Passer en mode nuit',
          onPressed: app.basculerNuit,
          icon: Icon(app.nuit ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: th.ink2),
        ),
      ]),
    );
  }

  Widget _liste<T>({
    required DashTheme th,
    required IconData icone,
    required T valeur,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    required double largeur,
  }) {
    return Container(
      width: largeur,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: th.glass,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: th.line, width: .75),
      ),
      child: Row(children: [
        Icon(icone, size: 17, color: th.primary),
        const SizedBox(width: 6),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: valeur,
              isDense: true,
              isExpanded: true,
              style: TextStyle(fontSize: 12.5, color: th.ink),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ]),
    );
  }
}
