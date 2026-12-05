// Page « Exécution » : opérations de consommation du budget (exploitation, financement,
// recouvrement, accompagnement). Chaque opération réduit le « reste à consommer ».

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../domain/entites.dart';
import '../../state/app_state.dart';
import '../widgets/composants.dart';
import '../widgets/formulaire.dart';
import '../widgets/grille_donnees.dart';

const Map<String, String> _nomCourtTable = {
  CodeTable.execExploitation: 'Exploitation',
  CodeTable.execFinancement: 'Financement',
  CodeTable.execRecouvrement: 'Recouvrement',
  CodeTable.execAccompagnement: 'Accompagnement',
};

class PageExecution extends StatefulWidget {
  final AppState app;
  const PageExecution({super.key, required this.app});

  @override
  State<PageExecution> createState() => _PageExecutionState();
}

class _PageExecutionState extends State<PageExecution> {
  String _table = '';
  String _structure = '';
  String _statut = '';
  String _budget = '';
  String _recherche = '';

  AppState get app => widget.app;

  List<Operation> _lignes() {
    final d = app.droits;
    final q = _recherche.toLowerCase();
    return app.depot.operations.where((o) {
      if (o.idExercice != app.idExercice) return false;
      if (!d.voitStructure(o.codeStructure) || !d.peutLire(o.codeTable)) return false;
      if (_table.isNotEmpty && o.codeTable != _table) return false;
      if (_structure.isNotEmpty && o.codeStructure != _structure) return false;
      if (_statut.isNotEmpty && o.statut != _statut) return false;
      if (_budget.isNotEmpty && app.depot.nomenclatureDe(app.idExercice).every((p) =>
          !(p.codeBudget == _budget && p.id == app.depot.ligneBudget(o.idLigneBud)?.idLigneParam))) return false;
      if (q.isEmpty) return true;
      return o.id.toLowerCase().contains(q) ||
          o.libelle.toLowerCase().contains(q) ||
          o.numFiche.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        final c = (b.date ?? DateTime(2000)).compareTo(a.date ?? DateTime(2000));
        return c != 0 ? c : b.id.compareTo(a.id);
      });
  }

