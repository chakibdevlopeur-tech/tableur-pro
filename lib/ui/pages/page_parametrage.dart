// Page « Paramétrage » (Département Budget) : exercices et cycle budgétaire, nomenclature
// à 5 niveaux, structures, utilisateurs, permissions et tables.
// Seuls Admin et Super admin peuvent modifier ; les autres consultent la nomenclature.

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../data/parametres.dart';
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
      length: admin ? 8 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EnteteDePage(
              th: th,
              titre: 'Paramétrage',
              sousTitre: admin
                  ? 'Cycle des exercices, nomenclature, structures, utilisateurs, droits, listes et réglages'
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
                if (admin) const Tab(text: 'Listes'),
                if (admin) const Tab(text: 'Paramètres'),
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
                  if (admin) _OngletListes(app: app),
                  if (admin) _OngletParametres(app: app),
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
        ChampChoix(
          cle: 'nature',
          label: 'Nature du budget',
          initial: Nature.depense,
          visible: (v) => v['niveau'] == Niveau.budget,
          aide: 'Une recette (ex : recouvrement) se réalise ; une dépense se consomme. '
              'Les lignes en dessous héritent de cette nature.',
          options: (_) => const [Option(Nature.depense, Nature.depense), Option(Nature.recette, Nature.recette)],
        ),
        ..._champsQuantite('Non', ''),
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
        nature: v['nature'] ?? Nature.depense,
        suiviQuantite: v['qte'] == 'Oui',
        uniteQuantite: v['unite'] ?? '',
        u: app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Ligne ajoutée à la nomenclature.');
    }
  }

  /// Champs « suivi en nombre (Nbr) » : l'unité vient de la liste modifiable « Unités de quantité ».
  List<Champ> _champsQuantite(String suivi, String unite) => [
        ChampChoix(
          cle: 'qte',
          label: 'Suivi en nombre (Nbr) en plus du montant',
          initial: suivi,
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ChampChoix(
          cle: 'unite',
          label: 'Unité du nombre',
          initial: unite,
          visible: (v) => v['qte'] == 'Oui',
          aide: 'Liste modifiable dans l\'onglet « Listes ».',
          options: (_) => [for (final u in app.depot.listes.de(NomListe.uniteQuantite)) Option(u, u)],
        ),
      ];

  Future<void> _modifier(LigneParam p) async {
    final ok = await afficherFormulaire(
      context,
      titre: 'Modifier — ${p.code}',
      intro: 'Niveau : ${p.niveau}. Le code ne peut pas changer une fois créé.',
      champs: [
        ChampTexte(cle: 'intitule', label: 'Intitulé', obligatoire: true, initial: p.intitule),
        ChampChoix(
          cle: 'perimetre',
          label: 'Périmètre',
          initial: p.perimetre,
          obligatoire: true,
          options: (_) => [for (final x in Perimetre.tous) Option(x, x)],
        ),
        ChampChoix(
          cle: 'suivi',
          label: 'Mode de suivi',
          initial: p.modeSuivi,
          obligatoire: true,
          options: (_) => const [Option(ModeSuivi.mensuel, ModeSuivi.mensuel), Option(ModeSuivi.annuel, ModeSuivi.annuel)],
        ),
        ChampChoix(
          cle: 'imputable',
          label: 'Imputable (reçoit un budget)',
          initial: p.estImputable ? 'Oui' : 'Non',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ChampChoix(
          cle: 'fiche',
          label: 'Fiche d\'engagement obligatoire',
          initial: p.ficheEngagement ? 'Oui' : 'Non',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ..._champsQuantite(p.suiviQuantite ? 'Oui' : 'Non', p.uniteQuantite),
      ],
      enregistrer: (v) => app.service.modifierLigneParam(
        p,
        intitule: v['intitule']!,
        perimetre: v['perimetre']!,
        modeSuivi: v['suivi']!,
        imputable: v['imputable'] == 'Oui',
        ficheEngagement: v['fiche'] == 'Oui',
        suiviQuantite: v['qte'] == 'Oui',
        uniteQuantite: v['unite'] ?? '',
        u: app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Ligne modifiée.');
    }
  }

  Future<void> _supprimer(LigneParam p) async {
    final oui = await confirmer(context, 'Supprimer « ${p.intitule} » ?', 'Possible seulement si la ligne n\'est utilisée nulle part.',
        boutonOk: 'Supprimer');
    if (!oui) return;
    final err = app.service.supprimerLigneParam(p, app.utilisateur);
    if (!mounted) return;
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Suppression impossible', err);
    } else {
      app.notifierChangement();
      afficherMessage(context, 'Ligne supprimée.');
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
                Colonne('Nature', 80, (p) => p.nature),
                Colonne('Nbr', 130, (p) => p.suiviQuantite ? p.uniteQuantite : ''),
                Colonne('N-1 → N', 90, (p) => p.statutN1N),
                Colonne('Actions', 90, (p) => '', cellule: (c, p) => Row(mainAxisSize: MainAxisSize.min, children: [
                      IconeAction(
                          icone: Icons.edit_outlined,
                          aide: 'Modifier',
                          couleur: th.primary,
                          onTap: peutAjouter ? () => _modifier(p) : null),
                      IconeAction(
                          icone: Icons.delete_outline,
                          aide: 'Supprimer',
                          couleur: th.bad,
                          onTap: peutAjouter ? () => _supprimer(p) : null),
                    ])),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ autres référentiels

/// En-tête commun des onglets : un texte à gauche, un bouton « Ajouter » à droite.
Widget _barreOnglet(AppState app, String texte, String bouton, VoidCallback? onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(child: Text(texte, style: TextStyle(color: app.th.ink2))),
        BoutonAction(th: app.th, principal: true, texte: bouton, icone: Icons.add, onTap: onTap),
      ]),
    );

List<Option> _optionsListe(AppState app, String liste, {String actuelle = ''}) {
  final l = app.depot.listes.de(liste);
  if (actuelle.isNotEmpty && !l.contains(actuelle)) l.add(actuelle); // valeur désactivée mais encore utilisée
  return [for (final v in l) Option(v, v)];
}

class _OngletStructures extends StatefulWidget {
  final AppState app;
  const _OngletStructures({required this.app});
  @override
  State<_OngletStructures> createState() => _OngletStructuresState();
}

class _OngletStructuresState extends State<_OngletStructures> {
  AppState get app => widget.app;

  List<Champ> _champs(Structure? s) => [
        ChampTexte(cle: 'code', label: 'Code (ex : AW-09)', obligatoire: true, initial: s?.code ?? '', lectureSeule: s != null),
        ChampTexte(cle: 'nom', label: 'Nom', obligatoire: true, initial: s?.nom ?? ''),
        ChampChoix(
          cle: 'type',
          label: 'Type',
          obligatoire: true,
          initial: s?.type ?? TypeStructure.agence,
          options: (_) => const [Option(TypeStructure.dg, TypeStructure.dg), Option(TypeStructure.agence, TypeStructure.agence)],
        ),
        ChampChoix(
          cle: 'zone',
          label: 'Zone / région',
          initial: s?.zone ?? '',
          aide: 'Liste modifiable dans l\'onglet « Listes ».',
          options: (_) => _optionsListe(app, NomListe.zoneRegion, actuelle: s?.zone ?? ''),
        ),
        ChampTexte(cle: 'wilaya', label: 'Wilaya', initial: s?.wilaya ?? ''),
        ChampChoix(
          cle: 'exploitation',
          label: 'Volet exploitation',
          initial: (s?.voletExploitation ?? true) ? 'Oui' : 'Non',
          options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
        ),
        ChampChoix(
          cle: 'metier',
          label: 'Volet métier',
          initial: s?.voletMetier ?? 'Agences',
          options: (_) => const [Option('DG', 'DG'), Option('Agences', 'Agences'), Option('Les deux', 'Les deux'), Option('Non', 'Non')],
        ),
        ChampChoix(
          cle: 'statut',
          label: 'Statut',
          initial: s?.statut ?? 'Active',
          options: (_) => const [Option('Active', 'Active'), Option('Inactive', 'Inactive')],
        ),
      ];

  Structure _depuis(Valeurs v, Structure? s) => Structure(
        code: (s?.code ?? v['code'] ?? '').trim(),
        nom: v['nom'] ?? '',
        type: v['type'] ?? TypeStructure.agence,
        zone: v['zone'] ?? '',
        wilaya: v['wilaya'] ?? '',
        voletExploitation: v['exploitation'] == 'Oui',
        voletMetier: v['metier'] ?? '',
        statut: v['statut'] ?? 'Active',
      );

  Future<void> _creer() async {
    final ok = await afficherFormulaire(context,
        titre: 'Nouvelle structure',
        champs: _champs(null),
        enregistrer: (v) => app.referentiels.creerStructure(_depuis(v, null), app.utilisateur));
    if (ok) app.notifierChangement();
  }

  Future<void> _modifier(Structure s) async {
    final ok = await afficherFormulaire(context,
        titre: 'Modifier ${s.code}',
        champs: _champs(s),
        enregistrer: (v) {
          final n = _depuis(v, s);
          final err = app.referentiels.modifierStructure(n, app.utilisateur);
          if (err.isEmpty) {
            s
              ..nom = n.nom
              ..type = n.type
              ..zone = n.zone
              ..wilaya = n.wilaya
              ..voletExploitation = n.voletExploitation
              ..voletMetier = n.voletMetier
              ..statut = n.statut;
          }
          return err;
        });
    if (ok) app.notifierChangement();
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _barreOnglet(app, '${app.depot.structures.length} structure(s)', 'Nouvelle structure', _creer),
      Expanded(
        child: Carte(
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
              Colonne('Actions', 70, (s) => '',
                  cellule: (c, s) => IconeAction(icone: Icons.edit_outlined, aide: 'Modifier', couleur: th.primary, onTap: () => _modifier(s))),
            ],
          ),
        ),
      ),
    ]);
  }
}

