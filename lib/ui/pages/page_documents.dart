// Page « Situations et documents » : génère les états à imprimer / signer.
// Les fiches individuelles (engagement, mouvement) s'impriment depuis leurs pages respectives.

import 'package:flutter/material.dart';

import '../../core/impression.dart';
import '../../documents/modeles.dart';
import '../../state/app_state.dart';
import '../widgets/composants.dart';

class PageDocuments extends StatefulWidget {
  final AppState app;
  const PageDocuments({super.key, required this.app});

  @override
  State<PageDocuments> createState() => _PageDocumentsState();
}

class _PageDocumentsState extends State<PageDocuments> {
  String _structure = '';
  String _budget = ''; // '' = tous les budgets // '' = toutes les structures visibles

  AppState get app => widget.app;

  @override
  Widget build(BuildContext context) {
    final th = app.th;
    final d = app.droits;
    final structures = d.structuresVisibles();
    final codes = _structure.isEmpty ? [for (final s in structures) s.code] : [_structure];
    final gen = GenerateurDocuments(app.depot, app.utilisateur);
    final id = app.idExercice;

    Widget carte(IconData icone, String titre, String texte, String bouton, VoidCallback? onTap) {
      return SizedBox(
        width: 340,
        child: Carte(
          th: th,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: th.primary.withAlpha(36),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icone, color: th.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(titre, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: th.ink)),
              ),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 54,
              child: Text(texte, style: TextStyle(fontSize: 12, color: th.ink2, height: 1.35)),
            ),
            const SizedBox(height: 8),
            BoutonAction(th: th, principal: true, texte: bouton, icone: Icons.picture_as_pdf_outlined, onTap: onTap),
          ]),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EnteteDePage(
            th: th,
            titre: 'Situations et documents',
            sousTitre: 'Exercice ${app.exercice.annee} · états à imprimer ou à enregistrer en PDF, avec cases de signature',
          ),
          FiltreChoix(
            th: th,
            label: 'Structure',
            valeur: _structure,
            options: [for (final s in structures) MapEntry(s.code, '${s.code} — ${s.nom}')],
            onChanged: (v) => setState(() => _structure = v),
            largeur: 280,
          ),
          const SizedBox(height: 8),
          FiltreChoix(
            th: th,
            label: 'Budget',
            valeur: _budget,
            options: app.optionsBudgets(),
            onChanged: (v) => setState(() => _budget = v),
            largeur: 280,
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 14, runSpacing: 14, children: [
            carte(
              Icons.account_balance_outlined,
              'Situation budgétaire',
              'Notifié, budget actuel, engagé, consommé, Nbr et contrôle, ligne par ligne. '
                  'Dépenses et recettes sont présentées séparément. Filtrable par budget.',
              'Ouvrir',
              () => ouvrirDocument(gen.situationBudgetaire(id, codes, codeBudget: _budget)),
            ),
            carte(
              Icons.calendar_view_month_outlined,
              'Situation mensuelle',
              'Consommation de janvier à décembre pour une structure. Choisis d\'abord une structure.',
              'Ouvrir',
              _structure.isEmpty ? null : () => ouvrirDocument(gen.situationMensuelle(id, _structure)),
            ),
            carte(
              Icons.swap_horiz,
              'Réaménagements et transferts',
              'Liste des mouvements de l\'exercice avec leur statut, les totaux validés et en attente.',
              'Ouvrir',
              () => ouvrirDocument(gen.situationMouvements(id, codes)),
            ),
            carte(
              Icons.assignment_turned_in_outlined,
              'Engagements',
              'Fiches d\'engagement, montants consommés, reste par fiche et statut du visa.',
              'Ouvrir',
              () => ouvrirDocument(gen.situationEngagements(id, codes)),
            ),
          ]),
          const SizedBox(height: 18),
          Bandeau(
            'Fiches à signer : ouvre la page Engagements ou Mouvements et clique sur l\'icône d\'impression de la ligne voulue.',
            Icons.info_outline,
            th.primary,
          ),
        ],
      ),
    );
  }
}
