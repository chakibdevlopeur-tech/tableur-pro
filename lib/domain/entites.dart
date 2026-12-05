// Les "objets" du métier : un par feuille de ton fichier Excel.
// Chaque classe = une table de la future base de données.
// Les champs sont modifiables (pas de "final") pour rester simples à manipuler.
// `depuisLigne` lit une ligne de fichier CSV ; les noms de colonnes sont ceux des CSV
// du dossier assets/donnees/.

import '../config/valeurs.dart';
import '../core/format.dart';

typedef Ligne = Map<String, String>;

String _s(Ligne r, String k) => (r[k] ?? '').trim();
double _n(Ligne r, String k) => parseNumberText(_s(r, k)) ?? 0;
bool _oui(Ligne r, String k) => _s(r, k).toLowerCase() == 'oui';

class Utilisateur {
  String id, matricule, nom, email, role, typeStructure, codeStructure, departement, statut;
  Utilisateur({
    required this.id,
    required this.matricule,
    required this.nom,
    required this.email,
    required this.role,
    required this.typeStructure,
    required this.codeStructure,
    required this.departement,
    required this.statut,
  });

  factory Utilisateur.depuisLigne(Ligne r) => Utilisateur(
        id: _s(r, 'ID_Utilisateur'),
        matricule: _s(r, 'Matricule'),
        nom: _s(r, 'Nom_Prenom'),
        email: _s(r, 'Email'),
        role: _s(r, 'Role'),
        typeStructure: _s(r, 'Type_Structure'),
        codeStructure: _s(r, 'Code_Structure'),
        departement: _s(r, 'Departement'),
        statut: _s(r, 'Statut'),
      );

  bool get actif => statut == 'Actif';
}

class Structure {
  String code, nom, type, zone, wilaya, statut;
  bool voletExploitation;
  String voletMetier; // DG, Agences, Les deux, Non
  Structure({
    required this.code,
    required this.nom,
    required this.type,
    required this.zone,
    required this.wilaya,
    required this.voletExploitation,
    required this.voletMetier,
    required this.statut,
  });

  factory Structure.depuisLigne(Ligne r) => Structure(
        code: _s(r, 'Code_Structure'),
        nom: _s(r, 'Nom_Structure'),
        type: _s(r, 'Type_Structure'),
        zone: _s(r, 'Zone_Region'),
        wilaya: _s(r, 'Wilaya'),
        voletExploitation: _oui(r, 'Volet_Exploitation'),
        voletMetier: _s(r, 'Volet_Metier'),
        statut: _s(r, 'Statut'),
      );

  bool get estDG => type == TypeStructure.dg;
  bool get active => statut == 'Active';
}

/// Une table opérationnelle de l'application (liste de ta feuille "Table").
class TableMeta {
  String id, code, nom, volet, perimetre, statut;
  TableMeta({
    required this.id,
    required this.code,
    required this.nom,
    required this.volet,
    required this.perimetre,
    required this.statut,
  });

  factory TableMeta.depuisLigne(Ligne r) => TableMeta(
        id: _s(r, 'ID_Table'),
        code: _s(r, 'Code_Table'),
        nom: _s(r, 'Nom_Table'),
        volet: _s(r, 'Volet'),
        perimetre: _s(r, 'Perimetre_Structure'),
        statut: _s(r, 'Statut'),
      );
}

class Permission {
  String id, idUtilisateur, idTable, droit;
  bool peutValiderMouvement, peutViserEngagement;
  Permission({
    required this.id,
    required this.idUtilisateur,
    required this.idTable,
    required this.droit,
    required this.peutValiderMouvement,
    required this.peutViserEngagement,
  });