class _OngletUtilisateurs extends StatefulWidget {
  final AppState app;
  const _OngletUtilisateurs({required this.app});
  @override
  State<_OngletUtilisateurs> createState() => _OngletUtilisateursState();
}

class _OngletUtilisateursState extends State<_OngletUtilisateurs> {
  AppState get app => widget.app;

  Future<void> _creer() async {
    final ok = await afficherFormulaire(context,
        titre: 'Nouvel utilisateur',
        champs: [
          const ChampTexte(cle: 'matricule', label: 'Matricule'),
          const ChampTexte(cle: 'nom', label: 'Nom et prénom', obligatoire: true),
          const ChampTexte(cle: 'email', label: 'Email'),
          ChampChoix(
            cle: 'role',
            label: 'Rôle',
            obligatoire: true,
            initial: Roles.utilisateur,
            options: (_) => [for (final r in Roles.tous) Option(r, r)],
          ),
          ChampChoix(
            cle: 'structure',
            label: 'Structure',
            obligatoire: true,
            options: (_) => [for (final s in app.depot.structures) Option(s.code, '${s.code} — ${s.nom}')],
          ),
          ChampChoix(
            cle: 'departement',
            label: 'Département',
            options: (_) => _optionsListe(app, NomListe.departement),
          ),
        ],
        enregistrer: (v) => app.referentiels.creerUtilisateur(
              matricule: v['matricule'] ?? '',
              nom: v['nom'] ?? '',
              email: v['email'] ?? '',
              role: v['role'] ?? '',
              codeStructure: v['structure'] ?? '',
              departement: v['departement'] ?? '',
              u: app.utilisateur,
            ));
    if (ok) app.notifierChangement();
  }

