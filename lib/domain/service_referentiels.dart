// Règles de gestion des RÉFÉRENTIELS : structures, utilisateurs, permissions, listes libres
// et paramètres. Comme ServiceBudget, chaque méthode renvoie la liste des erreurs
// (liste vide = succès) et vérifie les droits : seul le Département Budget peut modifier.

import '../config/valeurs.dart';
import '../data/depot.dart';
import '../data/parametres.dart';
import 'droits.dart';
import 'entites.dart';
import 'service_budget.dart' show Erreurs;

class ServiceReferentiels {
  final DepotDonnees depot;
  ServiceReferentiels(this.depot);

  Erreurs _refus(Utilisateur u) =>
      Droits(depot, u).peutAdministrer ? [] : ['Réservé au Département Budget.'];

  // ------------------------------------------------------------- structures

  Erreurs creerStructure(Structure s, Utilisateur u) {
    final err = [..._refus(u), ..._verifierStructure(s)];
    if (depot.structure(s.code) != null) err.add('Le code « ${s.code} » existe déjà.');
    if (err.isNotEmpty) return err;
    depot.structures.add(s);
    return [];
  }

  Erreurs modifierStructure(Structure s, Utilisateur u) {
    final err = [..._refus(u), ..._verifierStructure(s)];
    return err;
  }

  List<String> _verifierStructure(Structure s) => [
        if (s.code.trim().isEmpty) 'Le code est obligatoire.',
        if (s.nom.trim().isEmpty) 'Le nom est obligatoire.',
      ];

  // ----------------------------------------------------------- utilisateurs

  Erreurs creerUtilisateur({
    required String matricule,
    required String nom,
    required String email,
    required String role,
    required String codeStructure,
    required String departement,
    required Utilisateur u,
  }) {
    final err = [..._refus(u)];
    if (nom.trim().isEmpty) err.add('Le nom est obligatoire.');
    if (!Roles.tous.contains(role)) err.add('Rôle inconnu.');
    final st = depot.structure(codeStructure);
    if (st == null) err.add('Choisis une structure.');
    if (role == Roles.superAdmin && !Droits(depot, u).estSuperAdmin) {
      err.add('Seul un Super admin peut créer un Super admin.');
    }
    if (err.isNotEmpty) return err;
    depot.utilisateurs.add(Utilisateur(
      id: depot.prochainId('USR-', depot.utilisateurs.map((x) => x.id)),
      matricule: matricule.trim(),
      nom: nom.trim(),
      email: email.trim(),
      role: role,
      typeStructure: st!.type,
      codeStructure: codeStructure,
      departement: departement,
      statut: 'Actif',
    ));
    return [];
  }

  Erreurs modifierUtilisateur(
    Utilisateur cible, {
    required String nom,
    required String email,
    required String role,
    required String departement,
    required String statut,
    required Utilisateur u,
  }) {
    final err = [..._refus(u)];
    if (nom.trim().isEmpty) err.add('Le nom est obligatoire.');
    if (!Roles.tous.contains(role)) err.add('Rôle inconnu.');
    if ((role == Roles.superAdmin || cible.role == Roles.superAdmin) && !Droits(depot, u).estSuperAdmin) {
      err.add('Seul un Super admin peut gérer un Super admin.');
    }
    if (cible.id == u.id && statut != 'Actif') err.add('Tu ne peux pas te désactiver toi-même.');
    if (err.isNotEmpty) return err;
    cible
      ..nom = nom.trim()
      ..email = email.trim()
      ..role = role
      ..departement = departement
      ..statut = statut;
    return [];
  }

  // ------------------------------------------------------------ permissions

