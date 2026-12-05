// Les RÈGLES MÉTIER et les ACTIONS : créer un mouvement, le valider, viser un engagement...
//
// Chaque méthode renvoie une liste de messages d'erreur :
//   - liste vide  = c'est fait ;
//   - sinon       = rien n'est modifié, et les messages expliquent pourquoi.
// Les écrans n'ont qu'à afficher ces messages. Toutes les règles sont donc ICI,
// à un seul endroit, et testables sans interface (voir test/).

import '../config/valeurs.dart';
import '../data/depot.dart';
import 'calculateur.dart';
import 'droits.dart';
import 'entites.dart';

typedef Erreurs = List<String>;

class ServiceBudget {
  final DepotDonnees depot;
  final DateTime Function() maintenant;
  ServiceBudget(this.depot, {DateTime Function()? horloge}) : maintenant = horloge ?? DateTime.now;

  Calculateur get _calc => Calculateur(depot, horloge: maintenant);
  Droits _droits(Utilisateur u) => Droits(depot, u);

  // ------------------------------------------------------------------ outils

  /// Vérifie que l'exercice existe et est en cours d'exécution.
  Exercice? _exerciceExecution(String id, Erreurs err) {
    final ex = depot.exercice(id);
    if (ex == null) {
      err.add('Exercice introuvable ($id).');
      return null;
    }
    if (!ex.enExecution) {
      err.add('L\'exercice ${ex.annee} est « ${ex.statutCycle} » : cette opération n\'est possible '
          'que pendant l\'étape « ${Cycle.enExecution} ».');
      return null;
    }
    return ex;
  }

  SituationLigne? _situation(String idExercice, String idLigneBud) =>
      _calc.situations(idExercice)[idLigneBud];

  /// Le périmètre de la ligne de nomenclature convient-il à la structure ?
  bool perimetreCompatible(LigneParam p, Structure s) {
    if (p.perimetre == Perimetre.dgSeule) return s.estDG;
    if (p.perimetre == Perimetre.agencesSeules) return !s.estDG;
    return true;
  }

  // ------------------------------------------------------------- mouvements

  Erreurs creerMouvement(Mouvement m, Utilisateur u) {
    final err = <String>[];
    final d = _droits(u);
    final src = depot.ligneBudget(m.ligneSource);
    final cib = depot.ligneBudget(m.ligneCible);

    if (!TypeMouvement.tous.contains(m.type)) err.add('Choisis le type de mouvement.');
    if (src == null) err.add('Ligne source introuvable.');
    if (cib == null) err.add('Ligne cible introuvable.');
    if (m.montant <= 0) err.add('Le montant doit être supérieur à zéro.');
    if (m.motif.trim().isEmpty) err.add('Le motif est obligatoire.');
    if (err.isNotEmpty) return err;

    final pSrc = depot.ligneParam(src!.idLigneParam);
    final pCib = depot.ligneParam(cib!.idLigneParam);
    if ((pSrc?.estRecette ?? false) || (pCib?.estRecette ?? false)) {
      err.add('Les lignes de recettes (ex : recouvrement) ne font pas l\'objet de réaménagements ni de transferts.');
    }
    if (src.idExercice != cib.idExercice) {
      err.add('Les deux lignes doivent appartenir au même exercice.');
    }
    if (src.id == cib.id) err.add('La ligne source et la ligne cible doivent être différentes.');
    m.structSource = src.codeStructure;
    m.structCible = cib.codeStructure;
    if (!m.structureCoherente) {
      err.add(m.type == TypeMouvement.reamenagement
          ? 'Un réaménagement se fait au sein de la MÊME structure (ici : ${src.codeStructure} → ${cib.codeStructure}). Utilise « Transfert ».'
          : 'Un transfert se fait entre deux structures DIFFÉRENTES. Utilise « Réaménagement ».');
    }
    if (!d.peutEditer(CodeTable.mouvement, codeStructure: src.codeStructure)) {
      err.add('Tu n\'as pas le droit de saisir des mouvements pour la structure ${src.codeStructure}.');
    }
    final ex = _exerciceExecution(src.idExercice, err);
    if (ex != null) {
      final s = _situation(ex.id, src.id);
      if (s != null && s.dispoEngagement < m.montant) {
        err.add('Crédit insuffisant sur la ligne source : disponible ${s.dispoEngagement.toStringAsFixed(0)}, '
            'demandé ${m.montant.toStringAsFixed(0)}.');
      }
    }
    if (err.isNotEmpty) return err;

    m.statut = StatutMouvement.enAttente;
    m.valideur = '';
    m.dateValidation = null;
    m.dateDemande ??= maintenant();
    if (m.id.isEmpty) m.id = depot.prochainIdMouvement();
    depot.ajouterMouvement(m);
    return err;
  }

