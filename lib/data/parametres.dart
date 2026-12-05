// Réglages de l'application (nom, devise, seuils, signatures...) et listes de valeurs libres.
// Tout est stocké comme DONNÉES (fichiers parametres.csv et listes.csv, puis base de données) :
// on les modifie dans l'écran Paramétrage, jamais dans le code.
// Les valeurs ci-dessous ne servent que de secours si une ligne manque dans les données.

import '../core/format.dart';

class Cle {
  static const nomApplication = 'nom_application';
  static const nomOrganisation = 'nom_organisation';
  static const devise = 'devise';
  static const seuilAlerteDefaut = 'seuil_alerte_defaut';
  static const seuilRecette = 'seuil_recette_prorata';
  static const rolesGlobaux = 'roles_globaux';
  static const signatureDemandeur = 'signature_demandeur';
  static const signatureBudget = 'signature_budget';
  static const signatureDirection = 'signature_direction';
}

const Map<String, String> _defauts = {
  Cle.nomApplication: 'Gestion Budgétaire',
  Cle.nomOrganisation: 'Organisation',
  Cle.devise: 'DA',
  Cle.seuilAlerteDefaut: '0.85',
  Cle.seuilRecette: '0.8',
  Cle.rolesGlobaux: 'Super admin|Admin',
  Cle.signatureDemandeur: 'Le demandeur',
  Cle.signatureBudget: 'Département Budget',
  Cle.signatureDirection: 'La Direction',
};

class Parametre {
  String cle, valeur, description;
  Parametre(this.cle, this.valeur, this.description);
}

class Parametres {
  final List<Parametre> lignes;
  Parametres([List<Parametre>? l]) : lignes = l ?? [];

  String texte(String cle) {
    for (final p in lignes) {
      if (p.cle == cle && p.valeur.trim().isNotEmpty) return p.valeur.trim();
    }
    return _defauts[cle] ?? '';
  }

  double nombre(String cle) => parseNumberText(texte(cle)) ?? 0;
  List<String> liste(String cle) => texte(cle).split('|').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  String get nomApplication => texte(Cle.nomApplication);
  String get nomOrganisation => texte(Cle.nomOrganisation);
  String get devise => texte(Cle.devise);

  /// Ajoute ou modifie un réglage.
  void definir(String cle, String valeur, {String description = ''}) {
    for (final p in lignes) {
      if (p.cle == cle) {
        p.valeur = valeur;
        return;
      }
    }
    lignes.add(Parametre(cle, valeur, description));
  }
}

/// Une valeur d'une liste déroulante libre (ex : une zone, un département, une unité).
class ValeurListe {
  String liste, valeur;
  int ordre;
  bool actif;
  ValeurListe(this.liste, this.valeur, this.ordre, this.actif);
}

/// Noms des listes libres.
class NomListe {
  static const zoneRegion = 'zone_region';
  static const departement = 'departement';
  static const uniteQuantite = 'unite_quantite';
  static const tous = {
    zoneRegion: 'Zones régionales',
    departement: 'Départements',
    uniteQuantite: 'Unités de quantité (Nbr)',
  };
}

class Listes {
  final List<ValeurListe> valeurs;
  Listes([List<ValeurListe>? v]) : valeurs = v ?? [];

  /// Valeurs d'une liste, dans l'ordre. Par défaut seulement les valeurs actives.
  List<String> de(String liste, {bool seulementActives = true}) {
    final l = valeurs.where((v) => v.liste == liste && (!seulementActives || v.actif)).toList()
      ..sort((a, b) => a.ordre.compareTo(b.ordre));
    return [for (final v in l) v.valeur];
  }
}
