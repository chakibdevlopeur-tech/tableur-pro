// Page « Budget » : le budget de chaque structure par ligne (feuille Budget_Structure).
// Montre les montants saisis (demande, notifié) et les montants calculés
// (réaménagements, engagé, consommé, disponible, alerte).

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../core/impression.dart';
import '../../documents/modeles.dart';
import '../../domain/calculateur.dart';
import '../../state/app_state.dart';
import '../widgets/composants.dart';
import '../widgets/formulaire.dart';
import '../widgets/grille_donnees.dart';

class PageBudget extends StatefulWidget {
  final AppState app;
  const PageBudget({super.key, required this.app});

  @override
  State<PageBudget> createState() => _PageBudgetState();
}

class _PageBudgetState extends State<PageBudget> {
  String _structure = '';
  String _alerte = '';
  String _recherche = '';

  AppState get app => widget.app;

  List<SituationLigne> _lignes() {
    final q = _recherche.toLowerCase();
    return app.situationsVisibles(codeStructure: _structure.isEmpty ? null : _structure).where((s) {
      if (_alerte.isNotEmpty && s.alerte != _alerte) return false;
      if (q.isEmpty) return true;
      return s.intitule.toLowerCase().contains(q) ||
          s.codeLigne.toLowerCase().contains(q) ||
          s.ligne.id.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        final c = a.ligne.codeStructure.compareTo(b.ligne.codeStructure);
        return c != 0 ? c : a.codeLigne.compareTo(b.codeLigne);
      });
  }

  bool get _peutSaisir => app.droits.peutEditer(CodeTable.budget) && !app.exercice.cloture;