  Erreurs validerMouvement(Mouvement m, Utilisateur u) {
    final err = <String>[];
    if (!_droits(u).peutValiderMouvement) {
      return ['Tu n\'as pas l\'habilitation « Peut valider les mouvements ».'];
    }
    if (!m.enAttente) return ['Ce mouvement est déjà « ${m.statut} ».'];
    if (!m.structureCoherente) return ['Structures incohérentes avec le type de mouvement.'];
    final src = depot.ligneBudget(m.ligneSource);
    if (src == null) return ['Ligne source introuvable.'];
    final ex = _exerciceExecution(src.idExercice, err);
    if (ex == null) return err;
    final s = _situation(ex.id, src.id);
    if (s != null && s.dispoEngagement < m.montant) {
      return ['Crédit disponible insuffisant sur la source (${s.dispoEngagement.toStringAsFixed(0)}) : '
          'validation impossible.'];
    }
    m.statut = StatutMouvement.valide;
    m.valideur = u.id;
    m.dateValidation = maintenant();
    return err;
  }

  Erreurs rejeterMouvement(Mouvement m, Utilisateur u) {
    if (!_droits(u).peutValiderMouvement) {
      return ['Tu n\'as pas l\'habilitation « Peut valider les mouvements ».'];
    }
    if (!m.enAttente) return ['Ce mouvement est déjà « ${m.statut} ».'];
    m.statut = StatutMouvement.rejete;
    m.valideur = u.id;
    m.dateValidation = maintenant();
    return [];
  }

  // ------------------------------------------------------------ engagements

  Erreurs creerEngagement(Engagement e, Utilisateur u) {
    final err = <String>[];
    final d = _droits(u);
    final lb = depot.ligneBudget(e.idLigneBud);
    if (lb == null) return ['Choisis une ligne budgétaire.'];
    if (e.montant <= 0) err.add('Le montant doit être supérieur à zéro.');
    if (e.objet.trim().isEmpty) err.add('L\'objet de l\'engagement est obligatoire.');
    e.idExercice = lb.idExercice;
    e.codeStructure = lb.codeStructure;
    if (!d.peutEditer(CodeTable.engagement, codeStructure: lb.codeStructure)) {
      err.add('Tu n\'as pas le droit de saisir des engagements pour la structure ${lb.codeStructure}.');
    }
    _exerciceExecution(lb.idExercice, err);
    final p = depot.ligneParam(lb.idLigneParam);
    if (p != null && !p.estImputable) err.add('La ligne « ${p.intitule} » n\'est pas imputable.');
    if (p != null && p.estRecette) err.add('Une ligne de recettes ne donne pas lieu à un engagement.');
    if (err.isNotEmpty) return err;

    e.statutVisa = StatutVisa.enAttente;
    e.viseur = '';
    e.date ??= maintenant();
    if (e.numero.isEmpty) e.numero = depot.prochainNumeroEngagement(depot.exercice(e.idExercice)!);
    depot.ajouterEngagement(e);
    return err;
  }

