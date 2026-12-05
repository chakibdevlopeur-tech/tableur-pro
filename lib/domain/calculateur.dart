// Calculs budgétaires : ce sont les colonnes "(Auto)" de ta feuille Budget_Structure.
//
// DÉPENSES (fonctionnement, équipement, formation, financement) :
//   Budget actuel     = Budget notifié + Réaménagements nets + Transferts nets
//   Engagé            = somme des fiches d'engagement visées
//   Consommé          = somme des opérations comptabilisées
//   Dispo engagement  = Budget actuel - Engagé
//   Reste à consommer = Budget actuel - Consommé
//
// RECETTES (recouvrement) : le « budget actuel » est l'OBJECTIF, le « consommé » est le
// montant RECOUVRÉ (réalisé). Pas d'engagement ni de mouvement. Le reste est le « reste à
// recouvrer » (négatif = objectif dépassé, c'est bon signe).
//
// Les mouvements ne comptent que s'ils sont "Validé" (règle métier).
// On n'additionne JAMAIS des dépenses et des recettes (voir Totaux).

import '../config/valeurs.dart';
import '../data/depot.dart';
import '../data/parametres.dart';
import 'entites.dart';

class SituationLigne {
  final LigneBudget ligne;
  final LigneParam? param;
  final double notifie, reamenag, transfert, engage, consomme;
  final double qteRealisee;
  final double seuil; // ex 0.85 (dépenses)
  final double seuilRecette; // ex 0.8 (recettes : part minimale de l'objectif au prorata du temps)
  final int moisEcoules; // 0..12
  SituationLigne({
    required this.ligne,
    required this.param,
    required this.notifie,
    required this.reamenag,
    required this.transfert,
    required this.engage,
    required this.consomme,
    required this.qteRealisee,
    required this.seuil,
    required this.seuilRecette,
    required this.moisEcoules,
  });

  bool get estRecette => param?.estRecette ?? false;
  bool get suiviQuantite => param?.suiviQuantite ?? false;
  String get unite => param?.uniteQuantite ?? '';
  double get qtePrevue => ligne.quantitePrevue;
  double get tauxQuantite => qtePrevue <= 0 ? 0 : qteRealisee / qtePrevue;

  double get actuel => notifie + reamenag + transfert;
  double get dispoEngagement => estRecette ? 0 : actuel - engage;
  double get reste => actuel - consomme;
  double get tauxConso => actuel <= 0 ? 0 : consomme / actuel;
  double get tauxEngage => actuel <= 0 ? 0 : engage / actuel;
  String get intitule => param?.intitule ?? ligne.idLigneParam;
  String get codeLigne => param?.code ?? '';

  /// Mois de l'exercice déjà écoulés, pour juger une recette au prorata.
  double get objectifAttendu => actuel * moisEcoules / 12;

  /// Même ordre de priorité que ta formule Excel pour les dépenses.
  String get alerte {
    if (estRecette) {
      if (actuel > 0 && consomme < seuilRecette * objectifAttendu) return Alerte.sousObjectif;
      return Alerte.ok;
    }
    if (reste < 0) return Alerte.depassement;
    if (dispoEngagement < 0) return Alerte.surEngage;
    if (actuel > 0 && consomme >= seuil * actuel) return Alerte.seuil;
    return Alerte.ok;
  }

  /// Vrai si la ligne demande l'attention (quelle que soit sa nature).
  bool get sousSurveillance => alerte != Alerte.ok;
}

/// Totaux d'un ensemble de lignes. À n'utiliser que sur des lignes de MÊME nature
/// (toutes des dépenses, ou toutes des recettes).
class Totaux {
  double demande = 0, notifie = 0, reamenag = 0, transfert = 0, actuel = 0;
  double engage = 0, consomme = 0, realiseN1 = 0;
  double qtePrevue = 0, qteRealisee = 0;
  int lignes = 0;

  double get dispoEngagement => actuel - engage;
  double get reste => actuel - consomme;
  double get tauxConso => actuel <= 0 ? 0 : consomme / actuel;
  double get tauxEngage => actuel <= 0 ? 0 : engage / actuel;
  double get tauxQuantite => qtePrevue <= 0 ? 0 : qteRealisee / qtePrevue;

  void ajouter(SituationLigne s) {
    demande += s.ligne.demande;
    realiseN1 += s.ligne.realiseN1;
    notifie += s.notifie;
    reamenag += s.reamenag;
    transfert += s.transfert;
    actuel += s.actuel;
    engage += s.engage;
    consomme += s.consomme;
    if (s.suiviQuantite) {
      qtePrevue += s.qtePrevue;
      qteRealisee += s.qteRealisee;
    }
    lignes++;
  }
}

