// Calculs du tableau de bord : transforme les données budgétaires en chiffres, séries et
// classements prêts à dessiner. Aucun widget ici : c'est de la logique pure (testable).
// L'affichage est dans lib/ui/pages/page_tableau_bord.dart.

import '../../config/valeurs.dart';
import '../../core/format.dart';
import '../../data/depot.dart';
import '../../data/parametres.dart';
import '../../domain/calculateur.dart';
import '../../domain/droits.dart';
import '../../domain/entites.dart';

class Kpi {
  final String titre;
  final String valeur;
  final String icone; // money, chart, records, percent, wallet, alert
  final double? anneau; // 0..1 : si renseigné, un anneau est dessiné
  final List<double> courbe; // sinon une mini-courbe
  final String? puce; // petit texte sous la valeur
  final bool? bon; // couleur de la puce (vert / rouge), null = neutre
  const Kpi({
    required this.titre,
    required this.valeur,
    required this.icone,
    this.anneau,
    this.courbe = const [],
    this.puce,
    this.bon,
  });
}

class AlerteTableau {
  final int niveau; // 0 OK, 1 attention, 2 critique
  final String texte;
  const AlerteTableau(this.niveau, this.texte);
}

class ClasseItem {
  final String nom;
  final double consomme;
  final double taux;
  const ClasseItem(this.nom, this.consomme, this.taux);
}

class DonneesTableauDeBord {
  final Exercice exercice;
  final Totaux totaux;
  final List<String> codesStructures;

  /// Vue affichée : recettes (ex : recouvrement) ou dépenses. Jamais un mélange des deux.
  bool recette = false;
  String nomVue = 'Dépenses — tous les budgets';
  String devise = 'DA';
  String uniteNbr = '';
  double nbrPrevu = 0, nbrRealise = 0;
  int nbSousObjectif = 0, nbObjectifAtteint = 0;

  /// Vocabulaire : « consommé » pour une dépense, « recouvré » pour une recette.
  String get libConso => recette ? 'Recouvré' : 'Consommé';
  String get libSerie2 => recette ? 'Objectif (au prorata)' : 'Engagé (visé)';
  String get libReste => recette ? 'Reste à recouvrer' : 'Reste à consommer';
  String get libBudget => recette ? 'Objectif' : 'Budget';

  List<double> moisConso = List.filled(12, 0);
  List<double> moisEngage = List.filled(12, 0);

  String titreBarres = '';
  String titreVolets = '';
  List<MapEntry<String, double>> barres = [];
  List<MapEntry<String, double>> volets = [];
  List<MapEntry<String, double>> resteParChapitre = [];

  List<String> chaleurLignes = [];
  Map<String, List<double>> chaleur = {};
  String titreChaleur = '';

  List<ClasseItem> classement = [];
  String titreClassement = '';

  List<Kpi> kpis = [];
  List<AlerteTableau> alertes = [];

  int nbDepassement = 0, nbSurEngage = 0, nbSeuil = 0;
  int mouvementsEnAttente = 0, fichesEnAttente = 0;

  DonneesTableauDeBord(this.exercice, this.totaux, this.codesStructures);

  bool get plusieursStructures => codesStructures.length > 1;
  int get lignesSousSurveillance => recette ? nbSousObjectif : nbDepassement + nbSurEngage + nbSeuil;

  // --- textes de la carte « à la une »
  String get eyebrow => 'EXERCICE ${exercice.annee}  ·  ${exercice.statutCycle.toUpperCase()}';

  String get titreHistoire {
    final n = lignesSousSurveillance;
    final pct = fmtPct(totaux.tauxConso, dec: 0);
    if (totaux.actuel <= 0) return 'Aucun budget notifié pour cet exercice : le suivi démarrera avec la notification.';
    if (recette) {
      return n == 0
          ? 'Objectif de recouvrement atteint à $pct. Toutes les lignes sont dans la cible.'
          : 'Objectif de recouvrement atteint à $pct. $n ligne${n > 1 ? 's' : ''} en retard sur l\'objectif.';
    }
    return n == 0
        ? 'Le budget est consommé à $pct. Toutes les lignes sont sous contrôle.'
        : 'Le budget est consommé à $pct. $n ligne${n > 1 ? 's' : ''} demande${n > 1 ? 'nt' : ''} votre attention.';
  }