  Erreurs viserEngagement(Engagement e, Utilisateur u) {
    final err = <String>[];
    if (!_droits(u).peutViserEngagement) {
      return ['Tu n\'as pas l\'habilitation « Peut viser les engagements ».'];
    }
    if (e.statutVisa != StatutVisa.enAttente) return ['Cette fiche est déjà « ${e.statutVisa} ».'];
    if (_exerciceExecution(e.idExercice, err) == null) return err;
    final s = _situation(e.idExercice, e.idLigneBud);
    if (s == null) return ['Ligne budgétaire introuvable.'];
    if (s.dispoEngagement < e.montant) {
      return ['Visa impossible : l\'engagement (${e.montant.toStringAsFixed(0)}) dépasse le disponible '
          '(${s.dispoEngagement.toStringAsFixed(0)}). La ligne serait SUR-ENGAGÉE.'];
    }
    e.statutVisa = StatutVisa.vise;
    e.viseur = u.id;
    return err;
  }

  Erreurs rejeterEngagement(Engagement e, Utilisateur u, {String observation = ''}) {
    if (!_droits(u).peutViserEngagement) {
      return ['Tu n\'as pas l\'habilitation « Peut viser les engagements ».'];
    }
    if (e.statutVisa != StatutVisa.enAttente) return ['Cette fiche est déjà « ${e.statutVisa} ».'];
    e.statutVisa = StatutVisa.rejete;
    e.viseur = u.id;
    if (observation.trim().isNotEmpty) e.observations = observation.trim();
    return [];
  }

  // -------------------------------------------------------------- exécution

  Erreurs creerOperation(Operation o, Utilisateur u) {
    final err = <String>[];
    final d = _droits(u);
    final lb = depot.ligneBudget(o.idLigneBud);
    if (lb == null) return ['Choisis une ligne budgétaire.'];
    if (!CodeTable.execution.contains(o.codeTable)) err.add('Choisis la table d\'exécution.');
    if (o.montant <= 0) err.add('Le montant doit être supérieur à zéro.');
    if (o.libelle.trim().isEmpty) err.add('Le libellé de l\'opération est obligatoire.');
    if (o.date == null) err.add('La date de l\'opération est obligatoire.');
    o.idExercice = lb.idExercice;
    o.codeStructure = lb.codeStructure;
    if (!d.peutEditer(o.codeTable, codeStructure: lb.codeStructure)) {
      err.add('Tu n\'as pas le droit d\'écrire dans cette table pour la structure ${lb.codeStructure}.');
    }
    final ex = _exerciceExecution(lb.idExercice, err);
    final p = depot.ligneParam(lb.idLigneParam);
    if (p != null && !p.estImputable) err.add('La ligne « ${p.intitule} » n\'est pas imputable.');
    if (err.isNotEmpty) return err;

    final recette = p?.estRecette ?? false;

    // La date doit toujours être dans l'année de l'exercice.
    if (o.date!.year != ex!.annee) {
      err.add('La date doit être dans l\'année ${ex.annee}.');
    }
    // Mois : renseigné seulement pour les lignes suivies par mois (choix par structure).
    o.mois = lb.estMensuel(p) ? kMois[o.date!.month - 1] : '';

    // Nombre : obligatoire pour les lignes suivies en nombre, ignoré sinon.
    if (p != null && p.suiviQuantite) {
      if (o.quantite < 0) err.add('Le nombre ne peut pas être négatif.');
    } else {
      o.quantite = 0;
    }

    // Fiche d'engagement : obligatoire si la ligne l'exige (jamais pour une recette).
    if (!recette && (o.numFiche.isNotEmpty || (p?.ficheEngagement ?? false))) {
      final f = depot.engagement(o.numFiche);
      if (f == null) {
        err.add('Cette ligne exige une fiche d\'engagement : choisis une fiche.');
      } else {
        if (f.idLigneBud != o.idLigneBud) err.add('La fiche ${f.numero} concerne une autre ligne budgétaire.');
        if (!f.vise) err.add('La fiche ${f.numero} n\'est pas visée (statut : ${f.statutVisa}).');
        final dejaConsomme = depot.operations
            .where((x) => x.numFiche == f.numero && x.comptabilisee)
            .fold<double>(0, (a, x) => a + x.montant);
        if (dejaConsomme + o.montant > f.montant + 0.001) {
          err.add('Cette opération dépasse la fiche ${f.numero} : '
              'engagé ${f.montant.toStringAsFixed(0)}, déjà consommé ${dejaConsomme.toStringAsFixed(0)}.');
        }
      }
    }

    // Jamais de dépassement du budget actuel (une recette peut dépasser son objectif).
    final s = _situation(lb.idExercice, lb.id);
    if (!recette && s != null && s.reste < o.montant) {
      err.add('Dépassement : reste à consommer ${s.reste.toStringAsFixed(0)} '
          'pour ${o.montant.toStringAsFixed(0)} demandés.');
    }
    if (err.isNotEmpty) return err;

    if (recette) o.numFiche = '';
    if (!StatutOperation.tous.contains(o.statut) || o.statut == StatutOperation.annule) {
      o.statut = StatutOperation.enCours;
    }
    if (o.id.isEmpty) o.id = depot.prochainIdOperation();
    depot.ajouterOperation(o);
    return err;
  }