  factory Permission.depuisLigne(Ligne r) => Permission(
        id: _s(r, 'ID_Permission'),
        idUtilisateur: _s(r, 'ID_Utilisateur'),
        idTable: _s(r, 'ID_Table'),
        droit: _s(r, 'Droit_Table'),
        peutValiderMouvement: _oui(r, 'Peut_Valider_Mouvement'),
        peutViserEngagement: _oui(r, 'Peut_Viser_Engagement'),
      );
}

class Exercice {
  String id, libelle, statutCycle, notes;
  int annee;
  DateTime? dateOuverturePrep, dateValidationDG, dateNotification;
  bool autoriserSaisieAgences;
  double seuilAlerte; // 0.85 = 85 %
  Exercice({
    required this.id,
    required this.annee,
    required this.libelle,
    required this.statutCycle,
    this.dateOuverturePrep,
    this.dateValidationDG,
    this.dateNotification,
    required this.autoriserSaisieAgences,
    required this.seuilAlerte,
    required this.notes,
  });

  factory Exercice.depuisLigne(Ligne r) => Exercice(
        id: _s(r, 'ID_Exercice'),
        annee: int.tryParse(_s(r, 'Exercice')) ?? 0,
        libelle: _s(r, 'Libelle'),
        statutCycle: _s(r, 'Statut_Cycle'),
        dateOuverturePrep: parseDate(_s(r, 'Date_Ouverture_Prep')),
        dateValidationDG: parseDate(_s(r, 'Date_Validation_DG')),
        dateNotification: parseDate(_s(r, 'Date_Notification_Tutelle')),
        autoriserSaisieAgences: _oui(r, 'Autoriser_Saisie_Agences'),
        seuilAlerte: _n(r, 'Seuil_Alerte_Conso'),
        notes: _s(r, 'Notes'),
      );

  bool get cloture => statutCycle == Cycle.cloture;
  bool get enExecution => statutCycle == Cycle.enExecution;

  /// Le budget est encore en élaboration (avant l'exécution).
  bool get enElaboration => !enExecution && !cloture;
}

/// Une ligne de la nomenclature (Budget > Chapitre > Rubrique > Article > Sous-Article).
class LigneParam {
  String id, idExercice, niveau, idParent;
  String codeBudget, codeChapitre, codeRubrique, codeArticle, codeSousArticle;
  String intitule, perimetre, modeSuivi, statutN1N;
  bool estImputable, ficheEngagement;

  /// Dépense (se consomme) ou Recette (se réalise, ex : recouvrement).
  String nature;

  /// Si vrai, la ligne est suivie en NOMBRE en plus du montant (ex : nb d'équipements,
  /// de dossiers financés). `uniteQuantite` = le mot affiché (ex : « Dossiers financés »).
  bool suiviQuantite;
  String uniteQuantite;
  LigneParam({
    required this.id,
    required this.idExercice,
    required this.niveau,
    required this.idParent,
    required this.codeBudget,
    required this.codeChapitre,
    required this.codeRubrique,
    required this.codeArticle,
    required this.codeSousArticle,
    required this.intitule,
    required this.perimetre,
    required this.modeSuivi,
    required this.estImputable,
    required this.ficheEngagement,
    required this.statutN1N,
    this.nature = Nature.depense,
    this.suiviQuantite = false,
    this.uniteQuantite = '',
  });

  factory LigneParam.depuisLigne(Ligne r) => LigneParam(
        id: _s(r, 'ID_Ligne_Param'),
        idExercice: _s(r, 'ID_Exercice'),
        niveau: _s(r, 'Niveau_Arborescence'),
        idParent: _s(r, 'ID_Parent'),
        codeBudget: _s(r, 'Code_Budget'),
        codeChapitre: _s(r, 'Code_Chapitre'),
        codeRubrique: _s(r, 'Code_Rubrique'),
        codeArticle: _s(r, 'Code_Article'),
        codeSousArticle: _s(r, 'Code_Sous_Article'),
        intitule: _s(r, 'Intitule_Ligne'),
        perimetre: _s(r, 'Perimetre_Structure'),
        modeSuivi: _s(r, 'Mode_Suivi'),
        estImputable: _oui(r, 'Est_Imputable'),
        ficheEngagement: _oui(r, 'Fiche_Engagement'),
        statutN1N: _s(r, 'Statut_N1_N'),
        nature: _s(r, 'Nature').isEmpty ? Nature.depense : _s(r, 'Nature'),
        suiviQuantite: _oui(r, 'Suivi_Quantite'),
        uniteQuantite: _s(r, 'Unite_Quantite'),
      );

