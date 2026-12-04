// Page « Paramétrage » (Département Budget) : exercices et cycle budgétaire, nomenclature
// à 5 niveaux, structures, utilisateurs, permissions et tables.
// Seuls Admin et Super admin peuvent modifier ; les autres consultent la nomenclature.

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../domain/entites.dart';
import '../../state/app_state.dart';
import '../widgets/composants.dart';
import '../widgets/formulaire.dart';
import '../widgets/grille_donnees.dart';

class PageParametrage extends StatelessWidget {
  final AppState app;
  const PageParametrage({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final admin = app.droits.peutAdministrer;
    return DefaultTabController(
      key: ValueKey(admin),
      length: admin ? 6 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EnteteDePage(
              th: th,
              titre: 'Paramétrage',
              sousTitre: admin
                  ? 'Cycle des exercices, nomenclature, structures, utilisateurs et droits'
                  : 'Nomenclature budgétaire (consultation)',
            ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: th.primary,
              unselectedLabelColor: th.ink2,
              indicatorColor: th.primary,
              tabs: [
                if (admin) const Tab(text: 'Exercices'),
                const Tab(text: 'Nomenclature'),
                if (admin) const Tab(text: 'Structures'),
                if (admin) const Tab(text: 'Utilisateurs'),
                if (admin) const Tab(text: 'Permissions'),
                if (admin) const Tab(text: 'Tables'),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: TabBarView(
                children: [
                  if (admin) _OngletExercices(app: app),
                  _OngletNomenclature(app: app),
                  if (admin) _OngletStructures(app: app),
                  if (admin) _OngletUtilisateurs(app: app),
                  if (admin) _OngletPermissions(app: app),
                  if (admin) _OngletTables(app: app),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ exercices

class _OngletExercices extends StatelessWidget {
  final AppState app;
  const _OngletExercices({required this.app});

  Future<void> _avancer(BuildContext context, Exercice ex) async {
    final i = Cycle.etapes.indexOf(ex.statutCycle);
    if (i < 0 || i >= Cycle.etapes.length - 1) return;
    final ok = await confirmer(
      context,
      'Passer l\'exercice ${ex.annee} à l\'étape suivante ?',
      '« ${ex.statutCycle} »  →  « ${Cycle.etapes[i + 1]} ». Cette opération ne peut pas être annulée.',
      boutonOk: 'Passer à l\'étape suivante',
    );
    if (!ok) return;
    final err = app.service.avancerCycle(ex, app.utilisateur);
    if (!context.mounted) return;
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Changement d\'étape impossible', err);
    } else {
      app.notifierChangement();
      afficherMessage(context, 'Exercice ${ex.annee} : ${ex.statutCycle}.');
    }
  }

  Future<void> _modifier(BuildContext context, Exercice ex) async {
    final ok = await afficherFormulaire(
      context,
      titre: 'Règles de l\'exercice ${ex.annee}',
      champs: [
        ChampNombre(
          cle: 'seuil',
          label: 'Seuil d\'alerte de consommation (%)',
          initial: numTexte(ex.seuilAlerte * 100),
          obligatoire: true,
        ),
        ChampChoix(
          cle: 'saisie',
          label: 'Autoriser la saisie par les agences',
          initial: ex.autoriserSaisieAgences ? 'Oui' : 'Non',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ChampTexte(cle: 'notes', label: 'Notes / règles de l\'exercice', initial: ex.notes, lignes: 3),
      ],
      enregistrer: (v) => app.service.modifierExercice(
        ex,
        seuil: (parseNumberText(v['seuil'] ?? '') ?? 0) / 100,
        autoriserSaisie: v['saisie'] == 'Oui',
        notes: v['notes'] ?? '',
        u: app.utilisateur,
      ),
    );
    if (ok) app.notifierChangement();
  }

  Future<void> _reprendre(BuildContext context, Exercice cible) async {
    final sources = [for (final e in app.depot.exercices) if (e.id != cible.id && app.depot.nomenclatureDe(e.id).isNotEmpty) e];
    if (sources.isEmpty) {
      afficherMessage(context, 'Aucun exercice avec une nomenclature à reprendre.', erreur: true);
      return;
    }
    final ok = await afficherFormulaire(
      context,
      titre: 'Reprendre la nomenclature vers ${cible.annee}',
      intro: 'Copie tous les chapitres, rubriques et articles, et crée les lignes de budget de chaque '
          'structure avec le « Réalisé N-1 » = consommé de l\'exercice choisi.',
      boutonOk: 'Reprendre',
      champs: [
        ChampChoix(
          cle: 'source',
          label: 'Exercice source',
          obligatoire: true,
          initial: sources.last.id,
          options: (_) => [for (final e in sources) Option(e.id, 'Exercice ${e.annee}')],
        ),
      ],
      enregistrer: (v) => app.service.reprendreNomenclature(
        app.depot.exercice(v['source']!)!,
        cible,
        app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (context.mounted) afficherMessage(context, 'Nomenclature reprise pour ${cible.annee}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final exercices = [...app.depot.exercices]..sort((a, b) => b.annee.compareTo(a.annee));
    return Carte(
      th: th,
      padding: const EdgeInsets.all(6),
      child: GrilleDonnees<Exercice>(
        th: th,
        lignes: exercices,
        colonnes: [
          Colonne('Exercice', 80, (e) => '${e.annee}', tri: (e) => e.annee),
          Colonne('Libellé', 170, (e) => e.libelle),
          Colonne('Étape du cycle', 150, (e) => e.statutCycle,
              cellule: (c, e) => Puce(e.statutCycle, e.cloture ? th.ink2 : (e.enExecution ? th.pos : th.warn))),
          Colonne('Ouverture prép.', 105, (e) => fmtDate(e.dateOuverturePrep)),
          Colonne('Validation DG', 100, (e) => fmtDate(e.dateValidationDG)),
          Colonne('Notification', 100, (e) => fmtDate(e.dateNotification)),
          Colonne('Saisie agences', 100, (e) => e.autoriserSaisieAgences ? 'Autorisée' : 'Fermée'),
          Colonne('Seuil', 70, (e) => fmtPct(e.seuilAlerte, dec: 0), droite: true),
          Colonne('Actions', 220, (e) => '', cellule: (c, e) {
            final i = Cycle.etapes.indexOf(e.statutCycle);
            return Row(mainAxisSize: MainAxisSize.min, children: [
              IconeAction(icone: Icons.tune, aide: 'Modifier les règles', couleur: th.primary, onTap: e.cloture ? null : () => _modifier(context, e)),
              if (i >= 0 && i < Cycle.etapes.length - 1)
                IconeAction(
                    icone: Icons.skip_next_rounded,
                    aide: 'Passer à l\'étape « ${Cycle.etapes[i + 1]} »',
                    couleur: th.pos,
                    onTap: () => _avancer(context, e)),
              if (e.statutCycle == Cycle.parametrage && app.depot.nomenclatureDe(e.id).isEmpty)
                IconeAction(
                    icone: Icons.content_copy_outlined,
                    aide: 'Reprendre la nomenclature d\'un exercice précédent',
                    couleur: th.warn,
                    onTap: () => _reprendre(context, e)),
            ]);
          }),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- nomenclature

class _OngletNomenclature extends StatefulWidget {
  final AppState app;
  const _OngletNomenclature({required this.app});

  @override
  State<_OngletNomenclature> createState() => _OngletNomenclatureState();
}

class _OngletNomenclatureState extends State<_OngletNomenclature> {
  AppState get app => widget.app;

  List<LigneParam> _lignes() {
    final l = app.depot.nomenclatureDe(app.idExercice);
    String cle(LigneParam p) => '${p.codeBudget}|${p.codeChapitre}|${p.codeRubrique}|${p.codeArticle}|${p.codeSousArticle}';
    l.sort((a, b) => cle(a).compareTo(cle(b)));
    return l;
  }

  Future<void> _nouvelle() async {
    final ex = app.exercice;
    final lignes = _lignes();
    final ok = await afficherFormulaire(
      context,
      titre: 'Nouvelle ligne de nomenclature — ${ex.annee}',
      intro: 'Budget > Chapitre > Rubrique > Article > Sous-Article. Seuls les Articles et Sous-Articles '
          'peuvent être imputables (recevoir un budget).',
      champs: [
        ChampChoix(
          cle: 'niveau',
          label: 'Niveau',
          obligatoire: true,
          options: (_) => [for (final n in Niveau.tous) Option(n, n)],
        ),
        ChampChoix(
          cle: 'parent',
          label: 'Ligne parente',
          visible: (v) => (v['niveau'] ?? '').isNotEmpty && v['niveau'] != Niveau.budget,
          options: (v) {
            final prof = Niveau.profondeur(v['niveau'] ?? Niveau.budget);
            if (prof == 0) return const [];
            return [
              for (final p in lignes)
                if (Niveau.profondeur(p.niveau) == prof - 1) Option(p.id, '${p.code} — ${p.intitule}'),
            ];
          },
        ),
        const ChampTexte(cle: 'code', label: 'Code (ex : ART-6112)', obligatoire: true),
        const ChampTexte(cle: 'intitule', label: 'Intitulé', obligatoire: true),
        ChampChoix(
          cle: 'perimetre',
          label: 'Périmètre',
          initial: Perimetre.dgEtAgences,
          obligatoire: true,
          options: (_) => [for (final p in Perimetre.tous) Option(p, p)],
        ),
        ChampChoix(
          cle: 'suivi',
          label: 'Mode de suivi',
          initial: ModeSuivi.mensuel,
          obligatoire: true,
          options: (_) => const [Option(ModeSuivi.mensuel, ModeSuivi.mensuel), Option(ModeSuivi.annuel, ModeSuivi.annuel)],
        ),
        ChampChoix(
          cle: 'imputable',
          label: 'Imputable (reçoit un budget)',
          initial: 'Non',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ChampChoix(
          cle: 'fiche',
          label: 'Fiche d\'engagement obligatoire',
          initial: 'Oui',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
      ],
      enregistrer: (v) => app.service.creerLigneParam(
        idExercice: ex.id,
        niveau: v['niveau']!,
        idParent: v['parent'] ?? '',
        code: v['code']!,
        intitule: v['intitule']!,
        perimetre: v['perimetre']!,
        modeSuivi: v['suivi']!,
        imputable: v['imputable'] == 'Oui',
        ficheEngagement: v['fiche'] == 'Oui',
        u: app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Ligne ajoutée à la nomenclature.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final lignes = _lignes();
    final peutAjouter = app.droits.peutAdministrer && !app.exercice.cloture;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(
              child: Text('Exercice ${app.exercice.annee} · ${lignes.length} ligne(s)',
                  style: TextStyle(color: th.ink2)),
            ),
            BoutonAction(th: th, principal: true, texte: 'Nouvelle ligne', icone: Icons.add, onTap: peutAjouter ? _nouvelle : null),
          ]),
        ),
        Expanded(
          child: Carte(
            th: th,
            padding: const EdgeInsets.all(6),
            child: GrilleDonnees<LigneParam>(
              th: th,
              lignes: lignes,
              messageVide: 'Aucune nomenclature pour cet exercice. Utilise « Reprendre la nomenclature » dans l\'onglet Exercices.',
              colonnes: [
                Colonne('Code', 110, (p) => p.code),
                Colonne('Niveau', 95, (p) => p.niveau),
                Colonne('Intitulé', 340, (p) => p.intitule, cellule: (c, p) {
                  return Padding(
                    padding: EdgeInsets.only(left: 14.0 * Niveau.profondeur(p.niveau)),
                    child: Text(p.intitule,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: p.estImputable ? FontWeight.w500 : FontWeight.w800,
                            color: th.ink)),
                  );
                }),
                Colonne('Périmètre', 130, (p) => p.perimetre),
                Colonne('Suivi', 80, (p) => p.modeSuivi),
                Colonne('Imputable', 80, (p) => p.estImputable ? 'Oui' : 'Non'),
                Colonne('Fiche eng.', 80, (p) => p.ficheEngagement ? 'Oui' : 'Non'),
                Colonne('N-1 → N', 90, (p) => p.statutN1N),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ autres référentiels

class _OngletStructures extends StatelessWidget {
  final AppState app;
  const _OngletStructures({required this.app});

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Carte(
      th: th,
      padding: const EdgeInsets.all(6),
      child: GrilleDonnees<Structure>(
        th: th,
        lignes: app.depot.structures,
        colonnes: [
          Colonne('Code', 80, (s) => s.code, tri: (s) => s.code),
          Colonne('Nom', 240, (s) => s.nom),
          Colonne('Type', 140, (s) => s.type),
          Colonne('Zone', 220, (s) => s.zone),
          Colonne('Wilaya', 180, (s) => s.wilaya),
          Colonne('Exploitation', 90, (s) => s.voletExploitation ? 'Oui' : 'Non'),
          Colonne('Volet métier', 90, (s) => s.voletMetier),
          Colonne('Statut', 90, (s) => s.statut, cellule: (c, s) => PuceStatut(s.statut, th)),
        ],
      ),
    );
  }
}

class _OngletUtilisateurs extends StatelessWidget {
  final AppState app;
  const _OngletUtilisateurs({required this.app});

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Carte(
      th: th,
      padding: const EdgeInsets.all(6),
      child: GrilleDonnees<Utilisateur>(
        th: th,
        lignes: app.depot.utilisateurs,
        colonnes: [
          Colonne('ID', 80, (u) => u.id, tri: (u) => u.id),
          Colonne('Matricule', 90, (u) => u.matricule),
          Colonne('Nom et prénom', 170, (u) => u.nom, tri: (u) => u.nom),
          Colonne('Email', 210, (u) => u.email),
          Colonne('Rôle', 110, (u) => u.role, tri: (u) => u.role),
          Colonne('Structure', 80, (u) => u.codeStructure),
          Colonne('Département', 140, (u) => u.departement),
          Colonne('Statut', 80, (u) => u.statut, cellule: (c, u) => PuceStatut(u.statut, th)),
        ],
      ),
    );
  }
}

class _OngletPermissions extends StatelessWidget {
  final AppState app;
  const _OngletPermissions({required this.app});

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.depot;
    String table(Permission p) => d.tables.where((t) => t.id == p.idTable).map((t) => t.nom).firstOrNull ?? p.idTable;
    return Carte(
      th: th,
      padding: const EdgeInsets.all(6),
      child: GrilleDonnees<Permission>(
        th: th,
        lignes: d.permissions,
        colonnes: [
          Colonne('ID', 80, (p) => p.id, tri: (p) => p.id),
          Colonne('Utilisateur', 170, (p) => d.nomUtilisateur(p.idUtilisateur), tri: (p) => d.nomUtilisateur(p.idUtilisateur)),
          Colonne('Structure', 80, (p) => d.utilisateur(p.idUtilisateur)?.codeStructure ?? ''),
          Colonne('Table', 330, (p) => table(p)),
          Colonne('Droit', 90, (p) => p.droit, tri: (p) => p.droit),
          Colonne('Valide mouvements', 120, (p) => p.peutValiderMouvement ? 'Oui' : 'Non'),
          Colonne('Vise engagements', 120, (p) => p.peutViserEngagement ? 'Oui' : 'Non'),
        ],
      ),
    );
  }
}

class _OngletTables extends StatelessWidget {
  final AppState app;
  const _OngletTables({required this.app});

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!app.droits.peutModifierSchema)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Bandeau('Seul le Super admin pourra créer ou supprimer des tables et des colonnes.',
                Icons.info_outline, th.primary),
          ),
        Expanded(
          child: Carte(
            th: th,
            padding: const EdgeInsets.all(6),
            child: GrilleDonnees<TableMeta>(
              th: th,
              lignes: app.depot.tables,
              colonnes: [
                Colonne('ID', 80, (t) => t.id),
                Colonne('Code', 210, (t) => t.code),
                Colonne('Nom', 360, (t) => t.nom),
                Colonne('Volet', 200, (t) => t.volet),
                Colonne('Périmètre', 130, (t) => t.perimetre),
                Colonne('Statut', 80, (t) => t.statut, cellule: (c, t) => PuceStatut(t.statut, th)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