  Erreurs comptabiliserOperation(Operation o, Utilisateur u) {
    if (!_droits(u).peutEditer(o.codeTable, codeStructure: o.codeStructure)) {
      return ['Tu n\'as pas le droit de modifier cette opération.'];
    }
    if (o.statut != StatutOperation.enCours) return ['Cette opération est déjà « ${o.statut} ».'];
    final s = _situation(o.idExercice, o.idLigneBud);
    if (s != null && !s.estRecette && s.reste < o.montant) {
      return ['Dépassement : reste à consommer ${s.reste.toStringAsFixed(0)}.'];
    }
    o.statut = StatutOperation.comptabilise;
    return [];
  }

  Erreurs annulerOperation(Operation o, Utilisateur u) {
    if (!_droits(u).peutEditer(o.codeTable, codeStructure: o.codeStructure)) {
      return ['Tu n\'as pas le droit de modifier cette opération.'];
    }
    if (o.statut == StatutOperation.annule) return ['Cette opération est déjà annulée.'];
    o.statut = StatutOperation.annule;
    return [];
  }

  // ---------------------------------------------------------------- budget

  /// Crée la ligne budgétaire d'une structure (Budget_Structure).
  Erreurs creerLigneBudget({
    required String idExercice,
    required String codeStructure,
    required String idLigneParam,
    required double demande,
    required double realiseN1,
    required double notifie,
    String modeSuivi = '',
    double quantitePrevue = 0,
    required Utilisateur u,
  }) {
    final err = <String>[];
    final d = _droits(u);
    final ex = depot.exercice(idExercice);
    final st = depot.structure(codeStructure);
    final p = depot.ligneParam(idLigneParam);
    if (ex == null || st == null || p == null) return ['Exercice, structure et ligne sont obligatoires.'];
    if (ex.cloture) err.add('L\'exercice ${ex.annee} est clôturé : lecture seule.');
    if (!p.estImputable) err.add('Seules les lignes imputables reçoivent un budget.');
    if (!perimetreCompatible(p, st)) {
      err.add('La ligne « ${p.intitule} » est « ${p.perimetre} » : elle ne s\'applique pas à ${st.code}.');
    }
    if (depot.budgets.any((b) =>
        b.idExercice == idExercice && b.codeStructure == codeStructure && b.idLigneParam == idLigneParam)) {
      err.add('Cette structure a déjà une ligne de budget pour « ${p.intitule} ».');
    }
    if (demande < 0 || realiseN1 < 0 || notifie < 0) err.add('Les montants ne peuvent pas être négatifs.');
    err.addAll(_droitSaisieBudget(d, ex, codeStructure, touchNotifie: notifie != 0));
    if (err.isNotEmpty) return err;

    depot.ajouterLigneBudget(LigneBudget(
      id: depot.prochainIdLigneBudget(ex, codeStructure),
      idExercice: idExercice,
      codeStructure: codeStructure,
      idLigneParam: idLigneParam,
      realiseN1: realiseN1,
      demande: demande,
      notifie: notifie,
      modeSuivi: modeSuivi,
      quantitePrevue: quantitePrevue,
    ));
    return err;
  }