  Future<void> _modifier(Utilisateur x) async {
    final ok = await afficherFormulaire(context,
        titre: 'Modifier ${x.nom}',
        champs: [
          ChampTexte(cle: 'nom', label: 'Nom et prénom', obligatoire: true, initial: x.nom),
          ChampTexte(cle: 'email', label: 'Email', initial: x.email),
          ChampChoix(
            cle: 'role',
            label: 'Rôle',
            obligatoire: true,
            initial: x.role,
            options: (_) => [for (final r in Roles.tous) Option(r, r)],
          ),
          ChampChoix(
            cle: 'departement',
            label: 'Département',
            initial: x.departement,
            options: (_) => _optionsListe(app, NomListe.departement, actuelle: x.departement),
          ),
          ChampChoix(
            cle: 'statut',
            label: 'Statut',
            initial: x.statut,
            options: (_) => const [Option('Actif', 'Actif'), Option('Inactif', 'Inactif')],
          ),
        ],
        enregistrer: (v) => app.referentiels.modifierUtilisateur(
              x,
              nom: v['nom'] ?? '',
              email: v['email'] ?? '',
              role: v['role'] ?? '',
              departement: v['departement'] ?? '',
              statut: v['statut'] ?? 'Actif',
              u: app.utilisateur,
            ));
    if (ok) app.notifierChangement();
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _barreOnglet(app, '${app.depot.utilisateurs.length} utilisateur(s)', 'Nouvel utilisateur', _creer),
      Expanded(
        child: Carte(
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
              Colonne('Actions', 70, (u) => '',
                  cellule: (c, u) => IconeAction(icone: Icons.edit_outlined, aide: 'Modifier', couleur: th.primary, onTap: () => _modifier(u))),
            ],
          ),
        ),
      ),
    ]);
  }
}