class Calculateur {
  final DepotDonnees depot;
  final DateTime Function() maintenant;
  Calculateur(this.depot, {DateTime Function()? horloge}) : maintenant = horloge ?? DateTime.now;

  /// Mois écoulés de l'exercice (12 si l'exercice est terminé ou clôturé).
  int moisEcoules(Exercice ex) {
    if (ex.cloture) return 12;
    final n = maintenant();
    if (ex.annee < n.year) return 12;
    if (ex.annee > n.year) return 0;
    return n.month;
  }

  /// Situation de toutes les lignes budgétaires d'un exercice (clé = ID_Ligne_Bud).
  Map<String, SituationLigne> situations(String idExercice) {
    final ex = depot.exercice(idExercice);
    final seuil = ex?.seuilAlerte ?? depot.parametres.nombre(Cle.seuilAlerteDefaut);
    final seuilRecette = depot.parametres.nombre(Cle.seuilRecette);
    final mois = ex == null ? 12 : moisEcoules(ex);

    final reamenag = <String, double>{};
    final transfert = <String, double>{};
    for (final m in depot.mouvements) {
      if (!m.valide) continue; // seuls les mouvements validés ont un effet
      final cible = m.type == TypeMouvement.reamenagement ? reamenag : transfert;
      cible[m.ligneCible] = (cible[m.ligneCible] ?? 0) + m.montant;
      cible[m.ligneSource] = (cible[m.ligneSource] ?? 0) - m.montant;
    }

    final engage = <String, double>{};
    for (final e in depot.engagements) {
      if (e.idExercice != idExercice || !e.vise) continue;
      engage[e.idLigneBud] = (engage[e.idLigneBud] ?? 0) + e.montant;
    }

    final consomme = <String, double>{};
    final quantite = <String, double>{};
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee) continue;
      consomme[o.idLigneBud] = (consomme[o.idLigneBud] ?? 0) + o.montant;
      quantite[o.idLigneBud] = (quantite[o.idLigneBud] ?? 0) + o.quantite;
    }

    final res = <String, SituationLigne>{};
    for (final b in depot.budgets) {
      if (b.idExercice != idExercice) continue;
      res[b.id] = SituationLigne(
        ligne: b,
        param: depot.ligneParam(b.idLigneParam),
        notifie: b.notifie,
        reamenag: reamenag[b.id] ?? 0,
        transfert: transfert[b.id] ?? 0,
        engage: engage[b.id] ?? 0,
        consomme: consomme[b.id] ?? 0,
        qteRealisee: quantite[b.id] ?? 0,
        seuil: seuil,
        seuilRecette: seuilRecette,
        moisEcoules: mois,
      );
    }
    return res;
  }

  /// Totaux d'une liste de situations (de même nature).
  Totaux totaux(Iterable<SituationLigne> l) {
    final t = Totaux();
    for (final s in l) {
      t.ajouter(s);
    }
    return t;
  }

  /// Consommation (ou réalisé) par mois : 12 valeurs, janvier à décembre.
  /// Filtres facultatifs : structures, une ligne précise, ou un ensemble de lignes.
  List<double> consoParMois(String idExercice,
      {Set<String>? structures, String? idLigneBud, Set<String>? lignes}) {
    final r = List<double>.filled(12, 0);
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee) continue;
      if (structures != null && !structures.contains(o.codeStructure)) continue;
      if (idLigneBud != null && o.idLigneBud != idLigneBud) continue;
      if (lignes != null && !lignes.contains(o.idLigneBud)) continue;
      final m = o.date?.month ?? numeroMois(o.mois);
      if (m >= 1 && m <= 12) r[m - 1] += o.montant;
    }
    return r;
  }

  /// Nombre réalisé par mois (pour les lignes suivies en nombre).
  List<double> quantiteParMois(String idExercice, {Set<String>? lignes}) {
    final r = List<double>.filled(12, 0);
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee) continue;
      if (lignes != null && !lignes.contains(o.idLigneBud)) continue;
      final m = o.date?.month ?? numeroMois(o.mois);
      if (m >= 1 && m <= 12) r[m - 1] += o.quantite;
    }
    return r;
  }

  /// Engagements visés par mois (selon la date de l'engagement).
  List<double> engageParMois(String idExercice, {Set<String>? structures, Set<String>? lignes}) {
    final r = List<double>.filled(12, 0);
    for (final e in depot.engagements) {
      if (e.idExercice != idExercice || !e.vise) continue;
      if (structures != null && !structures.contains(e.codeStructure)) continue;
      if (lignes != null && !lignes.contains(e.idLigneBud)) continue;
      final m = e.date?.month ?? 0;
      if (m >= 1 && m <= 12) r[m - 1] += e.montant;
    }
    return r;
  }
}