  LigneParam copie({required String id, required String idExercice, String? idParent}) =>
      LigneParam(
        id: id,
        idExercice: idExercice,
        niveau: niveau,
        idParent: idParent ?? this.idParent,
        codeBudget: codeBudget,
        codeChapitre: codeChapitre,
        codeRubrique: codeRubrique,
        codeArticle: codeArticle,
        codeSousArticle: codeSousArticle,
        intitule: intitule,
        perimetre: perimetre,
        modeSuivi: modeSuivi,
        estImputable: estImputable,
        ficheEngagement: ficheEngagement,
        statutN1N: StatutN1N.reconduit,
        nature: nature,
        suiviQuantite: suiviQuantite,
        uniteQuantite: uniteQuantite,
      );

  /// Le code le plus précis de la ligne (celui du niveau où on se trouve).
  String get code {
    switch (niveau) {
      case Niveau.budget:
        return codeBudget;
      case Niveau.chapitre:
        return codeChapitre;
      case Niveau.rubrique:
        return codeRubrique;
      case Niveau.article:
        return codeArticle;
      default:
        return codeSousArticle;
    }
  }

  bool get mensuel => modeSuivi == ModeSuivi.mensuel;
  bool get estRecette => nature == Nature.recette;
}

/// Budget d'une structure sur une ligne imputable, pour un exercice.
/// Seules les valeurs saisies sont stockées ; les montants calculés
/// (engagé, consommé, disponible...) sont dans `SituationLigne` (voir calculateur.dart).
class LigneBudget {
  String id, idExercice, codeStructure, idLigneParam;
  double realiseN1, demande, notifie;

  /// '' = suit le mode de la nomenclature ; sinon « Mensuel » ou « Annuel » pour CETTE structure.
  String modeSuivi;

  /// Nombre prévu (si la ligne est suivie en nombre).
  double quantitePrevue;
  LigneBudget({
    required this.id,
    required this.idExercice,
    required this.codeStructure,
    required this.idLigneParam,
    required this.realiseN1,
    required this.demande,
    required this.notifie,
    this.modeSuivi = '',
    this.quantitePrevue = 0,
  });

  /// Mode de suivi réellement appliqué : celui de la structure, sinon celui de la nomenclature.
  bool estMensuel(LigneParam? p) => modeSuivi.isNotEmpty ? modeSuivi == ModeSuivi.mensuel : (p?.mensuel ?? false);

  factory LigneBudget.depuisLigne(Ligne r) => LigneBudget(
        id: _s(r, 'ID_Ligne_Bud'),
        idExercice: _s(r, 'ID_Exercice'),
        codeStructure: _s(r, 'Code_Structure'),
        idLigneParam: _s(r, 'ID_Ligne_Param'),
        realiseN1: _n(r, 'Realise_N1'),
        demande: _n(r, 'Demande_Structure'),
        notifie: _n(r, 'Budget_Notifie'),
        modeSuivi: _s(r, 'Mode_Suivi'),
        quantitePrevue: _n(r, 'Quantite_Prevue'),
      );
}

class Mouvement {
  String id, type, structSource, ligneSource, structCible, ligneCible;
  String motif, statut, valideur;
  DateTime? dateDemande, dateValidation;
  double montant;
  Mouvement({
    required this.id,
    required this.type,
    required this.dateDemande,
    required this.structSource,
    required this.ligneSource,
    required this.structCible,
    required this.ligneCible,
    required this.montant,
    required this.motif,
    required this.statut,
    this.valideur = '',
    this.dateValidation,
  });