  Erreurs creerPermission({
    required String idUtilisateur,
    required String idTable,
    required String droit,
    required bool peutValider,
    required bool peutViser,
    required Utilisateur u,
  }) {
    final err = [..._refus(u)];
    if (depot.utilisateur(idUtilisateur) == null) err.add('Choisis un utilisateur.');
    if (!depot.tables.any((t) => t.id == idTable)) err.add('Choisis une table.');
    if (!Droit.tous.contains(droit)) err.add('Choisis un droit.');
    if (depot.permissions.any((p) => p.idUtilisateur == idUtilisateur && p.idTable == idTable)) {
      err.add('Cet utilisateur a déjà une permission sur cette table : modifie-la.');
    }
    if (err.isNotEmpty) return err;
    depot.permissions.add(Permission(
      id: depot.prochainId('PRM-', depot.permissions.map((p) => p.id)),
      idUtilisateur: idUtilisateur,
      idTable: idTable,
      droit: droit,
      peutValiderMouvement: peutValider,
      peutViserEngagement: peutViser,
    ));
    return [];
  }

  Erreurs supprimerPermission(Permission p, Utilisateur u) {
    final err = _refus(u);
    if (err.isNotEmpty) return err;
    depot.permissions.remove(p);
    return [];
  }

  // ------------------------------------------------------------ listes libres

  Erreurs ajouterValeurListe(String liste, String valeur, Utilisateur u) {
    final err = [..._refus(u)];
    final v = valeur.trim();
    if (v.isEmpty) err.add('La valeur est obligatoire.');
    if (depot.listes.de(liste, seulementActives: false).any((x) => x.toLowerCase() == v.toLowerCase())) {
      err.add('« $v » existe déjà dans cette liste.');
    }
    if (err.isNotEmpty) return err;
    final ordre = depot.listes.valeurs.where((x) => x.liste == liste).length + 1;
    depot.listes.valeurs.add(ValeurListe(liste, v, ordre, true));
    return [];
  }

  /// Renomme une valeur et/ou l'active / la désactive. Le renommage est répercuté sur les
  /// données qui utilisent la valeur (structures, utilisateurs, nomenclature).
  Erreurs modifierValeurListe(ValeurListe v, {required String valeur, required bool actif, required Utilisateur u}) {
    final err = [..._refus(u)];
    final nouvelle = valeur.trim();
    if (nouvelle.isEmpty) err.add('La valeur est obligatoire.');
    if (nouvelle != v.valeur &&
        depot.listes.valeurs.any((x) => x != v && x.liste == v.liste && x.valeur.toLowerCase() == nouvelle.toLowerCase())) {
      err.add('« $nouvelle » existe déjà dans cette liste.');
    }
    if (err.isNotEmpty) return err;
    final ancienne = v.valeur;
    if (nouvelle != ancienne) {
      switch (v.liste) {
        case NomListe.zoneRegion:
          for (final s in depot.structures) {
            if (s.zone == ancienne) s.zone = nouvelle;
          }
        case NomListe.departement:
          for (final x in depot.utilisateurs) {
            if (x.departement == ancienne) x.departement = nouvelle;
          }
        case NomListe.uniteQuantite:
          for (final p in depot.nomenclature) {
            if (p.uniteQuantite == ancienne) p.uniteQuantite = nouvelle;
          }
      }
      v.valeur = nouvelle;
    }
    v.actif = actif;
    return [];
  }

  // -------------------------------------------------------------- paramètres

  Erreurs modifierParametre(Parametre p, String valeur, Utilisateur u) {
    final err = [..._refus(u)];
    final v = valeur.trim();
    if (v.isEmpty) err.add('La valeur ne peut pas être vide.');
    if (p.cle == Cle.seuilAlerteDefaut || p.cle == Cle.seuilRecette) {
      final n = double.tryParse(v.replaceAll(',', '.'));
      if (n == null || n <= 0 || n > 1) err.add('Saisis un nombre entre 0 et 1 (ex : 0.85 pour 85 %).');
    }
    if (p.cle == Cle.rolesGlobaux && !v.split('|').map((e) => e.trim()).contains(Roles.superAdmin)) {
      err.add('« ${Roles.superAdmin} » doit rester dans les rôles globaux.');
    }
    if (err.isNotEmpty) return err;
    final nombre = double.tryParse(v.replaceAll(',', '.'));
    p.valeur = nombre != null ? v.replaceAll(',', '.') : v; // décimales avec un point
    return [];
  }
}