  Future<void> _nouvelle() async {
    final ex = app.exercice;
    final d = app.droits;
    final structures = d.structuresVisibles();
    final ok = await afficherFormulaire(
      context,
      titre: 'Nouvelle ligne de budget — ${ex.annee}',
      intro: 'Une structure ne peut avoir qu\'une seule ligne par poste de la nomenclature.',
      champs: [
        ChampChoix(
          cle: 'structure',
          label: 'Structure',
          obligatoire: true,
          options: (_) => [for (final s in structures) Option(s.code, '${s.code} — ${s.nom}')],
        ),
        ChampChoix(
          cle: 'ligne',
          label: 'Ligne de la nomenclature (imputable)',
          obligatoire: true,
          options: (v) {
            final st = app.depot.structure(v['structure'] ?? '');
            if (st == null) return const [];
            final deja = app.depot
                .budgetsDe(ex.id)
                .where((b) => b.codeStructure == st.code)
                .map((b) => b.idLigneParam)
                .toSet();
            return [
              for (final p in app.depot.nomenclatureDe(ex.id))
                if (p.estImputable && app.service.perimetreCompatible(p, st) && !deja.contains(p.id))
                  Option(p.id, '${p.code} — ${p.intitule}'),
            ];
          },
        ),
        const ChampNombre(cle: 'realise', label: 'Réalisé N-1'),
        const ChampNombre(cle: 'demande', label: 'Demande de la structure'),
        if (d.peutAdministrer) const ChampNombre(cle: 'notifie', label: 'Budget notifié'),
      ],
      enregistrer: (v) => app.service.creerLigneBudget(
        idExercice: ex.id,
        codeStructure: v['structure']!,
        idLigneParam: v['ligne']!,
        demande: parseNumberText(v['demande'] ?? '') ?? 0,
        realiseN1: parseNumberText(v['realise'] ?? '') ?? 0,
        notifie: parseNumberText(v['notifie'] ?? '') ?? 0,
        u: app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Ligne de budget créée.');
    }
  }

  Future<void> _modifier(SituationLigne s) async {
    final b = s.ligne;
    final d = app.droits;
    final ok = await afficherFormulaire(
      context,
      titre: 'Modifier — ${s.intitule}',
      intro: '${b.id} · ${b.codeStructure}',
      champs: [
        ChampNombre(cle: 'realise', label: 'Réalisé N-1', initial: numTexte(b.realiseN1)),
        ChampNombre(cle: 'demande', label: 'Demande de la structure', initial: numTexte(b.demande)),
        ChampNombre(
          cle: 'notifie',
          label: 'Budget notifié',
          initial: numTexte(b.notifie),
          lectureSeule: !d.peutAdministrer,
          aide: d.peutAdministrer ? null : 'Réservé au Département Budget',
        ),
      ],
      enregistrer: (v) => app.service.modifierLigneBudget(
        b,
        demande: parseNumberText(v['demande'] ?? '') ?? 0,
        notifie: parseNumberText(v['notifie'] ?? '') ?? 0,
        realiseN1: parseNumberText(v['realise'] ?? '') ?? 0,
        u: app.utilisateur,
      ),
    );
    if (ok) {
      app.notifierChangement();
      if (mounted) afficherMessage(context, 'Ligne modifiée.');
    }
  }

  void _detail(SituationLigne s) {
    final th = app.th;
    Widget ligne(String l, String v, {Color? c, bool gras = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(l, style: TextStyle(color: th.ink2))),
            Text(v, style: TextStyle(fontWeight: gras ? FontWeight.w800 : FontWeight.w600, color: c ?? th.ink)),
          ]),
        );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.intitule),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ligne('Structure', '${s.ligne.codeStructure} — ${app.depot.nomStructure(s.ligne.codeStructure)}'),
            ligne('Code de la ligne', s.codeLigne),
            const Divider(),
            ligne('Demande de la structure', fmtMontant(s.ligne.demande)),
            ligne('Budget notifié', fmtMontant(s.notifie)),
            ligne('Réaménagements validés', fmtMontant(s.reamenag)),
            ligne('Transferts validés', fmtMontant(s.transfert)),
            ligne('Budget actuel', fmtMontant(s.actuel), gras: true),
            const Divider(),
            ligne('Engagé (fiches visées)', '${fmtMontant(s.engage)}  (${fmtPct(s.tauxEngage)})'),
            ligne('Consommé', '${fmtMontant(s.consomme)}  (${fmtPct(s.tauxConso)})'),
            ligne('Disponible pour engagement', fmtMontant(s.dispoEngagement),
                c: s.dispoEngagement < 0 ? th.bad : null),
            ligne('Reste à consommer', fmtMontant(s.reste), c: s.reste < 0 ? th.bad : null),
            const SizedBox(height: 8),
            Row(children: [
              Text('Contrôle : ', style: TextStyle(color: th.ink2)),
              PuceStatut(s.alerte, th),
            ]),
          ]),
        ),
        actions: [
          if (_peutSaisir)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _modifier(s);
              },
              child: const Text('Modifier'),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fermer')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final lignes = _lignes();
    final t = app.calc.totaux(lignes);
    final colonnes = <Colonne<SituationLigne>>[
      Colonne('Structure', 70, (s) => s.ligne.codeStructure, tri: (s) => s.ligne.codeStructure),
      Colonne('Code', 90, (s) => s.codeLigne, tri: (s) => s.codeLigne),
      Colonne('Ligne budgétaire', 230, (s) => s.intitule, tri: (s) => s.intitule),
      Colonne('Demande', 90, (s) => fmtMontant(s.ligne.demande), droite: true, tri: (s) => s.ligne.demande),
      Colonne('Notifié', 90, (s) => fmtMontant(s.notifie), droite: true, tri: (s) => s.notifie),
      Colonne('Réaménag.', 85, (s) => fmtMontant(s.reamenag), droite: true, tri: (s) => s.reamenag),
      Colonne('Transferts', 85, (s) => fmtMontant(s.transfert), droite: true, tri: (s) => s.transfert),
      Colonne('Budget actuel', 100, (s) => fmtMontant(s.actuel), droite: true, tri: (s) => s.actuel),
      Colonne('Engagé', 90, (s) => fmtMontant(s.engage), droite: true, tri: (s) => s.engage),
      Colonne('Consommé', 90, (s) => fmtMontant(s.consomme), droite: true, tri: (s) => s.consomme),
      Colonne('Dispo. engag.', 95, (s) => fmtMontant(s.dispoEngagement), droite: true, tri: (s) => s.dispoEngagement),
      Colonne('Reste', 90, (s) => fmtMontant(s.reste), droite: true, tri: (s) => s.reste),
      Colonne('Taux', 70, (s) => fmtPct(s.tauxConso, dec: 0), droite: true, tri: (s) => s.tauxConso),
      Colonne('Contrôle', 120, (s) => s.alerte,
          tri: (s) => s.alerte, cellule: (c, s) => PuceStatut(s.alerte, th)),
    ];
    final totaux = [
      '', '', 'TOTAL (${t.lignes} lignes)', fmtMontant(t.demande), fmtMontant(t.notifie),
      fmtMontant(t.reamenag), fmtMontant(t.transfert), fmtMontant(t.actuel), fmtMontant(t.engage),
      fmtMontant(t.consomme), fmtMontant(t.dispoEngagement), fmtMontant(t.reste),
      fmtPct(t.tauxConso, dec: 0), '',
    ];
    final structures = app.droits.structuresVisibles();
    return PageListe(
      th: th,
      titre: 'Budget par structure',
      sousTitre: 'Exercice ${app.exercice.annee} · ${app.exercice.statutCycle} · montants en DA',
      bandeau: app.exercice.cloture
          ? Bandeau('Exercice clôturé : consultation seule.', Icons.lock_outline, th.warn)
          : null,
      actions: [
        BoutonAction(
          th: th,
          texte: 'Situation (PDF)',
          icone: Icons.picture_as_pdf_outlined,
          onTap: () => ouvrirDocument(GenerateurDocuments(app.depot, app.utilisateur).situationBudgetaire(
              app.idExercice,
              (_structure.isEmpty ? structures.map((s) => s.code).toList() : [_structure]))),
        ),
        BoutonAction(
          th: th,
          principal: true,
          texte: 'Nouvelle ligne',
          icone: Icons.add,
          onTap: _peutSaisir ? _nouvelle : null,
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
          label: 'Contrôle',
          valeur: _alerte,
          options: const [
            MapEntry(Alerte.ok, 'OK'),
            MapEntry(Alerte.seuil, 'Seuil atteint'),
            MapEntry(Alerte.surEngage, 'Sur-engagé'),
            MapEntry(Alerte.depassement, 'Dépassement'),
          ],
          onChanged: (v) => setState(() => _alerte = v),
          largeur: 170,
        ),
      ],
      grille: GrilleDonnees<SituationLigne>(
        th: th,
        colonnes: colonnes,
        lignes: lignes,
        totaux: totaux,
        onTap: _detail,
        messageVide: 'Aucune ligne de budget pour ces filtres.',
      ),
    );
  }
}

