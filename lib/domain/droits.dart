// Qui a le droit de faire quoi ? (feuilles Utilisateur + Permission de ton Excel)
//
//  - Super admin : tout, y compris la structure de la base (tables / colonnes).
//  - Admin (Département Budget) : lecture + édition de toutes les données.
//  - Utilisateur : uniquement ce que la feuille Permission lui accorde,
//    et uniquement pour SA structure.

import '../data/parametres.dart';
import '../config/valeurs.dart';
import '../data/depot.dart';
import 'entites.dart';

class Droits {
  final DepotDonnees depot;
  final Utilisateur utilisateur;
  Droits(this.depot, this.utilisateur);

  bool get estSuperAdmin => utilisateur.role == Roles.superAdmin;
  bool get estAdmin => utilisateur.role == Roles.admin;

  /// Super admin et Admin voient toutes les structures.
  bool get estGlobal => depot.parametres.liste(Cle.rolesGlobaux).contains(utilisateur.role);

  /// Peut modifier la nomenclature, les exercices, les structures, les utilisateurs.
  bool get peutAdministrer => estGlobal;

  /// Seul le Super admin peut changer la structure de la base de données.
  bool get peutModifierSchema => estSuperAdmin;

  bool voitStructure(String code) => estGlobal || code == utilisateur.codeStructure;

  /// Structures que l'utilisateur peut consulter.
  List<Structure> structuresVisibles() =>
      depot.structures.where((s) => voitStructure(s.code)).toList();

  Permission? _permission(String codeTable) {
    final t = depot.tableParCode(codeTable);
    if (t == null) return null;
    for (final p in depot.permissions) {
      if (p.idUtilisateur == utilisateur.id && p.idTable == t.id) return p;
    }
    return null;
  }

  /// La table est-elle utilisable pour cette structure ? (périmètre de la table)
  bool _perimetreOk(String codeTable, String codeStructure) {
    final t = depot.tableParCode(codeTable);
    if (t == null) return false;
    if (t.statut != 'Active') return false;
    final dg = depot.structure(codeStructure)?.estDG ?? false;
    if (t.perimetre == Perimetre.dgSeule) return dg;
    if (t.perimetre == Perimetre.agencesSeules) return !dg;
    return true;
  }

  bool peutLire(String codeTable) => estGlobal || _permission(codeTable) != null;

  bool peutEditer(String codeTable, {String? codeStructure}) {
    if (codeStructure != null) {
      if (!voitStructure(codeStructure)) return false;
      if (!_perimetreOk(codeTable, codeStructure)) return false;
    }
    if (estGlobal) return true;
    return _permission(codeTable)?.droit == Droit.editeur;
  }

  /// Peut éditer au moins une des tables d'exécution.
  bool peutEditerExecution({String? codeStructure}) =>
      CodeTable.execution.any((c) => peutEditer(c, codeStructure: codeStructure));

  bool get peutValiderMouvement =>
      estGlobal || (_permission(CodeTable.mouvement)?.peutValiderMouvement ?? false);

  bool get peutViserEngagement =>
      estGlobal || (_permission(CodeTable.engagement)?.peutViserEngagement ?? false);
}
