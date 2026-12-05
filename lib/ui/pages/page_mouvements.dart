// Page « Mouvements » : réaménagements (même structure) et transferts (structures différentes).
// Règle clé : un mouvement n'a AUCUN effet sur le budget tant qu'il n'est pas « Validé ».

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

class PageMouvements extends StatefulWidget {
  final AppState app;
  const PageMouvements({super.key, required this.app});

  @override
  State<PageMouvements> createState() => _PageMouvementsState();
}

class _PageMouvementsState extends State<PageMouvements> {
  String _type = '';
  String _statut = '';
  String _recherche = '';

  AppState get app => widget.app;

  List<Mouvement> _lignes() {
    final d = app.droits;
    final q = _recherche.toLowerCase();
    return app.depot.mouvements.where((m) {
      final src = app.depot.ligneBudget(m.ligneSource);
      if (src?.idExercice != app.idExercice) return false;
      if (!d.voitStructure(m.structSource) && !d.voitStructure(m.structCible)) return false;
      if (_type.isNotEmpty && m.type != _type) return false;
      if (_statut.isNotEmpty && m.statut != _statut) return false;
      if (q.isEmpty) return true;
      return m.id.toLowerCase().contains(q) || m.motif.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  String _libelleLigne(String idLigneBud) {
    final b = app.depot.ligneBudget(idLigneBud);
    if (b == null) return idLigneBud;
    return '${b.codeStructure} · ${app.depot.intituleLigne(idLigneBud)}';
  }

  Future<void> _nouveau() async {
    final ex = app.exercice;
    final d = app.droits;
    final sits = app.calc.situations(ex.id);
    List<Option> options(bool source) {
      // Les recettes (recouvrement) ne font jamais l'objet d'un mouvement.
      final l = sits.values.where((s) => !s.estRecette && (!source || d.voitStructure(s.ligne.codeStructure))).toList()
        ..sort((a, b) {
          final c = a.ligne.codeStructure.compareTo(b.ligne.codeStructure);
          return c != 0 ? c : a.codeLigne.compareTo(b.codeLigne);
        });
      return [
        for (final s in l)
          Option(
            s.ligne.id,
            '${s.ligne.codeStructure} · ${s.intitule}${source ? '  (dispo ${fmtMontant(s.dispoEngagement)})' : ''}',
          ),
      ];
    }

    final ok = await afficherFormulaire(
      context,
      titre: 'Nouvelle demande de mouvement',
      intro: 'Réaménagement : même structure. Transfert : structures différentes. '
          'La demande reste « En attente » jusqu\'à validation.',
      champs: [
        ChampChoix(
          cle: 'type',
          label: 'Type de mouvement',
          obligatoire: true,
          options: (_) => [for (final t in TypeMouvement.tous) Option(t, t)],
        ),
        ChampChoix(cle: 'source', label: 'Ligne source (crédits retirés)', obligatoire: true, options: (_) => options(true)),
        ChampChoix(cle: 'cible', label: 'Ligne cible (crédits ajoutés)', obligatoire: true, options: (_) => options(false)),
        const ChampNombre(cle: 'montant', label: 'Montant', obligatoire: true),
        const ChampTexte(cle: 'motif', label: 'Motif', obligatoire: true, lignes: 2),
      ],
      enregistrer: (v) => app.service.creerMouvement(
        Mouvement(
          id: '',
          type: v['type']!,
          dateDemande: DateTime.now(),
          structSource: '',
          ligneSource: v['source']!,
          structCible: '',
          ligneCible: v['cible']!,
          montant: parseNumberText(v['montant'] ?? '') ?? 0,
          motif: v['motif']!,
          statut: StatutMouvement.enAttente,
        ),
        app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Demande enregistrée : elle attend la validation du Département Budget.');
    }
  }

  Future<void> _decider(Mouvement m, bool valider) async {
    final ok = await confirmer(
      context,
      valider ? 'Valider le mouvement ${m.id} ?' : 'Rejeter le mouvement ${m.id} ?',
      valider
          ? '${fmtMontant(m.montant)} DA seront déplacés de « ${_libelleLigne(m.ligneSource)} » '
              'vers « ${_libelleLigne(m.ligneCible)} ». Le budget actuel sera modifié.'
          : 'Le mouvement sera rejeté et n\'aura aucun effet sur le budget.',
      boutonOk: valider ? 'Valider' : 'Rejeter',
    );
    if (!ok) return;
    final err = valider
        ? app.service.validerMouvement(m, app.utilisateur)
        : app.service.rejeterMouvement(m, app.utilisateur);
    if (!mounted) return;
    if (err.isNotEmpty) {
      await afficherErreurs(context, 'Action impossible', err);
    } else {
      app.notifierChangement();
      afficherMessage(context, valider ? 'Mouvement validé : le budget est mis à jour.' : 'Mouvement rejeté.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.droits;
    if (!d.peutLire(CodeTable.mouvement)) return AccesRefuse(th: th, table: 'Réaménagements et Transferts');
    final lignes = _lignes();
    final enAttente = lignes.where((m) => m.enAttente).fold<double>(0, (a, m) => a + m.montant);
    final valide = lignes.where((m) => m.valide).fold<double>(0, (a, m) => a + m.montant);

    return PageListe(
      th: th,
      titre: 'Réaménagements et transferts',
      sousTitre: 'Exercice ${app.exercice.annee} · validés ${fmtMontant(valide)} ${app.depot.parametres.devise} · en attente ${fmtMontant(enAttente)} ${app.depot.parametres.devise}',
      bandeau: app.exercice.enExecution
          ? null
          : Bandeau('Les mouvements ne sont possibles que pendant l\'étape « ${Cycle.enExecution} ».',
              Icons.info_outline, th.warn),
      actions: [
        BoutonAction(
          th: th,
          texte: 'Situation (PDF)',
          icone: Icons.picture_as_pdf_outlined,
          onTap: () => ouvrirDocument(GenerateurDocuments(app.depot, app.utilisateur).situationMouvements(
              app.idExercice, [for (final s in d.structuresVisibles()) s.code])),
        ),
        BoutonAction(
          th: th,
          principal: true,
          texte: 'Nouvelle demande',
          icone: Icons.add,
          onTap: d.peutEditer(CodeTable.mouvement) && app.exercice.enExecution ? _nouveau : null,
        ),
      ],
      filtres: [
        ChampRecherche(onChanged: (v) => setState(() => _recherche = v)),
        FiltreChoix(
          th: th,
          label: 'Type',
          valeur: _type,
          options: [for (final t in TypeMouvement.tous) MapEntry(t, t)],
          onChanged: (v) => setState(() => _type = v),
          largeur: 170,
        ),
        FiltreChoix(
          th: th,
          label: 'Statut',
          valeur: _statut,
          options: const [
            MapEntry(StatutMouvement.enAttente, StatutMouvement.enAttente),
            MapEntry(StatutMouvement.valide, StatutMouvement.valide),
            MapEntry(StatutMouvement.rejete, StatutMouvement.rejete),
          ],
          onChanged: (v) => setState(() => _statut = v),
          largeur: 160,
        ),
      ],
      grille: GrilleDonnees<Mouvement>(
        th: th,
        lignes: lignes,
        messageVide: 'Aucun mouvement pour ces filtres.',
        colonnes: [
          Colonne('N°', 80, (m) => m.id, tri: (m) => m.id),
          Colonne('Type', 110, (m) => m.type, tri: (m) => m.type),
          Colonne('Date', 85, (m) => fmtDate(m.dateDemande), tri: (m) => m.dateDemande ?? DateTime(2000)),
          Colonne('Source', 220, (m) => _libelleLigne(m.ligneSource)),
          Colonne('Cible', 220, (m) => _libelleLigne(m.ligneCible)),
          Colonne('Montant', 95, (m) => fmtMontant(m.montant), droite: true, tri: (m) => m.montant),
          Colonne('Motif', 220, (m) => m.motif),
          Colonne('Statut', 110, (m) => m.statut,
              tri: (m) => m.statut, cellule: (c, m) => PuceStatut(m.statut, th)),
          Colonne('Contrôle', 90, (m) => m.structureCoherente ? 'OK' : 'ERREUR STRUCTURE',
              cellule: (c, m) => Puce(m.structureCoherente ? 'OK' : 'ERREUR', m.structureCoherente ? th.pos : th.bad)),
          Colonne('Actions', 130, (m) => '', cellule: (c, m) {
            return Row(mainAxisSize: MainAxisSize.min, children: [
              IconeAction(
                icone: Icons.print_outlined,
                aide: 'Imprimer la fiche à signer',
                couleur: th.primary,
                onTap: () => ouvrirDocument(GenerateurDocuments(app.depot, app.utilisateur).ficheMouvement(m)),
              ),
              if (m.enAttente && d.peutValiderMouvement) ...[
                IconeAction(
                    icone: Icons.check_circle_outline,
                    aide: 'Valider',
                    couleur: th.pos,
                    onTap: () => _decider(m, true)),
                IconeAction(
                    icone: Icons.cancel_outlined,
                    aide: 'Rejeter',
                    couleur: th.bad,
                    onTap: () => _decider(m, false)),
              ],
            ]);
          }),
        ],
      ),
    );
  }
}
