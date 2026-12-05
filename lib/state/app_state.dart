// L'état de l'application : qui est connecté, quel exercice est affiché, quel thème.
// Les écrans lisent cet objet et appellent `notifierChangement()` après toute modification
// de données pour que l'affichage se mette à jour.

import 'package:flutter/material.dart';

import '../data/depot.dart';
import '../domain/calculateur.dart';
import '../domain/droits.dart';
import '../config/valeurs.dart';
import '../domain/entites.dart';
import '../domain/service_budget.dart';
import '../domain/service_referentiels.dart';
import '../ui/dashboard/dash_theme.dart';

/// Les grandes pages de l'application (ordre du menu).
enum PageId { tableauDeBord, budget, mouvements, engagements, execution, documents, parametrage }

class AppState extends ChangeNotifier {
  final DepotDonnees depot;
  late final ServiceBudget service = ServiceBudget(depot);
  late final ServiceReferentiels referentiels = ServiceReferentiels(depot);

  Utilisateur utilisateur;
  String idExercice;
  PageId page = PageId.tableauDeBord;
  bool nuit = true;
  String accent = 'indigo';

  /// Change quand on clique sur « Animer » : relance les animations du tableau de bord.
  int animation = 0;

  AppState(this.depot)
      : utilisateur = depot.utilisateur('USR-002') ?? depot.utilisateurs.first,
        idExercice = (depot.exercices.where((e) => e.enExecution).isNotEmpty
                ? depot.exercices.firstWhere((e) => e.enExecution)
                : depot.exercices.first)
            .id;

  Droits get droits => Droits(depot, utilisateur);
  Calculateur get calc => Calculateur(depot);
  Exercice get exercice => depot.exercice(idExercice)!;
  DashTheme get th => DashTheme.of(nuit, accent);

  /// Situations (calculs) de l'exercice courant, limitées aux structures visibles.
  List<SituationLigne> situationsVisibles({String? codeStructure}) {
    final d = droits;
    return calc
        .situations(idExercice)
        .values
        .where((s) => d.voitStructure(s.ligne.codeStructure))
        .where((s) => codeStructure == null || s.ligne.codeStructure == codeStructure)
        .toList();
  }

  /// Les budgets de l'exercice (Fonctionnement, Équipement, Formation JP...) : ce sont les
  /// lignes de la nomenclature de niveau « Budget ». Rien n'est écrit en dur : si tu ajoutes
  /// un budget dans la nomenclature, il apparaît ici.
  List<LigneParam> budgets() => depot
      .nomenclatureDe(idExercice)
      .where((p) => p.niveau == Niveau.budget)
      .toList()
    ..sort((a, b) => a.codeBudget.compareTo(b.codeBudget));

  /// Liste « code -> libellé » prête pour un filtre déroulant.
  List<MapEntry<String, String>> optionsBudgets() =>
      [for (final b in budgets()) MapEntry(b.codeBudget, b.intitule)];

  void allerA(PageId p) {
    page = p;
    notifyListeners();
  }

  void changerUtilisateur(String id) {
    final u = depot.utilisateur(id);
    if (u == null) return;
    utilisateur = u;
    notifyListeners();
  }

  void changerExercice(String id) {
    idExercice = id;
    notifyListeners();
  }

  void basculerNuit() {
    nuit = !nuit;
    notifyListeners();
  }

  void changerAccent(String a) {
    accent = a;
    notifyListeners();
  }

  void rejouerAnimations() {
    animation++;
    notifyListeners();
  }

  /// À appeler après toute modification des données.
  void notifierChangement() => notifyListeners();
}