  factory Mouvement.depuisLigne(Ligne r) => Mouvement(
        id: _s(r, 'ID_Mouvement'),
        type: _s(r, 'Type_Mouvement'),
        dateDemande: parseDate(_s(r, 'Date_Demande')),
        structSource: _s(r, 'Code_Structure_Source'),
        ligneSource: _s(r, 'ID_Ligne_Bud_Source'),
        structCible: _s(r, 'Code_Structure_Cible'),
        ligneCible: _s(r, 'ID_Ligne_Bud_Cible'),
        montant: _n(r, 'Montant'),
        motif: _s(r, 'Motif'),
        statut: _s(r, 'Statut_Validation'),
        valideur: _s(r, 'Valideur'),
        dateValidation: parseDate(_s(r, 'Date_Validation')),
      );

  /// Réaménagement = même structure ; Transfert = structures différentes.
  bool get structureCoherente =>
      (type == TypeMouvement.reamenagement && structSource == structCible) ||
      (type == TypeMouvement.transfert && structSource != structCible);

  bool get valide => statut == StatutMouvement.valide;
  bool get enAttente => statut == StatutMouvement.enAttente;
}

class Engagement {
  String numero, idExercice, codeStructure, idLigneBud, objet, statutVisa, viseur, observations;
  DateTime? date;
  double montant;
  Engagement({
    required this.numero,
    required this.idExercice,
    required this.codeStructure,
    required this.idLigneBud,
    required this.date,
    required this.objet,
    required this.montant,
    required this.statutVisa,
    this.viseur = '',
    this.observations = '',
  });

  factory Engagement.depuisLigne(Ligne r) => Engagement(
        numero: _s(r, 'N_Fiche_Eng'),
        idExercice: _s(r, 'ID_Exercice'),
        codeStructure: _s(r, 'Code_Structure'),
        idLigneBud: _s(r, 'ID_Ligne_Bud'),
        date: parseDate(_s(r, 'Date_Engagement')),
        objet: _s(r, 'Objet'),
        montant: _n(r, 'Montant_Engage'),
        statutVisa: _s(r, 'Statut_Visa'),
        viseur: _s(r, 'Viseur'),
        observations: _s(r, 'Observations'),
      );

  bool get vise => statutVisa == StatutVisa.vise || statutVisa == StatutVisa.solde;
}

class Operation {
  String id, codeTable, idExercice, codeStructure, idLigneBud, numFiche, mois, libelle, statut;
  DateTime? date;
  double montant;

  /// Nombre réalisé (si la ligne est suivie en nombre).
  double quantite;
  Operation({
    required this.id,
    required this.codeTable,
    required this.idExercice,
    required this.codeStructure,
    required this.idLigneBud,
    required this.numFiche,
    required this.date,
    required this.mois,
    required this.libelle,
    required this.montant,
    required this.statut,
    this.quantite = 0,
  });

  factory Operation.depuisLigne(Ligne r) => Operation(
        id: _s(r, 'ID_Operation'),
        codeTable: _s(r, 'Code_Table'),
        idExercice: _s(r, 'ID_Exercice'),
        codeStructure: _s(r, 'Code_Structure'),
        idLigneBud: _s(r, 'ID_Ligne_Bud'),
        numFiche: _s(r, 'N_Fiche_Eng'),
        date: parseDate(_s(r, 'Date_Operation')),
        mois: _s(r, 'Mois'),
        libelle: _s(r, 'Libelle_Operation'),
        montant: _n(r, 'Montant_Consomme'),
        statut: _s(r, 'Statut_Operation'),
        quantite: _n(r, 'Quantite'),
      );

  bool get comptabilisee => statut == StatutOperation.comptabilise;
}
