// Tests des règles métier. Lancer avec :  flutter test
// Chaque test décrit une règle de gestion de ton fichier Excel.

import 'package:flutter_test/flutter_test.dart';
import 'package:tableur_pro/config/valeurs.dart';
import 'package:tableur_pro/data/csv.dart';
import 'package:tableur_pro/data/depot.dart';
import 'package:tableur_pro/domain/calculateur.dart';
import 'package:tableur_pro/domain/entites.dart';
import 'package:tableur_pro/domain/service_budget.dart';

/// Petit jeu de données : 2 structures, 1 ligne imputable, 2 lignes de budget.
DepotDonnees depotDeTest() {
  return DepotDonnees(
    utilisateurs: [
      Utilisateur(id: 'U1', matricule: 'M1', nom: 'Admin Budget', email: '', role: Roles.admin,
          typeStructure: TypeStructure.dg, codeStructure: 'DG', departement: 'Budget', statut: 'Actif'),
      Utilisateur(id: 'U2', matricule: 'M2', nom: 'Agent Agence', email: '', role: Roles.utilisateur,
          typeStructure: TypeStructure.agence, codeStructure: 'AW-16', departement: 'Budget', statut: 'Actif'),
    ],
    structures: [
      Structure(code: 'DG', nom: 'Direction Générale', type: TypeStructure.dg, zone: '', wilaya: '',
          voletExploitation: true, voletMetier: 'DG', statut: 'Active'),
      Structure(code: 'AW-16', nom: 'Agence Alger', type: TypeStructure.agence, zone: '', wilaya: '',
          voletExploitation: true, voletMetier: 'Agences', statut: 'Active'),
    ],
    tables: [
      for (final c in [
        CodeTable.engagement, CodeTable.execExploitation, CodeTable.execRecouvrement, CodeTable.mouvement, CodeTable.budget
      ])
        TableMeta(id: 'T-$c', code: c, nom: c, volet: '', perimetre: Perimetre.dgEtAgences, statut: 'Active'),
    ],
    permissions: [],
    exercices: [
      Exercice(id: 'EX', annee: 2026, libelle: '', statutCycle: Cycle.enExecution,
          autoriserSaisieAgences: false, seuilAlerte: 0.85, notes: ''),
    ],
    nomenclature: [
      LigneParam(id: 'P1', idExercice: 'EX', niveau: Niveau.article, idParent: '', codeBudget: 'B',
          codeChapitre: 'C', codeRubrique: 'R', codeArticle: 'A1', codeSousArticle: '',
          intitule: 'Loyers', perimetre: Perimetre.dgEtAgences, modeSuivi: ModeSuivi.mensuel,
          estImputable: true, ficheEngagement: true, statutN1N: StatutN1N.reconduit),
    ],
    budgets: [
      LigneBudget(id: 'LB-DG', idExercice: 'EX', codeStructure: 'DG', idLigneParam: 'P1',
          realiseN1: 0, demande: 0, notifie: 1000),
      LigneBudget(id: 'LB-AW', idExercice: 'EX', codeStructure: 'AW-16', idLigneParam: 'P1',
          realiseN1: 0, demande: 0, notifie: 500),
    ],
    mouvements: [],
    engagements: [],
    operations: [],
  );
}

Mouvement mvt(String type, String src, String cib, double montant) => Mouvement(
      id: '', type: type, dateDemande: DateTime(2026, 3, 1), structSource: '', ligneSource: src,
      structCible: '', ligneCible: cib, montant: montant, motif: 'test', statut: StatutMouvement.enAttente);

