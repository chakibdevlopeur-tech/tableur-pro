// Calculs budgétaires : ce sont les colonnes "(Auto)" de ta feuille Budget_Structure.
//
//   Budget actuel     = Budget notifié + Réaménagements nets + Transferts nets
//   Engagé            = somme des fiches d'engagement visées
//   Consommé          = somme des opérations comptabilisées
//   Dispo engagement  = Budget actuel - Engagé
//   Reste à consommer = Budget actuel - Consommé
//
// Les mouvements ne comptent que s'ils sont "Validé" (règle métier).

import '../config/valeurs.dart';
import '../data/depot.dart';
import 'entites.dart';

class SituationLigne {
  final LigneBudget ligne;
  final LigneParam? param;
  final double notifie, reamenag, transfert, engage, consomme;
  final double seuil; // ex 0.85
  SituationLigne({
    required this.ligne,
    required this.param,
    required this.notifie,
    required this.reamenag,
    required this.transfert,
    required this.engage,
    required this.consomme,
    required this.seuil,
  });

  double get actuel => notifie + reamenag + transfert;
  double get dispoEngagement => actuel - engage;
  double get reste => actuel - consomme;
  double get tauxConso => actuel <= 0 ? 0 : consomme / actuel;
  double get tauxEngage => actuel <= 0 ? 0 : engage / actuel;
  String get intitule => param?.intitule ?? ligne.idLigneParam;
  String get codeLigne => param?.code ?? '';

  /// Même ordre de priorité que ta formule Excel.
  String get alerte {
    if (reste < 0) return Alerte.depassement;
    if (dispoEngagement < 0) return Alerte.surEngage;
    if (actuel > 0 && consomme >= seuil * actuel) return Alerte.seuil;
    return Alerte.ok;
  }
}

/// Totaux d'un ensemble de lignes.
class Totaux {
  double demande = 0, notifie = 0, reamenag = 0, transfert = 0, actuel = 0;
  double engage = 0, consomme = 0, realiseN1 = 0;
  int lignes = 0;

  double get dispoEngagement => actuel - engage;
  double get reste => actuel - consomme;
  double get tauxConso => actuel <= 0 ? 0 : consomme / actuel;
  double get tauxEngage => actuel <= 0 ? 0 : engage / actuel;

  void ajouter(SituationLigne s) {
    demande += s.ligne.demande;
    realiseN1 += s.ligne.realiseN1;
    notifie += s.notifie;
    reamenag += s.reamenag;
    transfert += s.transfert;
    actuel += s.actuel;
    engage += s.engage;
    consomme += s.consomme;
    lignes++;
  }
}

class Calculateur {
  final DepotDonnees depot;
  Calculateur(this.depot);

  /// Situation de toutes les lignes budgétaires d'un exercice (clé = ID_Ligne_Bud).
  Map<String, SituationLigne> situations(String idExercice) {
    final ex = depot.exercice(idExercice);
    final seuil = ex?.seuilAlerte ?? 0.85;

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
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee) continue;
      consomme[o.idLigneBud] = (consomme[o.idLigneBud] ?? 0) + o.montant;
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
        seuil: seuil,
      );
    }
    return res;
  }

  /// Totaux d'une liste de situations.
  Totaux totaux(Iterable<SituationLigne> l) {
    final t = Totaux();
    for (final s in l) {
      t.ajouter(s);
    }
    return t;
  }

  /// Consommation par mois (12 valeurs, janvier à décembre).
  List<double> consoParMois(String idExercice, {Set<String>? structures, String? idLigneBud}) {
    final r = List<double>.filled(12, 0);
    for (final o in depot.operations) {
      if (o.idExercice != idExercice || !o.comptabilisee) continue;
      if (structures != null && !structures.contains(o.codeStructure)) continue;
      if (idLigneBud != null && o.idLigneBud != idLigneBud) continue;
      final m = o.date?.month ?? numeroMois(o.mois);
      if (m >= 1 && m <= 12) r[m - 1] += o.montant;
    }
    return r;
  }

  /// Engagements visés par mois (selon la date de l'engagement).
  List<double> engageParMois(String idExercice, {Set<String>? structures}) {
    final r = List<double>.filled(12, 0);
    for (final e in depot.engagements) {
      if (e.idExercice != idExercice || !e.vise) continue;
      if (structures != null && !structures.contains(e.codeStructure)) continue;
      final m = e.date?.month ?? 0;
      if (m >= 1 && m <= 12) r[m - 1] += e.montant;
    }
    return r;
  }
}