  String get detailHistoire => recette
      ? 'Objectif ${fmtMontant(totaux.actuel)} $devise  ·  recouvré ${fmtMontant(totaux.consomme)}'
      : 'Budget actuel ${fmtMontant(totaux.actuel)} $devise  ·  engagé ${fmtMontant(totaux.engage)}  ·  consommé ${fmtMontant(totaux.consomme)}';
}

/// Calcule toutes les données du tableau de bord pour l'utilisateur connecté.
/// `structure` = '' pour toutes les structures visibles, sinon le code d'une structure.
DonneesTableauDeBord calculerTableauDeBord({
  required DepotDonnees depot,
  required Droits droits,
  required String idExercice,
  String structure = '',
  String budget = '', // '' = toutes les DÉPENSES ; sinon le code d'un budget (ex : BUD-REC)
}) {
  final calc = Calculateur(depot);
  final ex = depot.exercice(idExercice)!;
  final visibles = droits.structuresVisibles().map((s) => s.code).toList();
  final codes = (structure.isNotEmpty && visibles.contains(structure)) ? [structure] : visibles;
  final scope = codes.toSet();

  // Le choix « budget » décide aussi de la nature affichée : on ne mélange jamais recettes et dépenses.
  LigneParam? racine;
  for (final p in depot.nomenclatureDe(idExercice)) {
    if (p.niveau == Niveau.budget && p.codeBudget == budget && budget.isNotEmpty) racine = p;
  }
  final recette = racine?.estRecette ?? false;
  final sits = calc.situations(idExercice).values.where((s) {
    if (!scope.contains(s.ligne.codeStructure)) return false;
    if (budget.isEmpty) return !s.estRecette;
    return s.param?.codeBudget == budget;
  }).toList();
  final t = calc.totaux(sits);
  final d = DonneesTableauDeBord(ex, t, codes)
    ..recette = recette
    ..devise = depot.parametres.devise
    ..nomVue = budget.isEmpty ? 'Dépenses — tous les budgets' : (racine?.intitule ?? budget);
  for (final s in sits) {
    if (s.suiviQuantite) {
      d.nbrPrevu += s.qtePrevue;
      d.nbrRealise += s.qteRealisee;
      if (d.uniteNbr.isEmpty) d.uniteNbr = s.unite;
    }
  }
  // Le Nbr n'a de sens que pour UN budget (les unités diffèrent d'un budget à l'autre).
  if (budget.isEmpty) {
    d.nbrPrevu = 0;
    d.nbrRealise = 0;
    d.uniteNbr = '';
  }

  // --- alertes
  for (final s in sits) {
    switch (s.alerte) {
      case Alerte.depassement:
        d.nbDepassement++;
        break;
      case Alerte.surEngage:
        d.nbSurEngage++;
        break;
      case Alerte.seuil:
        d.nbSeuil++;
        break;
      case Alerte.sousObjectif:
        d.nbSousObjectif++;
        break;
    }
    if (s.estRecette && s.actuel > 0 && s.consomme >= s.actuel) d.nbObjectifAtteint++;
  }
  d.mouvementsEnAttente = recette ? 0 : depot.mouvements.where((m) {
    if (!m.enAttente) return false;
    if (depot.ligneBudget(m.ligneSource)?.idExercice != idExercice) return false;
    return scope.contains(m.structSource) || scope.contains(m.structCible);
  }).length;
  d.fichesEnAttente = recette
      ? 0
      : depot.engagements
          .where((e) => e.idExercice == idExercice && e.statutVisa == StatutVisa.enAttente && scope.contains(e.codeStructure))
          .length;

  // --- séries mensuelles
  final idsLignes = {for (final s in sits) s.ligne.id};
  d.moisConso = calc.consoParMois(idExercice, structures: scope, lignes: idsLignes);
  // 2e courbe : engagé (dépenses) ou objectif réparti sur 12 mois (recettes).
  d.moisEngage = recette
      ? List<double>.filled(12, t.actuel / 12)
      : calc.engageParMois(idExercice, structures: scope, lignes: idsLignes);

  String chapitre(SituationLigne s) => s.param?.codeChapitre ?? '';
  String nomChapitre(String code) {
    for (final p in depot.nomenclatureDe(idExercice)) {
      if (p.niveau == Niveau.chapitre && p.codeChapitre == code) {
        final i = p.intitule.indexOf(':');
        return i >= 0 ? p.intitule.substring(i + 1).trim() : p.intitule;
      }
    }
    return code;
  }

  String nomVolet(String code) {
    for (final p in depot.nomenclatureDe(idExercice)) {
      if (p.niveau == Niveau.budget && p.codeBudget == code) return p.intitule;
    }
    return code;
  }

  Map<String, double> somme(Iterable<SituationLigne> l, String Function(SituationLigne) cle, double Function(SituationLigne) val) {
    final m = <String, double>{};
    for (final s in l) {
      final k = cle(s);
      m[k] = (m[k] ?? 0) + val(s);
    }
    return m;
  }

  List<MapEntry<String, double>> tries(Map<String, double> m) =>
      m.entries.where((e) => e.value != 0).toList()..sort((a, b) => b.value.compareTo(a.value));

  // --- barres : consommation par structure (ou par ligne si une seule structure)
  if (d.plusieursStructures) {
    d.titreBarres = (recette ? 'Recouvrement par structure' : 'Consommation par structure');
    d.barres = tries(somme(sits, (s) => s.ligne.codeStructure, (s) => s.consomme));
  } else {
    d.titreBarres = (recette ? 'Recouvrement par ligne' : 'Consommation par ligne budgétaire');
    d.barres = tries(somme(sits, (s) => s.intitule, (s) => s.consomme));
  }

  // --- anneau : budget actuel par budget (ou par chapitre quand un seul budget est choisi)
  d.volets = budget.isEmpty
      ? tries(somme(sits, (s) => nomVolet(s.param?.codeBudget ?? ''), (s) => s.actuel))
      : tries(somme(sits, (s) => nomChapitre(chapitre(s)), (s) => s.actuel));
  d.titreVolets = budget.isEmpty ? 'Répartition par budget' : 'Répartition par chapitre';

  // --- reste à consommer par chapitre
  d.resteParChapitre = tries(somme(sits, (s) => nomChapitre(chapitre(s)), (s) => s.reste));

  // --- carte thermique : structure × mois (ou chapitre × mois pour une seule structure)
  if (d.plusieursStructures) {
    d.titreChaleur = (recette ? 'Recouvrement par structure et par mois' : 'Consommation par structure et par mois');
    for (final c in codes) {
      final m = calc.consoParMois(idExercice, structures: {c}, lignes: idsLignes);
      if (m.any((v) => v > 0)) {
        d.chaleurLignes.add(c);
        d.chaleur[c] = m;
      }
    }
  } else {
    d.titreChaleur = (recette ? 'Recouvrement par chapitre et par mois' : 'Consommation par chapitre et par mois');
    final parLigne = <String, String>{for (final s in sits) s.ligne.id: nomChapitre(chapitre(s))};
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee || !scope.contains(o.codeStructure)) continue;
      if (!idsLignes.contains(o.idLigneBud)) continue;
      final nom = parLigne[o.idLigneBud];
      final mois = (o.date?.month ?? numeroMois(o.mois)) - 1;
      if (nom == null || mois < 0 || mois > 11) continue;
      d.chaleur.putIfAbsent(nom, () => List<double>.filled(12, 0))[mois] += o.montant;
    }
    d.chaleurLignes = d.chaleur.keys.toList();
  }

  // --- classement top 5
  if (d.plusieursStructures) {
    d.titreClassement = 'Classement des structures (${recette ? 'recouvré' : 'consommé'})';
    final lignes = <ClasseItem>[];
    for (final c in codes) {
      final tc = calc.totaux(sits.where((s) => s.ligne.codeStructure == c));
      if (tc.consomme > 0) lignes.add(ClasseItem(c, tc.consomme, tc.tauxConso));
    }
    lignes.sort((a, b) => b.consomme.compareTo(a.consomme));
    d.classement = lignes.take(5).toList();
  } else {
    d.titreClassement = 'Classement des lignes (${recette ? 'recouvré' : 'consommé'})';
    final l = sits.where((s) => s.consomme > 0).toList()..sort((a, b) => b.consomme.compareTo(a.consomme));
    d.classement = [for (final s in l.take(5)) ClasseItem(s.intitule, s.consomme, s.tauxConso)];
  }

  // --- indicateurs
  List<double> cumul(List<double> v) {
    var a = 0.0;
    return [for (final x in v) a += x];
  }

  final aujourdhuiMois = ex.enExecution ? DateTime.now().month : 12;
  List<double> jusquAuMois(List<double> v) => v.take(aujourdhuiMois.clamp(1, 12).toInt()).toList();
  final net = t.reamenag + t.transfert;

  final nbr = d.uniteNbr.isEmpty
      ? ''
      : '${fmtCompact(d.nbrRealise)} / ${fmtCompact(d.nbrPrevu)} ${d.uniteNbr}';

  if (recette) {
    // RECETTES : objectif, recouvré, taux de réalisation. Pas d'engagement ni de mouvement.
    final attendu = t.actuel * calc.moisEcoules(ex) / 12;
    d.kpis = [
      Kpi(
        titre: 'Objectif notifié',
        valeur: fmtCompact(t.notifie),
        icone: 'money',
        courbe: jusquAuMois(cumul(d.moisEngage)),
        puce: '${t.lignes} lignes',
      ),
      Kpi(
        titre: 'Recouvré',
        valeur: fmtCompact(t.consomme),
        icone: 'chart',
        courbe: jusquAuMois(cumul(d.moisConso)),
        puce: 'Attendu à ce jour ${fmtCompact(attendu)}',
        bon: t.consomme >= attendu * depot.parametres.nombre(Cle.seuilRecette),
      ),
      Kpi(
        titre: 'Taux de réalisation',
        valeur: fmtPct(t.tauxConso, dec: 0),
        icone: 'percent',
        anneau: t.tauxConso.clamp(0.0, 1.0).toDouble(),
        puce: 'de l\'objectif annuel',
      ),
      Kpi(
        titre: 'Reste à recouvrer',
        valeur: fmtCompact(t.reste < 0 ? 0 : t.reste),
        icone: 'wallet',
        anneau: t.actuel <= 0 ? 0.0 : ((t.reste < 0 ? 0 : t.reste) / t.actuel).clamp(0.0, 1.0).toDouble(),
        puce: t.reste < 0 ? 'Objectif dépassé de ${fmtCompact(-t.reste)}' : 'Sur ${fmtCompact(t.actuel)}',
        bon: t.reste <= 0 ? true : null,
      ),
      Kpi(
        titre: d.uniteNbr.isEmpty ? 'Lignes atteintes' : d.uniteNbr,
        valeur: d.uniteNbr.isEmpty ? '${d.nbObjectifAtteint}' : fmtCompact(d.nbrRealise),
        icone: 'records',
        anneau: d.uniteNbr.isEmpty || d.nbrPrevu <= 0 ? null : (d.nbrRealise / d.nbrPrevu).clamp(0.0, 1.0).toDouble(),
        puce: d.uniteNbr.isEmpty ? 'objectif atteint' : 'sur ${fmtCompact(d.nbrPrevu)} prévus',
      ),
      Kpi(
        titre: 'Lignes sous objectif',
        valeur: '${d.nbSousObjectif}',
        icone: 'alert',
        puce: d.nbSousObjectif == 0 ? 'Tout est dans la cible' : 'Voir la page Budget',
        bon: d.nbSousObjectif == 0,
      ),
    ];
    d.alertes = [
      AlerteTableau(d.nbSousObjectif > 0 ? 1 : 0,
          d.nbSousObjectif > 0 ? '${d.nbSousObjectif} ligne(s) sous l\'objectif au prorata' : 'Aucune ligne sous objectif'),
      AlerteTableau(0, '${d.nbObjectifAtteint} ligne(s) ont atteint leur objectif annuel'),
      AlerteTableau(0, nbr.isEmpty ? 'Suivi en montant uniquement' : 'Nombre : $nbr'),
      const AlerteTableau(0, 'Pas d\'engagement ni de mouvement pour les recettes'),
    ];
    return d;
  }

  d.kpis = [
    Kpi(
      titre: 'Budget notifié',
      valeur: fmtCompact(t.notifie),
      icone: 'money',
      courbe: jusquAuMois(cumul(d.moisConso)),
      puce: '${t.lignes} lignes',
    ),
    Kpi(
      titre: 'Budget actuel',
      valeur: fmtCompact(t.actuel),
      icone: 'chart',
      courbe: jusquAuMois(cumul(d.moisEngage)),
      puce: net == 0 ? 'Aucun mouvement validé' : '${net > 0 ? '+' : ''}${fmtCompact(net)} de mouvements',
      bon: net == 0 ? null : net > 0,
    ),
    Kpi(
      titre: 'Engagé (visé)',
      valeur: fmtCompact(t.engage),
      icone: 'records',
      anneau: t.tauxEngage.clamp(0.0, 1.0).toDouble(),
      puce: '${fmtPct(t.tauxEngage, dec: 0)} du budget',
    ),
    Kpi(
      titre: 'Consommé',
      valeur: fmtCompact(t.consomme),
      icone: 'percent',
      anneau: t.tauxConso.clamp(0.0, 1.0).toDouble(),
      puce: nbr.isEmpty ? '${fmtPct(t.tauxConso, dec: 0)} du budget' : '${fmtPct(t.tauxConso, dec: 0)} · $nbr',
      bon: t.tauxConso < ex.seuilAlerte,
    ),
    Kpi(
      titre: 'Reste à consommer',
      valeur: fmtCompact(t.reste),
      icone: 'wallet',
      anneau: t.actuel <= 0 ? 0.0 : (t.reste / t.actuel).clamp(0.0, 1.0).toDouble(),
      puce: 'Dispo. engagement ${fmtCompact(t.dispoEngagement)}',
    ),
    Kpi(
      titre: 'Lignes sous surveillance',
      valeur: '${d.lignesSousSurveillance}',
      icone: 'alert',
      puce: d.lignesSousSurveillance == 0 ? 'Tout est sous contrôle' : 'Voir la page Budget',
      bon: d.lignesSousSurveillance == 0,
    ),
  ];

  d.alertes = [
    AlerteTableau(d.nbDepassement > 0 ? 2 : 0,
        d.nbDepassement > 0 ? '${d.nbDepassement} ligne(s) en dépassement de budget' : 'Aucun dépassement de budget'),
    AlerteTableau(d.nbSurEngage > 0 ? 2 : 0,
        d.nbSurEngage > 0 ? '${d.nbSurEngage} ligne(s) sur-engagée(s)' : 'Aucun sur-engagement'),
    AlerteTableau(d.nbSeuil > 0 ? 1 : 0,
        d.nbSeuil > 0
            ? '${d.nbSeuil} ligne(s) au-delà du seuil de ${fmtPct(ex.seuilAlerte, dec: 0)}'
            : 'Aucune ligne au-delà du seuil de ${fmtPct(ex.seuilAlerte, dec: 0)}'),
    AlerteTableau(
        (d.mouvementsEnAttente + d.fichesEnAttente) > 0 ? 1 : 0,
        (d.mouvementsEnAttente + d.fichesEnAttente) > 0
            ? '${d.mouvementsEnAttente} mouvement(s) à valider · ${d.fichesEnAttente} fiche(s) à viser'
            : 'Aucune validation en attente'),
  ];
  return d;
}