  /// Modifie la demande / le notifié / le réalisé N-1 d'une ligne.
  Erreurs modifierLigneBudget(LigneBudget b,
      {required double demande,
      required double notifie,
      required double realiseN1,
      String? modeSuivi,
      double? quantitePrevue,
      required Utilisateur u}) {
    final err = <String>[];
    final ex = depot.exercice(b.idExercice);
    if (ex == null) return ['Exercice introuvable.'];
    if (demande < 0 || notifie < 0 || realiseN1 < 0) err.add('Les montants ne peuvent pas être négatifs.');
    err.addAll(_droitSaisieBudget(_droits(u), ex, b.codeStructure,
        touchNotifie: notifie != b.notifie, touchDemande: demande != b.demande));
    if (err.isNotEmpty) return err;
    b.demande = demande;
    b.notifie = notifie;
    b.realiseN1 = realiseN1;
    if (modeSuivi != null) b.modeSuivi = modeSuivi;
    if (quantitePrevue != null) b.quantitePrevue = quantitePrevue;
    return err;
  }

  Erreurs _droitSaisieBudget(Droits d, Exercice ex, String codeStructure,
      {bool touchNotifie = false, bool touchDemande = true}) {
    final err = <String>[];
    if (ex.cloture) return ['L\'exercice ${ex.annee} est clôturé : lecture seule.'];
    if (!d.peutEditer(CodeTable.budget, codeStructure: codeStructure)) {
      err.add('Tu n\'as pas le droit de modifier le budget de la structure $codeStructure.');
      return err;
    }
    // Le budget notifié est une décision de la tutelle : réservé au Département Budget.
    if (touchNotifie && !d.peutAdministrer) {
      err.add('Seul le Département Budget peut saisir le budget notifié.');
    }
    // Les structures saisissent leur demande pendant la préparation, si c'est autorisé.
    if (touchDemande && !d.peutAdministrer) {
      if (!ex.enElaboration) err.add('La saisie des demandes n\'est possible qu\'avant l\'exécution.');
      if (!ex.autoriserSaisieAgences) {
        err.add('La saisie par les structures n\'est pas ouverte pour l\'exercice ${ex.annee}.');
      }
    }
    return err;
  }

  // ----------------------------------------------------------- paramétrage

