// Le "dépôt" : l'endroit où vivent toutes les données en mémoire.
//
// POINT D'ENTRÉE POUR LA FUTURE BASE DE DONNÉES :
// aujourd'hui les listes sont remplies depuis les CSV (voir chargeur.dart).
// Plus tard, on gardera cette classe mais on remplira les listes depuis une API,
// et les méthodes `ajouter...` enverront aussi les changements au serveur.
// Les écrans et les règles métier n'auront pas besoin de changer.

import '../domain/entites.dart';
import 'parametres.dart';

class DepotDonnees {
  final List<Utilisateur> utilisateurs;
  final List<Structure> structures;
  final List<TableMeta> tables;
  final List<Permission> permissions;
  final List<Exercice> exercices;
  final List<LigneParam> nomenclature;
  final List<LigneBudget> budgets;
  final List<Mouvement> mouvements;
  final List<Engagement> engagements;
  final List<Operation> operations;
  final Parametres parametres;
  final Listes listes;

  DepotDonnees({
    required this.utilisateurs,
    required this.structures,
    required this.tables,
    required this.permissions,
    required this.exercices,
    required this.nomenclature,
    required this.budgets,
    required this.mouvements,
    required this.engagements,
    required this.operations,
    Parametres? parametres,
    Listes? listes,
  })  : parametres = parametres ?? Parametres(),
        listes = listes ?? Listes();

  // ----------------------------------------------------------- recherches

  Utilisateur? utilisateur(String id) => _premier(utilisateurs, (u) => u.id == id);
  Structure? structure(String code) => _premier(structures, (s) => s.code == code);
  Exercice? exercice(String id) => _premier(exercices, (e) => e.id == id);
  LigneParam? ligneParam(String id) => _premier(nomenclature, (p) => p.id == id);
  LigneBudget? ligneBudget(String id) => _premier(budgets, (b) => b.id == id);
  Engagement? engagement(String numero) => _premier(engagements, (e) => e.numero == numero);
  TableMeta? tableParCode(String code) => _premier(tables, (t) => t.code == code);

  String nomStructure(String code) => structure(code)?.nom ?? code;
  String nomUtilisateur(String id) => utilisateur(id)?.nom ?? id;

  /// Intitulé de la ligne budgétaire (celui de la nomenclature).
  String intituleLigne(String idLigneBud) {
    final b = ligneBudget(idLigneBud);
    if (b == null) return idLigneBud;
    return ligneParam(b.idLigneParam)?.intitule ?? b.idLigneParam;
  }

  List<LigneParam> nomenclatureDe(String idExercice) =>
      nomenclature.where((p) => p.idExercice == idExercice).toList();

  List<LigneBudget> budgetsDe(String idExercice) =>
      budgets.where((b) => b.idExercice == idExercice).toList();

  // ------------------------------------------------------ numérotation

  /// Prochain numéro libre : prefixe + numéro sur `largeur` chiffres (ex: MVT-007).
  String prochainId(String prefixe, Iterable<String> existants, {int largeur = 3}) {
    var max = 0;
    for (final e in existants) {
      if (!e.startsWith(prefixe)) continue;
      final n = int.tryParse(e.substring(prefixe.length)) ?? 0;
      if (n > max) max = n;
    }
    return '$prefixe${(max + 1).toString().padLeft(largeur, '0')}';
  }

  String prochainIdMouvement() => prochainId('MVT-', mouvements.map((m) => m.id));
  String prochainIdOperation() => prochainId('OP-', operations.map((o) => o.id));
  String prochainIdParam() => prochainId('PRM-L', nomenclature.map((p) => p.id));

  String prochainNumeroEngagement(Exercice ex) => prochainId(
        'FE-${ex.annee}-',
        engagements.map((e) => e.numero),
      );

  /// Ex : LB-26-AW16-03  (année sur 2 chiffres, code structure sans tiret, numéro).
  String prochainIdLigneBudget(Exercice ex, String codeStructure) {
    final yy = (ex.annee % 100).toString().padLeft(2, '0');
    final prefixe = 'LB-$yy-${codeStructure.replaceAll('-', '')}-';
    return prochainId(prefixe, budgets.map((b) => b.id), largeur: 2);
  }

  // ------------------------------------------------------ ajout / suppression

  void ajouterMouvement(Mouvement m) => mouvements.add(m);
  void ajouterEngagement(Engagement e) => engagements.add(e);
  void ajouterOperation(Operation o) => operations.add(o);
  void ajouterLigneBudget(LigneBudget b) => budgets.add(b);
  void ajouterLigneParam(LigneParam p) => nomenclature.add(p);
}

T? _premier<T>(Iterable<T> l, bool Function(T) test) {
  for (final e in l) {
    if (test(e)) return e;
  }
  return null;
}
