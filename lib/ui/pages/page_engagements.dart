// Page « Engagements » : fiches d'engagement et circuit de visa.
// Seules les fiches « Visé » réduisent le disponible de la ligne budgétaire.

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../core/impression.dart';
import '../../documents/modeles.dart';
import '../../domain/entites.dart';
import '../../state/app_state.dart';
import '../widgets/composants.dart';
import '../widgets/formulaire.dart';
import '../widgets/grille_donnees.dart';

class PageEngagements extends StatefulWidget {
  final AppState app;
  const PageEngagements({super.key, required this.app});

  @override
  State<PageEngagements> createState() => _PageEngagementsState();
}

class _PageEngagementsState extends State<PageEngagements> {
  String _structure = '';
  String _statut = '';
  String _recherche = '';

  AppState get app => widget.app;

  double _consomme(Engagement e) => app.depot.operations
      .where((o) => o.numFiche == e.numero && o.comptabilisee)
      .fold<double>(0, (a, o) => a + o.montant);

  List<Engagement> _lignes() {
    final d = app.droits;
    final q = _recherche.toLowerCase();
    return app.depot.engagements.where((e) {
      if (e.idExercice != app.idExercice) return false;
      if (!d.voitStructure(e.codeStructure)) return false;
      if (_structure.isNotEmpty && e.codeStructure != _structure) return false;
      if (_statut.isNotEmpty && e.statutVisa != _statut) return false;
      if (q.isEmpty) return true;
      return e.numero.toLowerCase().contains(q) || e.objet.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.numero.compareTo(a.numero));
  }

  Future<void> _nouveau() async {
    final d = app.droits;
    final sits = app.situationsVisibles().where((s) =>
        (s.param?.estImputable ?? false) && !s.estRecette &&
        d.peutEditer(CodeTable.engagement, codeStructure: s.ligne.codeStructure)).toList()
      ..sort((a, b) {
        final c = a.ligne.codeStructure.compareTo(b.ligne.codeStructure);
        return c != 0 ? c : a.codeLigne.compareTo(b.codeLigne);
      });
    final ok = await afficherFormulaire(
      context,
      titre: 'Nouvelle fiche d\'engagement',
      intro: 'La fiche sera « En attente visa ». Elle ne réduit le disponible qu\'une fois visée.',
      champs: [
        ChampChoix(
          cle: 'ligne',
          label: 'Ligne budgétaire',
          obligatoire: true,
          options: (_) => [
            for (final s in sits)
              Option(s.ligne.id,
                  '${s.ligne.codeStructure} · ${s.intitule}  (dispo ${fmtMontant(s.dispoEngagement)})'),
          ],
        ),
        ChampDate(cle: 'date', label: 'Date de l\'engagement', obligatoire: true, initial: isoDate(DateTime.now())),
        const ChampTexte(cle: 'objet', label: 'Objet', obligatoire: true, lignes: 2),
        const ChampNombre(cle: 'montant', label: 'Montant à engager', obligatoire: true),
        const ChampTexte(cle: 'obs', label: 'Observations'),
      ],
      enregistrer: (v) => app.service.creerEngagement(
        Engagement(
          numero: '',
          idExercice: app.idExercice,
          codeStructure: '',
          idLigneBud: v['ligne']!,
          date: parseDate(v['date'] ?? ''),
          objet: v['objet']!,
          montant: parseNumberText(v['montant'] ?? '') ?? 0,
          statutVisa: StatutVisa.enAttente,
          observations: v['obs'] ?? '',
        ),
        app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Fiche enregistrée : elle attend le visa.');
    }
  }

  Future<void> _vise(Engagement e) async {
    final ok = await confirmer(
      context,
      'Viser la fiche ${e.numero} ?',
      '${fmtMontant(e.montant)} DA seront engagés sur « ${app.depot.intituleLigne(e.idLigneBud)} » '
          '(${e.codeStructure}).',
      boutonOk: 'Viser',
    );
    if (!ok) return;
    final err = app.service.viserEngagement(e, app.utilisateur);
    if (!mounted) return;
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Visa impossible', err);
    } else {
      app.notifierChangement();
      afficherMessage(context, 'Fiche ${e.numero} visée.');
    }
  }

  Future<void> _rejeter(Engagement e) async {
    final ok = await afficherFormulaire(
      context,
      titre: 'Rejeter la fiche ${e.numero}',
      boutonOk: 'Rejeter',
      champs: const [ChampTexte(cle: 'obs', label: 'Motif du rejet', obligatoire: true, lignes: 2)],
      enregistrer: (v) => app.service.rejeterEngagement(e, app.utilisateur, observation: v['obs'] ?? ''),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Fiche rejetée.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.droits;
    if (!d.peutLire(CodeTable.engagement)) return AccesRefuse(th: th, table: 'Opérations d\'Engagement');
    final lignes = _lignes();
    final engage = lignes.where((e) => e.vise).fold<double>(0, (a, e) => a + e.montant);
    final attente = lignes.where((e) => e.statutVisa == StatutVisa.enAttente).length;
    final structures = d.structuresVisibles();

    return PageListe(
      th: th,
      titre: 'Fiches d\'engagement',
      sousTitre: 'Exercice ${app.exercice.annee} · engagé (visé) ${fmtMontant(engage)} DA · $attente fiche(s) en attente de visa',
      bandeau: app.exercice.enExecution
          ? null
          : Bandeau('Les engagements ne sont possibles que pendant l\'étape « ${Cycle.enExecution} ».',
              Icons.info_outline, th.warn),
      actions: [
        BoutonAction(
          th: th,
          texte: 'Situation (PDF)',
          icone: Icons.picture_as_pdf_outlined,
          onTap: () => ouvrirDocument(GenerateurDocuments(app.depot, app.utilisateur).situationEngagements(
              app.idExercice, [for (final s in structures) s.code])),
        ),
        BoutonAction(
          th: th,
          principal: true,
          texte: 'Nouvelle fiche',
          icone: Icons.add,
          onTap: d.peutEditer(CodeTable.engagement) && app.exercice.enExecution ? _nouveau : null,
        ),
      ],
      filtres: [
        ChampRecherche(onChanged: (v) => setState(() => _recherche = v)),
        FiltreChoix(
          th: th,
          label: 'Structure',
          valeur: _structure,
          options: [for (final s in structures) MapEntry(s.code, '${s.code} — ${s.nom}')],
          onChanged: (v) => setState(() => _structure = v),
          largeur: 240,
        ),
        FiltreChoix(
          th: th,
          label: 'Statut du visa',
          valeur: _statut,
          options: [for (final s in StatutVisa.tous) MapEntry(s, s)],
          onChanged: (v) => setState(() => _statut = v),
          largeur: 180,
        ),
      ],
      grille: GrilleDonnees<Engagement>(
        th: th,
        lignes: lignes,
        messageVide: 'Aucune fiche pour ces filtres.',
        colonnes: [
          Colonne('N° fiche', 100, (e) => e.numero, tri: (e) => e.numero),
          Colonne('Date', 85, (e) => fmtDate(e.date), tri: (e) => e.date ?? DateTime(2000)),
          Colonne('Structure', 70, (e) => e.codeStructure, tri: (e) => e.codeStructure),
          Colonne('Ligne', 200, (e) => app.depot.intituleLigne(e.idLigneBud)),
          Colonne('Objet', 240, (e) => e.objet),
          Colonne('Engagé', 90, (e) => fmtMontant(e.montant), droite: true, tri: (e) => e.montant),
          Colonne('Consommé', 90, (e) => fmtMontant(_consomme(e)), droite: true, tri: (e) => _consomme(e)),
          Colonne('Reste fiche', 90, (e) => fmtMontant(e.montant - _consomme(e)), droite: true,
              tri: (e) => e.montant - _consomme(e)),
          Colonne('Visa', 120, (e) => e.statutVisa,
              tri: (e) => e.statutVisa, cellule: (c, e) => PuceStatut(e.statutVisa, th)),
          Colonne('Actions', 130, (e) => '', cellule: (c, e) {
            return Row(mainAxisSize: MainAxisSize.min, children: [
              IconeAction(
                icone: Icons.print_outlined,
                aide: 'Imprimer la fiche à signer',
                couleur: th.primary,
                onTap: () => ouvrirDocument(GenerateurDocuments(app.depot, app.utilisateur).ficheEngagement(e)),
              ),
              if (e.statutVisa == StatutVisa.enAttente && d.peutViserEngagement) ...[
                IconeAction(icone: Icons.verified_outlined, aide: 'Viser', couleur: th.pos, onTap: () => _vise(e)),
                IconeAction(icone: Icons.cancel_outlined, aide: 'Rejeter', couleur: th.bad, onTap: () => _rejeter(e)),
              ],
            ]);
          }),
        ],
      ),
    );
  }
}