class _OngletPermissions extends StatefulWidget {
  final AppState app;
  const _OngletPermissions({required this.app});
  @override
  State<_OngletPermissions> createState() => _OngletPermissionsState();
}

class _OngletPermissionsState extends State<_OngletPermissions> {
  AppState get app => widget.app;

  Future<void> _creer() async {
    final d = app.depot;
    final ok = await afficherFormulaire(context,
        titre: 'Nouvelle permission',
        intro: 'Une permission donne à un utilisateur un droit sur une table (Éditeur ou Lecteur).',
        champs: [
          ChampChoix(
            cle: 'user',
            label: 'Utilisateur',
            obligatoire: true,
            options: (_) => [for (final u in d.utilisateurs) Option(u.id, '${u.nom} (${u.codeStructure})')],
          ),
          ChampChoix(
            cle: 'table',
            label: 'Table',
            obligatoire: true,
            options: (_) => [for (final t in d.tables) Option(t.id, t.nom)],
          ),
          ChampChoix(
            cle: 'droit',
            label: 'Droit',
            obligatoire: true,
            initial: Droit.lecteur,
            options: (_) => [for (final x in Droit.tous) Option(x, x)],
          ),
          ChampChoix(
            cle: 'valider',
            label: 'Peut valider les mouvements',
            initial: 'Non',
            options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
          ),
          ChampChoix(
            cle: 'viser',
            label: 'Peut viser les engagements',
            initial: 'Non',
            options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
          ),
        ],
        enregistrer: (v) => app.referentiels.creerPermission(
              idUtilisateur: v['user'] ?? '',
              idTable: v['table'] ?? '',
              droit: v['droit'] ?? '',
              peutValider: v['valider'] == 'Oui',
              peutViser: v['viser'] == 'Oui',
              u: app.utilisateur,
            ));
    if (ok) app.notifierChangement();
  }

  Future<void> _supprimer(Permission p) async {
    final oui = await confirmer(context, 'Retirer cette permission ?',
        '${app.depot.nomUtilisateur(p.idUtilisateur)} perdra son droit sur cette table.',
        boutonOk: 'Retirer');
    if (!oui) return;
    final err = app.referentiels.supprimerPermission(p, app.utilisateur);
    if (!mounted) return;
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Action impossible', err);
    } else {
      app.notifierChangement();
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.depot;
    String table(Permission p) => d.tables.where((t) => t.id == p.idTable).map((t) => t.nom).firstOrNull ?? p.idTable;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _barreOnglet(app, '${d.permissions.length} permission(s)', 'Nouvelle permission', _creer),
      Expanded(
        child: Carte(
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
              Colonne('Actions', 70, (p) => '',
                  cellule: (c, p) => IconeAction(icone: Icons.delete_outline, aide: 'Retirer', couleur: th.bad, onTap: () => _supprimer(p))),
            ],
          ),
        ),
      ),
    ]);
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


// ------------------------------------------------------------------- listes

/// Listes déroulantes libres : zones, départements, unités du Nbr... Modifiables sans code.
class _OngletListes extends StatefulWidget {
  final AppState app;
  const _OngletListes({required this.app});
  @override
  State<_OngletListes> createState() => _OngletListesState();
}