void main() {
  late DepotDonnees depot;
  late ServiceBudget service;
  late Utilisateur admin;
  late Utilisateur agent;

  setUp(() {
    depot = depotDeTest();
    service = ServiceBudget(depot, horloge: () => DateTime(2026, 6, 1));
    admin = depot.utilisateur('U1')!;
    agent = depot.utilisateur('U2')!;
  });

  test('un mouvement en attente ne change pas le budget actuel', () {
    expect(service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-DG', 'LB-AW', 200), admin), isEmpty);
    final s = Calculateur(depot).situations('EX');
    expect(s['LB-DG']!.actuel, 1000);
    expect(s['LB-AW']!.actuel, 500);
  });

  test('un mouvement validé modifie les deux lignes', () {
    service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-DG', 'LB-AW', 200), admin);
    final m = depot.mouvements.single;
    expect(service.validerMouvement(m, admin), isEmpty);
    final s = Calculateur(depot).situations('EX');
    expect(s['LB-DG']!.actuel, 800);
    expect(s['LB-AW']!.actuel, 700);
    expect(s['LB-AW']!.transfert, 200);
  });

  test('un mouvement rejeté n\'a aucun effet', () {
    service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-DG', 'LB-AW', 200), admin);
    expect(service.rejeterMouvement(depot.mouvements.single, admin), isEmpty);
    expect(Calculateur(depot).situations('EX')['LB-DG']!.actuel, 1000);
  });

  test('un réaménagement entre deux structures est refusé', () {
    final err = service.creerMouvement(mvt(TypeMouvement.reamenagement, 'LB-DG', 'LB-AW', 100), admin);
    expect(err, isNotEmpty);
    expect(depot.mouvements, isEmpty);
  });

  test('un transfert dans la même structure est refusé', () {
    // Deuxième ligne de la structure DG pour avoir deux lignes dans la même structure.
    depot.budgets.add(LigneBudget(id: 'LB-DG2', idExercice: 'EX', codeStructure: 'DG',
        idLigneParam: 'P1', realiseN1: 0, demande: 0, notifie: 300));
    final err = service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-DG', 'LB-DG2', 100), admin);
    expect(err, isNotEmpty);
  });

  test('on ne peut pas déplacer plus que le disponible', () {
    final err = service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-AW', 'LB-DG', 9999), admin);
    expect(err, isNotEmpty);
  });

  test('un utilisateur sans habilitation ne peut pas valider', () {
    service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-DG', 'LB-AW', 100), admin);
    expect(service.validerMouvement(depot.mouvements.single, agent), isNotEmpty);
  });

  test('un utilisateur sans permission ne peut pas créer de mouvement', () {
    expect(service.creerMouvement(mvt(TypeMouvement.transfert, 'LB-AW', 'LB-DG', 50), agent), isNotEmpty);
  });

  test('seul un engagement visé compte dans l\'engagé', () {
    final e = Engagement(numero: '', idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-DG',
        date: DateTime(2026, 2, 1), objet: 'Bail', montant: 600, statutVisa: StatutVisa.enAttente);
    expect(service.creerEngagement(e, admin), isEmpty);
    expect(Calculateur(depot).situations('EX')['LB-DG']!.engage, 0);
    expect(service.viserEngagement(e, admin), isEmpty);
    expect(Calculateur(depot).situations('EX')['LB-DG']!.engage, 600);
  });

  test('le visa est refusé si la ligne serait sur-engagée', () {
    final e = Engagement(numero: '', idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-AW',
        date: DateTime(2026, 2, 1), objet: 'Trop gros', montant: 900, statutVisa: StatutVisa.enAttente);
    service.creerEngagement(e, admin);
    expect(service.viserEngagement(e, admin), isNotEmpty);
    expect(e.statutVisa, StatutVisa.enAttente);
  });

  test('une opération doit s\'appuyer sur une fiche visée et ne pas la dépasser', () {
    final e = Engagement(numero: '', idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-DG',
        date: DateTime(2026, 2, 1), objet: 'Bail', montant: 400, statutVisa: StatutVisa.enAttente);
    service.creerEngagement(e, admin);
    Operation op(double montant, String fiche) => Operation(id: '', codeTable: CodeTable.execExploitation,
        idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-DG', numFiche: fiche,
        date: DateTime(2026, 3, 15), mois: '', libelle: 'Paiement', montant: montant,
        statut: StatutOperation.comptabilise);

    // fiche pas encore visée -> refus
    expect(service.creerOperation(op(100, e.numero), admin), isNotEmpty);
    service.viserEngagement(e, admin);
    // sans fiche alors que la ligne l'exige -> refus
    expect(service.creerOperation(op(100, ''), admin), isNotEmpty);
    // fiche visée -> accepté, et le mois est calculé
    expect(service.creerOperation(op(300, e.numero), admin), isEmpty);
    expect(depot.operations.single.mois, 'Mars');
    // dépasse la fiche (300 + 200 > 400) -> refus
    expect(service.creerOperation(op(200, e.numero), admin), isNotEmpty);
    expect(Calculateur(depot).situations('EX')['LB-DG']!.consomme, 300);
  });

  test('les alertes suivent la formule du fichier Excel', () {
    final e = Engagement(numero: 'FE-1', idExercice: 'EX', codeStructure: 'AW-16', idLigneBud: 'LB-AW',
        date: DateTime(2026, 2, 1), objet: 'x', montant: 450, statutVisa: StatutVisa.vise);
    depot.engagements.add(e);
    depot.operations.add(Operation(id: 'O1', codeTable: CodeTable.execExploitation, idExercice: 'EX',
        codeStructure: 'AW-16', idLigneBud: 'LB-AW', numFiche: 'FE-1', date: DateTime(2026, 3, 1),
        mois: 'Mars', libelle: 'x', montant: 440, statut: StatutOperation.comptabilise));
    // 440 / 500 = 88 % >= 85 %
    expect(Calculateur(depot).situations('EX')['LB-AW']!.alerte, Alerte.seuil);
    // une opération annulée ne compte pas
    depot.operations.single.statut = StatutOperation.annule;
    expect(Calculateur(depot).situations('EX')['LB-AW']!.consomme, 0);
    expect(Calculateur(depot).situations('EX')['LB-AW']!.alerte, Alerte.ok);
  });

  test('lecture CSV : séparateur point-virgule, guillemets et BOM', () {
    final l = lireCsv('﻿A;B\n1;"x;y"\n2;"dit ""oui"""\n');
    expect(l.length, 2);
    expect(l[0]['B'], 'x;y');
    expect(l[1]['B'], 'dit "oui"');
  });

  // ------------------------------------------------------ recettes, Nbr, mode par structure

  /// Ajoute un budget de RECETTES (recouvrement) suivi en nombre, pour DG.
  void ajouterRecette() {
    depot.nomenclature.add(LigneParam(id: 'PR', idExercice: 'EX', niveau: Niveau.article, idParent: '',
        codeBudget: 'REC', codeChapitre: 'C', codeRubrique: 'R', codeArticle: 'AR', codeSousArticle: '',
        intitule: 'Recouvrement', perimetre: Perimetre.dgEtAgences, modeSuivi: ModeSuivi.mensuel,
        estImputable: true, ficheEngagement: false, statutN1N: StatutN1N.reconduit,
        nature: Nature.recette, suiviQuantite: true, uniteQuantite: 'Dossiers recouvrés'));
    depot.budgets.add(LigneBudget(id: 'LB-REC', idExercice: 'EX', codeStructure: 'DG', idLigneParam: 'PR',
        realiseN1: 0, demande: 0, notifie: 1200, quantitePrevue: 12));
  }

  test('une recette ne peut pas être engagée ni déplacée', () {
    ajouterRecette();
    final e = Engagement(numero: '', idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-REC',
        date: DateTime(2026, 2, 1), objet: 'x', montant: 100, statutVisa: StatutVisa.enAttente);
    expect(service.creerEngagement(e, admin), isNotEmpty);
    expect(service.creerMouvement(mvt(TypeMouvement.reamenagement, 'LB-REC', 'LB-DG', 10), admin), isNotEmpty);
  });

  test('une recette se réalise sans fiche, avec un nombre, et peut dépasser l\'objectif', () {
    ajouterRecette();
    Operation op(double montant, double qte) => Operation(id: '', codeTable: CodeTable.execRecouvrement,
        idExercice: 'EX', codeStructure: '', idLigneBud: 'LB-REC', numFiche: '',
        date: DateTime(2026, 2, 10), mois: '', libelle: 'Recouvrement', montant: montant,
        quantite: qte, statut: StatutOperation.comptabilise);
    expect(service.creerOperation(op(1000, 8), admin), isEmpty);
    expect(service.creerOperation(op(500, 5), admin), isEmpty); // 1500 > objectif 1200 : accepté
    final s = Calculateur(depot).situations('EX')['LB-REC']!;
    expect(s.consomme, 1500);
    expect(s.qteRealisee, 13);
    expect(s.alerte, Alerte.ok);
  });

  test('recette en retard sur l\'objectif au prorata des mois écoulés', () {
    ajouterRecette();
    depot.operations.add(Operation(id: 'O1', codeTable: CodeTable.execRecouvrement, idExercice: 'EX',
        codeStructure: 'DG', idLigneBud: 'LB-REC', numFiche: '', date: DateTime(2026, 1, 5), mois: 'Janvier',
        libelle: 'x', montant: 100, statut: StatutOperation.comptabilise));
    // juin : 6 mois écoulés -> attendu 600, seuil 80 % = 480 ; recouvré 100 -> SOUS OBJECTIF
    final calc = Calculateur(depot, horloge: () => DateTime(2026, 6, 1));
    expect(calc.situations('EX')['LB-REC']!.alerte, Alerte.sousObjectif);
  });

  test('le mois n\'est renseigné que pour les lignes suivies par mois (choix par structure)', () {
    final lb = depot.ligneBudget('LB-DG')!;
    Operation op() => Operation(id: '', codeTable: CodeTable.execExploitation, idExercice: 'EX',
        codeStructure: '', idLigneBud: 'LB-DG', numFiche: '', date: DateTime(2026, 4, 3), mois: '',
        libelle: 'Eau', montant: 10, statut: StatutOperation.comptabilise);
    depot.nomenclature.first.ficheEngagement = false;
    lb.modeSuivi = ModeSuivi.annuel; // cette structure suit la ligne par année
    expect(service.creerOperation(op(), admin), isEmpty);
    expect(depot.operations.last.mois, '');
    lb.modeSuivi = ''; // retour au mode de la nomenclature : mensuel
    expect(service.creerOperation(op(), admin), isEmpty);
    expect(depot.operations.last.mois, 'Avril');
  });
}