  Future<void> _nouvelle() async {
    final d = app.droits;
    final tables = [for (final c in CodeTable.execution) if (d.peutEditer(c)) c];
    final sits = app.situationsVisibles().where((s) =>
        (s.param?.estImputable ?? false) && d.peutEditerExecution(codeStructure: s.ligne.codeStructure)).toList()
      ..sort((a, b) {
        final c = a.ligne.codeStructure.compareTo(b.ligne.codeStructure);
        return c != 0 ? c : a.codeLigne.compareTo(b.codeLigne);
      });
    final ok = await afficherFormulaire(
      context,
      titre: 'Nouvelle opération d\'exécution',
      intro: 'Le mois est calculé automatiquement à partir de la date pour les lignes suivies par mois. '
          'Pour une ligne de recettes (recouvrement), le montant saisi est le montant RECOUVRÉ.',
      champs: [
        ChampChoix(
          cle: 'table',
          label: 'Table d\'exécution',
          obligatoire: true,
          options: (_) => [for (final c in tables) Option(c, _nomCourtTable[c] ?? c)],
        ),
        ChampChoix(
          cle: 'ligne',
          label: 'Ligne budgétaire',
          obligatoire: true,
          options: (v) => [
            for (final s in sits)
              if ((v['table'] ?? '').isEmpty || d.peutEditer(v['table']!, codeStructure: s.ligne.codeStructure))
                Option(s.ligne.id, '${s.ligne.codeStructure} · ${s.intitule}  (reste ${fmtMontant(s.reste)})'),
          ],
        ),
        ChampChoix(
          cle: 'fiche',
          label: 'Fiche d\'engagement',
          visible: (v) => !_estRecette(v['ligne']),
          aide: 'Obligatoire si la ligne exige une fiche (seules les fiches visées sont proposées).',
          options: (v) => [
            for (final e in app.depot.engagements)
              if (e.idLigneBud == (v['ligne'] ?? '#') && e.vise)
                Option(e.numero, '${e.numero} — ${e.objet} (${fmtMontant(e.montant)})'),
          ],
        ),
        ChampDate(cle: 'date', label: 'Date de l\'opération', obligatoire: true, initial: isoDate(DateTime.now())),
        const ChampTexte(cle: 'libelle', label: 'Libellé', obligatoire: true),
        const ChampNombre(cle: 'montant', label: 'Montant (consommé ou recouvré)', obligatoire: true),
        ChampNombre(
          cle: 'qte',
          label: 'Nombre (Nbr)',
          aide: 'Ex : nombre de dossiers, de jeunes formés, d\'équipements acquis.',
          visible: (v) => _param(v['ligne'])?.suiviQuantite ?? false,
        ),
        ChampChoix(
          cle: 'statut',
          label: 'Statut',
          initial: StatutOperation.comptabilise,
          options: (_) => const [
            Option(StatutOperation.enCours, StatutOperation.enCours),
            Option(StatutOperation.comptabilise, StatutOperation.comptabilise),
          ],
        ),
      ],
      enregistrer: (v) => app.service.creerOperation(
        Operation(
          id: '',
          codeTable: v['table']!,
          idExercice: app.idExercice,
          codeStructure: '',
          idLigneBud: v['ligne']!,
          numFiche: v['fiche'] ?? '',
          date: parseDate(v['date'] ?? ''),
          mois: '',
          libelle: v['libelle']!,
          montant: parseNumberText(v['montant'] ?? '') ?? 0,
          quantite: parseNumberText(v['qte'] ?? '') ?? 0,
          statut: v['statut']!.isEmpty ? StatutOperation.comptabilise : v['statut']!,
        ),
        app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Opération enregistrée.');
    }
  }

  LigneParam? _param(String? idLigneBud) {
    final lb = app.depot.ligneBudget(idLigneBud ?? '');
    return lb == null ? null : app.depot.ligneParam(lb.idLigneParam);
  }

  bool _estRecette(String? idLigneBud) => _param(idLigneBud)?.estRecette ?? false;

  Future<void> _agir(Operation o, bool comptabiliser) async {
    final err = comptabiliser
        ? app.service.comptabiliserOperation(o, app.utilisateur)
        : app.service.annulerOperation(o, app.utilisateur);
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Action impossible', err);
    } else {
      app.notifierChangement();
      if (mounted) afficherMessage(context, comptabiliser ? 'Opération comptabilisée.' : 'Opération annulée.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.droits;
    if (!CodeTable.execution.any(d.peutLire)) {
      return AccesRefuse(th: th, table: 'Exécution du budget');
    }
    final lignes = _lignes();
    // Dépenses et recettes sont comptées à part : on ne les additionne jamais.
    double somme(bool recette) => lignes
        .where((o) => o.comptabilisee && _estRecette(o.idLigneBud) == recette)
        .fold<double>(0, (a, o) => a + o.montant);
    final devise = app.depot.parametres.devise;
    final resume = [
      'consommé ${fmtMontant(somme(false))} $devise',
      if (lignes.any((o) => _estRecette(o.idLigneBud))) 'recouvré ${fmtMontant(somme(true))} $devise',
    ].join(' · ');
    final structures = d.structuresVisibles();

    return PageListe(
      th: th,
      titre: 'Exécution du budget',
      sousTitre: 'Exercice ${app.exercice.annee} · ${lignes.length} opération(s) · $resume',
      bandeau: app.exercice.enExecution
          ? null
          : Bandeau('La saisie d\'opérations n\'est possible que pendant l\'étape « ${Cycle.enExecution} ».',
              Icons.info_outline, th.warn),
      actions: [
        BoutonAction(
          th: th,
          principal: true,
          texte: 'Nouvelle opération',
          icone: Icons.add,
          onTap: d.peutEditerExecution() && app.exercice.enExecution ? _nouvelle : null,
        ),
      ],
      filtres: [
        ChampRecherche(onChanged: (v) => setState(() => _recherche = v)),
        FiltreChoix(
          th: th,
          label: 'Budget',
          valeur: _budget,
          options: app.optionsBudgets(),
          onChanged: (v) => setState(() => _budget = v),
          largeur: 200,
        ),
        FiltreChoix(
          th: th,
          label: 'Table',
          valeur: _table,
          options: [for (final e in _nomCourtTable.entries) if (d.peutLire(e.key)) MapEntry(e.key, e.value)],
          onChanged: (v) => setState(() => _table = v),
          largeur: 170,
        ),
        FiltreChoix(
          th: th,
          label: 'Structure',
          valeur: _structure,
          options: [for (final s in structures) MapEntry(s.code, '${s.code} — ${s.nom}')],
          onChanged: (v) => setState(() => _structure = v),
          largeur: 230,
        ),
        FiltreChoix(
          th: th,
          label: 'Statut',
          valeur: _statut,
          options: [for (final s in StatutOperation.tous) MapEntry(s, s)],
          onChanged: (v) => setState(() => _statut = v),
          largeur: 160,
        ),
      ],
      grille: GrilleDonnees<Operation>(
        th: th,
        lignes: lignes,
        messageVide: 'Aucune opération pour ces filtres.',
        colonnes: [
          Colonne('N°', 75, (o) => o.id, tri: (o) => o.id),
          Colonne('Date', 85, (o) => fmtDate(o.date), tri: (o) => o.date ?? DateTime(2000)),
          Colonne('Table', 110, (o) => _nomCourtTable[o.codeTable] ?? o.codeTable, tri: (o) => o.codeTable),
          Colonne('Structure', 70, (o) => o.codeStructure, tri: (o) => o.codeStructure),
          Colonne('Ligne', 200, (o) => app.depot.intituleLigne(o.idLigneBud)),
          Colonne('Fiche', 100, (o) => o.numFiche),
          Colonne('Mois', 80, (o) => o.mois),
          Colonne('Libellé', 250, (o) => o.libelle),
          Colonne('Montant', 90, (o) => fmtMontant(o.montant), droite: true, tri: (o) => o.montant),
          Colonne('Nbr', 110, (o) {
            final p = _param(o.idLigneBud);
            return (p?.suiviQuantite ?? false) ? '${fmtMontant(o.quantite)} ${p!.uniteQuantite}' : '';
          }, droite: true, tri: (o) => o.quantite),
          Colonne('Statut', 115, (o) => o.statut,
              tri: (o) => o.statut, cellule: (c, o) => PuceStatut(o.statut, th)),
          Colonne('Actions', 90, (o) => '', cellule: (c, o) {
            final peut = d.peutEditer(o.codeTable, codeStructure: o.codeStructure) && app.exercice.enExecution;
            return Row(mainAxisSize: MainAxisSize.min, children: [
              if (peut && o.statut == StatutOperation.enCours)
                IconeAction(
                    icone: Icons.task_alt, aide: 'Comptabiliser', couleur: th.pos, onTap: () => _agir(o, true)),
              if (peut && o.statut != StatutOperation.annule)
                IconeAction(
                    icone: Icons.block, aide: 'Annuler l\'opération', couleur: th.bad, onTap: () => _agir(o, false)),
            ]);
          }),
        ],
      ),
    );
  }
}