class _OngletListesState extends State<_OngletListes> {
  AppState get app => widget.app;

  Future<void> _ajouter() async {
    final ok = await afficherFormulaire(context,
        titre: 'Nouvelle valeur',
        champs: [
          ChampChoix(
            cle: 'liste',
            label: 'Liste',
            obligatoire: true,
            options: (_) => [for (final e in NomListe.tous.entries) Option(e.key, e.value)],
          ),
          const ChampTexte(cle: 'valeur', label: 'Valeur', obligatoire: true),
        ],
        enregistrer: (v) => app.referentiels.ajouterValeurListe(v['liste'] ?? '', v['valeur'] ?? '', app.utilisateur));
    if (ok) app.notifierChangement();
  }

  Future<void> _modifier(ValeurListe x) async {
    final ok = await afficherFormulaire(context,
        titre: 'Modifier la valeur',
        intro: 'Renommer met aussi à jour les données qui utilisent cette valeur. '
            'Désactiver la retire des listes de choix sans toucher à l\'existant.',
        champs: [
          ChampTexte(cle: 'valeur', label: 'Valeur', obligatoire: true, initial: x.valeur),
          ChampChoix(
            cle: 'actif',
            label: 'Active',
            initial: x.actif ? 'Oui' : 'Non',
            options: (_) => const [Option('Oui', 'Oui'), Option('Non', 'Non')],
          ),
        ],
        enregistrer: (v) =>
            app.referentiels.modifierValeurListe(x, valeur: v['valeur'] ?? '', actif: v['actif'] == 'Oui', u: app.utilisateur));
    if (ok) app.notifierChangement();
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final l = [...app.depot.listes.valeurs]
      ..sort((a, b) {
        final c = a.liste.compareTo(b.liste);
        return c != 0 ? c : a.ordre.compareTo(b.ordre);
      });
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _barreOnglet(app, 'Listes de choix utilisées dans les formulaires', 'Nouvelle valeur', _ajouter),
      Expanded(
        child: Carte(
          th: th,
          padding: const EdgeInsets.all(6),
          child: GrilleDonnees<ValeurListe>(
            th: th,
            lignes: l,
            colonnes: [
              Colonne('Liste', 200, (x) => NomListe.tous[x.liste] ?? x.liste),
              Colonne('Valeur', 320, (x) => x.valeur),
              Colonne('Active', 80, (x) => x.actif ? 'Oui' : 'Non'),
              Colonne('Actions', 70, (x) => '',
                  cellule: (c, x) => IconeAction(icone: Icons.edit_outlined, aide: 'Modifier', couleur: th.primary, onTap: () => _modifier(x))),
            ],
          ),
        ),
      ),
    ]);
  }
}

// --------------------------------------------------------------- paramètres

/// Réglages : nom de l'application, devise, seuils, titres de signature... Modifiables sans code.
class _OngletParametres extends StatefulWidget {
  final AppState app;
  const _OngletParametres({required this.app});
  @override
  State<_OngletParametres> createState() => _OngletParametresState();
}

class _OngletParametresState extends State<_OngletParametres> {
  AppState get app => widget.app;

  Future<void> _modifier(Parametre p) async {
    final ok = await afficherFormulaire(context,
        titre: 'Modifier le réglage',
        intro: p.description,
        champs: [ChampTexte(cle: 'valeur', label: p.cle, obligatoire: true, initial: p.valeur)],
        enregistrer: (v) => app.referentiels.modifierParametre(p, v['valeur'] ?? '', app.utilisateur));
    if (ok) app.notifierChangement();
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    return Carte(
      th: th,
      padding: const EdgeInsets.all(6),
      child: GrilleDonnees<Parametre>(
        th: th,
        lignes: app.depot.parametres.lignes,
        colonnes: [
          Colonne('Réglage', 190, (p) => p.cle),
          Colonne('Valeur', 260, (p) => p.valeur),
          Colonne('À quoi ça sert', 520, (p) => p.description),
          Colonne('Actions', 70, (p) => '',
              cellule: (c, p) => IconeAction(icone: Icons.edit_outlined, aide: 'Modifier', couleur: th.primary, onTap: () => _modifier(p))),
        ],
      ),
    );
  }
}
