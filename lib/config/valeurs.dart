// Toutes les listes de valeurs et les "mots" du métier, au même endroit.
// Ces textes sont EXACTEMENT ceux de ton fichier Excel (listes déroulantes).
// Si une valeur change dans le métier, on la change ici et nulle part ailleurs.

/// Rôles applicatifs globaux.
class Roles {
  static const superAdmin = 'Super admin';
  static const admin = 'Admin';
  static const utilisateur = 'Utilisateur';
  static const tous = [superAdmin, admin, utilisateur];
}

/// Étapes du cycle d'un exercice, dans l'ordre.
class Cycle {
  static const parametrage = 'Paramétrage';
  static const preparation = 'Préparation N-1';
  static const arbitrage = 'Arbitrage';
  static const validationDG = 'Validation DG';
  static const negociation = 'Négociation Tutelle';
  static const enExecution = 'En exécution';
  static const cloture = 'Clôturé';
  static const etapes = [
    parametrage, preparation, arbitrage, validationDG, negociation, enExecution, cloture
  ];
}

class TypeStructure {
  static const dg = 'Direction Générale';
  static const agence = 'Agence Wilaya';
}

/// Périmètre d'une ligne budgétaire ou d'une table.
class Perimetre {
  static const dgEtAgences = 'DG & Agences';
  static const dgSeule = 'DG Uniquement';
  static const agencesSeules = 'Agences Uniquement';
  static const tous = [dgEtAgences, dgSeule, agencesSeules];
}

class Niveau {
  static const budget = 'Budget';
  static const chapitre = 'Chapitre';
  static const rubrique = 'Rubrique';
  static const article = 'Article';
  static const sousArticle = 'Sous-Article';
  static const tous = [budget, chapitre, rubrique, article, sousArticle];

  /// Profondeur dans l'arbre : Budget = 0 ... Sous-Article = 4.
  static int profondeur(String n) => tous.indexOf(n).clamp(0, 4);
}

class ModeSuivi {
  static const mensuel = 'Mensuel';
  static const annuel = 'Annuel';
}

class StatutN1N {
  static const reconduit = 'Reconduit';
  static const modifie = 'Modifié';
  static const nouveau = 'Nouveau';
  static const supprime = 'Supprimé';
  static const tous = [reconduit, modifie, nouveau, supprime];
}

class TypeMouvement {
  static const reamenagement = 'Réaménagement';
  static const transfert = 'Transfert';
  static const tous = [reamenagement, transfert];
}

class StatutMouvement {
  static const enAttente = 'En attente';
  static const valide = 'Validé';
  static const rejete = 'Rejeté';
}

class StatutVisa {
  static const enAttente = 'En attente visa';
  static const vise = 'Visé';
  static const rejete = 'Rejeté';
  static const solde = 'Soldé';
  static const tous = [enAttente, vise, rejete, solde];
}

class StatutOperation {
  static const enCours = 'En cours';
  static const comptabilise = 'Comptabilisé';
  static const annule = 'Annulé';
  static const tous = [enCours, comptabilise, annule];
}

class Droit {
  static const editeur = 'Editeur';
  static const lecteur = 'Lecteur';
  static const tous = [editeur, lecteur];
}

/// Nature d'un budget : une DÉPENSE se consomme, une RECETTE (ex : recouvrement) se réalise.
/// On n'additionne jamais des dépenses et des recettes.
class Nature {
  static const depense = 'Dépense';
  static const recette = 'Recette';
  static const toutes = [depense, recette];
}

/// Résultat du contrôle d'une ligne budgétaire.
class Alerte {
  static const ok = 'OK';
  static const seuil = 'SEUIL';
  static const surEngage = 'SUR-ENGAGÉ';
  static const depassement = 'DÉPASSEMENT';

  /// Pour les recettes : le réalisé est en retard sur l'objectif.
  static const sousObjectif = 'SOUS OBJECTIF';
}

/// Codes des tables (colonne Code_Table de ton Excel).
class CodeTable {
  static const engagement = 'OPS_ENGAGEMENT';
  static const execExploitation = 'EXEC_BUD_EXPLOITATION';
  static const execFinancement = 'EXEC_BUD_FINANCEMENT';
  static const execRecouvrement = 'EXEC_BUD_RECOUVREMENT';
  static const execAccompagnement = 'EXEC_BUD_ACCOMPAGNEMENT';
  static const mouvement = 'MVT_REAMENAG_TRANSFERT';
  static const budget = 'BUDGET_STRUCTURE_SUIVI';

  /// Tables d'exécution (une opération est rattachée à l'une d'elles).
  static const execution = [
    execExploitation, execFinancement, execRecouvrement, execAccompagnement
  ];
}

const List<String> kMois = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
  'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
];

/// "Mars" -> 3 ; inconnu -> 0
int numeroMois(String nom) => kMois.indexOf(nom) + 1;