  /// Passe l'exercice à l'étape suivante du cycle.
  Erreurs avancerCycle(Exercice ex, Utilisateur u) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    final i = Cycle.etapes.indexOf(ex.statutCycle);
    if (i < 0 || i >= Cycle.etapes.length - 1) return ['Cet exercice est déjà à la dernière étape.'];
    final suivante = Cycle.etapes[i + 1];
    if (suivante == Cycle.enExecution) {
      final aBudget = depot.budgets.any((b) => b.idExercice == ex.id && b.notifie > 0);
      if (!aBudget) return ['Impossible de passer en exécution : aucun budget notifié n\'est saisi.'];
      ex.dateNotification ??= maintenant();
    }
    if (suivante == Cycle.negociation) ex.dateValidationDG ??= maintenant();
    ex.statutCycle = suivante;
    return [];
  }

  /// Reprend la nomenclature d'un exercice vers un autre (étape « Paramétrage »).
  /// Crée aussi, pour chaque structure, les lignes de budget avec le « Réalisé N-1 »
  /// = consommé de l'exercice source.
  Erreurs reprendreNomenclature(Exercice source, Exercice cible, Utilisateur u) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    if (source.id == cible.id) return ['Choisis deux exercices différents.'];
    if (cible.statutCycle != Cycle.parametrage) {
      return ['La reprise n\'est possible que pour un exercice à l\'étape « ${Cycle.parametrage} ».'];
    }
    if (depot.nomenclatureDe(cible.id).isNotEmpty) {
      return ['L\'exercice ${cible.annee} a déjà une nomenclature.'];
    }
    final lignes = depot.nomenclatureDe(source.id);
    if (lignes.isEmpty) return ['L\'exercice ${source.annee} n\'a pas de nomenclature à reprendre.'];

    final nouvelId = <String, String>{};
    for (final p in lignes) {
      nouvelId[p.id] = '${p.id}-${cible.annee}';
    }
    for (final p in lignes) {
      depot.ajouterLigneParam(p.copie(
        id: nouvelId[p.id]!,
        idExercice: cible.id,
        idParent: p.idParent.isEmpty ? '' : (nouvelId[p.idParent] ?? ''),
      ));
    }
    final sits = _calc.situations(source.id);
    for (final b in depot.budgetsDe(source.id)) {
      depot.ajouterLigneBudget(LigneBudget(
        id: depot.prochainIdLigneBudget(cible, b.codeStructure),
        idExercice: cible.id,
        codeStructure: b.codeStructure,
        idLigneParam: nouvelId[b.idLigneParam] ?? b.idLigneParam,
        realiseN1: sits[b.id]?.consomme ?? 0,
        demande: 0,
        notifie: 0,
      ));
    }
    return [];
  }

  /// Ajoute une ligne à la nomenclature d'un exercice (Budget, Chapitre, Rubrique, Article...).
  Erreurs creerLigneParam({
    required String idExercice,
    required String niveau,
    required String idParent,
    required String code,
    required String intitule,
    required String perimetre,
    required String modeSuivi,
    required bool imputable,
    required bool ficheEngagement,
    String nature = Nature.depense,
    bool suiviQuantite = false,
    String uniteQuantite = '',
    required Utilisateur u,
  }) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    final err = <String>[];
    final ex = depot.exercice(idExercice);
    if (ex == null) return ['Exercice introuvable.'];
    if (ex.cloture) err.add('L\'exercice ${ex.annee} est clôturé : lecture seule.');
    if (code.trim().isEmpty) err.add('Le code est obligatoire.');
    if (intitule.trim().isEmpty) err.add('L\'intitulé est obligatoire.');
    final prof = Niveau.profondeur(niveau);
    LigneParam? parent;
    if (prof > 0) {
      parent = depot.ligneParam(idParent);
      if (parent == null || parent.idExercice != idExercice) {
        err.add('Choisis la ligne parente (niveau « ${Niveau.tous[prof - 1]} »).');
      } else if (Niveau.profondeur(parent.niveau) != prof - 1) {
        err.add('Le parent d\'un « $niveau » doit être un « ${Niveau.tous[prof - 1]} ».');
      }
    }
    if (suiviQuantite && uniteQuantite.trim().isEmpty) err.add('Choisis l\'unité du nombre (ex : Dossiers financés).');
    if (imputable && prof < 3) err.add('Seuls les Articles et Sous-Articles peuvent être imputables.');
    final dejaLa = depot.nomenclatureDe(idExercice).any((p) => p.niveau == niveau && p.code == code.trim());
    if (dejaLa) err.add('Le code « ${code.trim()} » existe déjà à ce niveau.');
    if (err.isNotEmpty) return err;

    final p = LigneParam(
      id: depot.prochainIdParam(),
      idExercice: idExercice,
      niveau: niveau,
      idParent: parent?.id ?? '',
      codeBudget: parent?.codeBudget ?? '',
      codeChapitre: parent?.codeChapitre ?? '',
      codeRubrique: parent?.codeRubrique ?? '',
      codeArticle: parent?.codeArticle ?? '',
      codeSousArticle: '',
      intitule: intitule.trim(),
      perimetre: perimetre,
      modeSuivi: modeSuivi,
      estImputable: imputable,
      ficheEngagement: ficheEngagement,
      statutN1N: StatutN1N.nouveau,
      // La nature se définit au niveau « Budget » et se transmet aux lignes en dessous.
      nature: parent?.nature ?? nature,
      suiviQuantite: suiviQuantite,
      uniteQuantite: suiviQuantite ? uniteQuantite : '',
    );
    final c = code.trim();
    switch (niveau) {
      case Niveau.budget:
        p.codeBudget = c;
        break;
      case Niveau.chapitre:
        p.codeChapitre = c;
        break;
      case Niveau.rubrique:
        p.codeRubrique = c;
        break;
      case Niveau.article:
        p.codeArticle = c;
        break;
      default:
        p.codeSousArticle = c;
    }
    depot.ajouterLigneParam(p);
    return err;
  }

  /// Modifie une ligne de la nomenclature (intitulé, périmètre, suivi, imputable, nombre...).
  Erreurs modifierLigneParam(
    LigneParam p, {
    required String intitule,
    required String perimetre,
    required String modeSuivi,
    required bool imputable,
    required bool ficheEngagement,
    required bool suiviQuantite,
    required String uniteQuantite,
    required Utilisateur u,
  }) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    final err = <String>[];
    final ex = depot.exercice(p.idExercice);
    if (ex != null && ex.cloture) err.add('L\'exercice ${ex.annee} est clôturé : lecture seule.');
    if (intitule.trim().isEmpty) err.add('L\'intitulé est obligatoire.');
    if (imputable && Niveau.profondeur(p.niveau) < 3) {
      err.add('Seuls les Articles et Sous-Articles peuvent être imputables.');
    }
    if (!imputable && depot.budgets.any((b) => b.idLigneParam == p.id)) {
      err.add('Des budgets sont déjà saisis sur cette ligne : elle doit rester imputable.');
    }
    if (suiviQuantite && uniteQuantite.trim().isEmpty) err.add('Choisis l\'unité du nombre.');
    if (err.isNotEmpty) return err;
    p.intitule = intitule.trim();
    p.perimetre = perimetre;
    p.modeSuivi = modeSuivi;
    p.estImputable = imputable;
    p.ficheEngagement = ficheEngagement;
    p.suiviQuantite = suiviQuantite;
    p.uniteQuantite = suiviQuantite ? uniteQuantite : '';
    if (p.statutN1N == StatutN1N.reconduit) p.statutN1N = StatutN1N.modifie;
    return err;
  }

  /// Supprime une ligne de la nomenclature si elle n'est utilisée nulle part.
  Erreurs supprimerLigneParam(LigneParam p, Utilisateur u) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    if (depot.nomenclature.any((x) => x.idParent == p.id)) {
      return ['Cette ligne a des lignes en dessous : supprime-les d\'abord.'];
    }
    if (depot.budgets.any((b) => b.idLigneParam == p.id)) {
      return ['Des budgets sont saisis sur cette ligne : suppression impossible.'];
    }
    depot.nomenclature.remove(p);
    return [];
  }

  /// Modifie les règles d'un exercice (seuil d'alerte, ouverture de la saisie aux agences).
  Erreurs modifierExercice(Exercice ex,
      {required double seuil, required bool autoriserSaisie, required String notes, required Utilisateur u}) {
    if (!_droits(u).peutAdministrer) return ['Réservé au Département Budget.'];
    if (seuil <= 0 || seuil > 1) return ['Le seuil d\'alerte doit être compris entre 1 % et 100 %.'];
    ex.seuilAlerte = seuil;
    ex.autoriserSaisieAgences = autoriserSaisie;
    ex.notes = notes;
    return [];
  }
}
