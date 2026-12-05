#!/usr/bin/env python3
"""Génère les CSV de démonstration du dossier assets/donnees/.

Les lignes de ton fichier Excel (modele-budget-complet-v4.xlsx) sont reprises telles quelles ;
des lignes fictives sont ajoutées autour pour que le tableau de bord ait de quoi s'afficher.
Tu n'as PAS besoin de ce script pour utiliser l'application : les CSV générés sont déjà fournis.
Pour relancer :  python3 outils/generer_donnees_demo.py
"""
import csv
import os
import random

SORTIE = os.path.join(os.path.dirname(__file__), '..', 'assets', 'donnees')
os.makedirs(SORTIE, exist_ok=True)
rnd = random.Random(2026)


def ecrire(nom, entetes, lignes):
    with open(os.path.join(SORTIE, nom + '.csv'), 'w', newline='', encoding='utf-8-sig') as f:
        w = csv.writer(f, delimiter=';')
        w.writerow(entetes)
        for l in lignes:
            w.writerow(l)


# ----------------------------------------------------------------------------- utilisateurs
ecrire('utilisateurs',
       ['ID_Utilisateur', 'Matricule', 'Nom_Prenom', 'Email', 'Role', 'Type_Structure',
        'Code_Structure', 'Departement', 'Statut'],
       [
           ['USR-001', 'MAT-1000', 'Amine Zerhouni', 'a.zerhouni@entreprise.dz', 'Super admin', 'Direction Générale', 'DG', 'Systèmes / IT', 'Actif'],
           ['USR-002', 'MAT-1001', 'Karim Benali', 'k.benali@entreprise.dz', 'Admin', 'Direction Générale', 'DG', 'Budget', 'Actif'],
           ['USR-003', 'MAT-1002', 'Nadia Mansouri', 'n.mansouri@entreprise.dz', 'Utilisateur', 'Direction Générale', 'DG', 'Comptabilité', 'Actif'],
           ['USR-004', 'MAT-1003', 'Sofiane Haddad', 's.haddad@entreprise.dz', 'Utilisateur', 'Direction Générale', 'DG', 'Moyens généraux', 'Actif'],
           ['USR-005', 'MAT-2001', 'Yacine Boudiaf', 'y.boudiaf@entreprise.dz', 'Utilisateur', 'Agence Wilaya', 'AW-16', 'Budget', 'Actif'],
           ['USR-006', 'MAT-2002', 'Meriem Zerrouki', 'm.zerrouki@entreprise.dz', 'Utilisateur', 'Agence Wilaya', 'AW-31', 'Budget', 'Actif'],
           ['USR-007', 'MAT-2003', 'Rachid Touati', 'r.touati@entreprise.dz', 'Utilisateur', 'Agence Wilaya', 'AW-30', 'Comptabilité', 'Actif'],
           ['USR-008', 'MAT-2004', 'Lilia Cherif', 'l.cherif@entreprise.dz', 'Utilisateur', 'Agence Wilaya', 'AW-25', 'Budget', 'Actif'],
           ['USR-009', 'MAT-2005', 'Omar Bensalem', 'o.bensalem@entreprise.dz', 'Utilisateur', 'Agence Wilaya', 'AW-23', 'Budget', 'Actif'],
       ])

# ----------------------------------------------------------------------------- structures
STRUCTS = [
    ('DG', 'Direction Générale', 'Direction Générale', 'National (Siège)', '', 'Oui', 'DG'),
    ('AW-16', "Agence Wilaya d'Alger", 'Agence Wilaya', 'Wilayas Nord et Hauts Plateaux', '16 - Alger (Centre)', 'Oui', 'Agences'),
    ('AW-31', "Agence Wilaya d'Oran", 'Agence Wilaya', 'Wilayas Nord et Hauts Plateaux', '31 - Oran (Ouest)', 'Oui', 'Agences'),
    ('AW-25', 'Agence Wilaya de Constantine', 'Agence Wilaya', 'Wilayas Nord et Hauts Plateaux', '25 - Constantine (Est)', 'Oui', 'Agences'),
    ('AW-30', "Agence Wilaya d'Ouargla", 'Agence Wilaya', 'Wilayas Sud', '30 - Ouargla (Sud-Est)', 'Oui', 'Agences'),
    ('AW-23', "Agence Wilaya d'Annaba", 'Agence Wilaya', 'Wilayas Frontalières', '23 - Annaba (Frontière Est)', 'Oui', 'Agences'),
]
ecrire('structures',
       ['Code_Structure', 'Nom_Structure', 'Type_Structure', 'Zone_Region', 'Wilaya',
        'Volet_Exploitation', 'Volet_Metier', 'Statut'],
       [list(s) + ['Active'] for s in STRUCTS])

# ----------------------------------------------------------------------------- tables
ecrire('tables',
       ['ID_Table', 'Code_Table', 'Nom_Table', 'Volet', 'Perimetre_Structure', 'Statut'],
       [
           ['TBL-001', 'OPS_ENGAGEMENT', "Table des opérations d'Engagement", 'Commun (Exploitation & Métier)', 'DG & Agences', 'Active'],
           ['TBL-002', 'EXEC_BUD_EXPLOITATION', 'Table opérations exécution du budget Exploitation', 'Exploitation', 'DG & Agences', 'Active'],
           ['TBL-003', 'EXEC_BUD_FINANCEMENT', 'Table opérations exécution du budget Financement', 'Métier', 'DG & Agences', 'Active'],
           ['TBL-004', 'EXEC_BUD_RECOUVREMENT', 'Table opérations exécution du budget Recouvrement', 'Métier', 'DG & Agences', 'Active'],
           ['TBL-005', 'EXEC_BUD_ACCOMPAGNEMENT', 'Table opérations exécution du budget Accompagnement', 'Métier - Agences', 'Agences Uniquement', 'Active'],
           ['TBL-006', 'MVT_REAMENAG_TRANSFERT', 'Table des Réaménagements et Transferts budgétaires', 'Commun (Exploitation & Métier)', 'DG & Agences', 'Active'],
           ['TBL-007', 'BUDGET_STRUCTURE_SUIVI', "Table d'élaboration, arbitrage & suivi budgétaire par structure", 'Commun (Exploitation & Métier)', 'DG & Agences', 'Active'],
       ])

# ----------------------------------------------------------------------------- permissions
# PRM-001 à PRM-007 = ton Excel. Les suivantes sont ajoutées pour la démo.
ecrire('permissions',
       ['ID_Permission', 'ID_Utilisateur', 'ID_Table', 'Droit_Table', 'Peut_Valider_Mouvement', 'Peut_Viser_Engagement'],
       [
           ['PRM-001', 'USR-003', 'TBL-001', 'Editeur', 'Non', 'Oui'],
           ['PRM-002', 'USR-003', 'TBL-002', 'Lecteur', 'Non', 'Non'],
           ['PRM-003', 'USR-004', 'TBL-002', 'Editeur', 'Non', 'Non'],
           ['PRM-004', 'USR-005', 'TBL-001', 'Editeur', 'Non', 'Oui'],
           ['PRM-005', 'USR-005', 'TBL-003', 'Editeur', 'Non', 'Non'],
           ['PRM-006', 'USR-005', 'TBL-005', 'Editeur', 'Non', 'Non'],
           ['PRM-007', 'USR-007', 'TBL-004', 'Lecteur', 'Non', 'Non'],
           ['PRM-008', 'USR-003', 'TBL-007', 'Lecteur', 'Non', 'Non'],
           ['PRM-009', 'USR-004', 'TBL-001', 'Editeur', 'Non', 'Non'],
           ['PRM-010', 'USR-005', 'TBL-002', 'Editeur', 'Non', 'Non'],
           ['PRM-011', 'USR-005', 'TBL-006', 'Editeur', 'Non', 'Non'],
           ['PRM-012', 'USR-005', 'TBL-007', 'Editeur', 'Non', 'Non'],
           ['PRM-013', 'USR-006', 'TBL-001', 'Editeur', 'Non', 'Oui'],
           ['PRM-014', 'USR-006', 'TBL-002', 'Editeur', 'Non', 'Non'],
           ['PRM-015', 'USR-006', 'TBL-005', 'Editeur', 'Non', 'Non'],
           ['PRM-016', 'USR-006', 'TBL-006', 'Editeur', 'Non', 'Non'],
           ['PRM-017', 'USR-006', 'TBL-007', 'Lecteur', 'Non', 'Non'],
           ['PRM-018', 'USR-007', 'TBL-001', 'Editeur', 'Non', 'Oui'],
           ['PRM-019', 'USR-007', 'TBL-002', 'Editeur', 'Non', 'Non'],
           ['PRM-020', 'USR-007', 'TBL-005', 'Editeur', 'Non', 'Non'],
           ['PRM-021', 'USR-008', 'TBL-001', 'Editeur', 'Non', 'Oui'],
           ['PRM-022', 'USR-008', 'TBL-002', 'Editeur', 'Non', 'Non'],
           ['PRM-023', 'USR-009', 'TBL-007', 'Lecteur', 'Non', 'Non'],
       ])

# ----------------------------------------------------------------------------- exercices
ecrire('exercices',
       ['ID_Exercice', 'Exercice', 'Libelle', 'Statut_Cycle', 'Date_Ouverture_Prep',
        'Date_Validation_DG', 'Date_Notification_Tutelle', 'Autoriser_Saisie_Agences',
        'Seuil_Alerte_Conso', 'Notes'],
       [
           ['EX-2025', 2025, 'Budget Exercice 2025', 'Clôturé', '2024-08-05', '2024-10-20', '2024-12-15', 'Non', 0.85, 'Exercice clôturé : lecture seule.'],
           ['EX-2026', 2026, 'Budget Exercice 2026', 'En exécution', '2025-08-04', '2025-10-18', '2025-12-10', 'Non', 0.85, "Budget notifié en cours d'exécution ; alerte à 85 %."],
           ['EX-2027', 2027, 'Budget Exercice 2027', 'Paramétrage', '2026-08-03', '', '', 'Non', 0.85, 'Reprise paramétrage 2026 et mise à jour des chapitres/rubriques/articles/sous-articles.'],
       ])

# ----------------------------------------------------------------------------- nomenclature 2026
E, M, A = 'DG & Agences', 'Mensuel', 'Annuel'
AG = 'Agences Uniquement'
# 5 budgets : Exploitation (Fonctionnement, Équipement) et Métier (Formation JP, Financement, Recouvrement)
# (id, niveau, parent, bud, chap, rub, art, sa, intitulé, périmètre, suivi, imputable, fiche)
NOM = [
    ('PRM-B01', 'Budget', '', 'BUD-FONC', '', '', '', '', 'Budget de Fonctionnement', E, M, 'Non', 'Non'),
    ('PRM-B05', 'Budget', '', 'BUD-EQUIP', '', '', '', '', "Budget d'Équipement", E, A, 'Non', 'Non'),
    ('PRM-B02', 'Budget', '', 'BUD-FORM', '', '', '', '', 'Budget Formation JP', AG, M, 'Non', 'Non'),
    ('PRM-B03', 'Budget', '', 'BUD-FIN', '', '', '', '', 'Budget Financement', E, M, 'Non', 'Non'),
    ('PRM-B04', 'Budget', '', 'BUD-REC', '', '', '', '', 'Budget Recouvrement (recettes)', E, M, 'Non', 'Non'),
    # --- Fonctionnement
    ('PRM-C01', 'Chapitre', 'PRM-B01', 'BUD-FONC', 'CH-61', '', '', '', 'Chapitre 61 : Services Extérieurs & Loyers', E, M, 'Non', 'Non'),
    ('PRM-C03', 'Chapitre', 'PRM-B01', 'BUD-FONC', 'CH-62', '', '', '', 'Chapitre 62 : Fournitures & Consommables', E, M, 'Non', 'Non'),
    ('PRM-C04', 'Chapitre', 'PRM-B01', 'BUD-FONC', 'CH-63', '', '', '', 'Chapitre 63 : Missions & Déplacements', E, M, 'Non', 'Non'),
    ('PRM-C05', 'Chapitre', 'PRM-B01', 'BUD-FONC', 'CH-64', '', '', '', 'Chapitre 64 : Communication & Télécoms', E, M, 'Non', 'Non'),
    ('PRM-R01', 'Rubrique', 'PRM-C01', 'BUD-FONC', 'CH-61', 'RUB-611', '', '', 'Loyers et charges locatives', E, M, 'Non', 'Oui'),
    ('PRM-R03', 'Rubrique', 'PRM-C01', 'BUD-FONC', 'CH-61', 'RUB-612', '', '', 'Eau, énergie et entretien', E, M, 'Non', 'Non'),
    ('PRM-R04', 'Rubrique', 'PRM-C03', 'BUD-FONC', 'CH-62', 'RUB-621', '', '', 'Fournitures de bureau', E, M, 'Non', 'Oui'),
    ('PRM-R05', 'Rubrique', 'PRM-C03', 'BUD-FONC', 'CH-62', 'RUB-622', '', '', 'Carburant et entretien véhicules', E, M, 'Non', 'Oui'),
    ('PRM-R06', 'Rubrique', 'PRM-C04', 'BUD-FONC', 'CH-63', 'RUB-631', '', '', 'Missions et déplacements', E, M, 'Non', 'Oui'),
    ('PRM-R07', 'Rubrique', 'PRM-C05', 'BUD-FONC', 'CH-64', 'RUB-641', '', '', 'Téléphonie et internet', E, M, 'Non', 'Non'),
    ('PRM-A01', 'Article', 'PRM-R01', 'BUD-FONC', 'CH-61', 'RUB-611', 'ART-6111', '', 'Loyers administratifs et locaux', E, M, 'Oui', 'Oui'),
    ('PRM-SA01', 'Sous-Article', 'PRM-A01', 'BUD-FONC', 'CH-61', 'RUB-611', 'ART-6111', 'SA-61111', 'Charges locatives mensuelles', E, M, 'Oui', 'Oui'),
    ('PRM-A03', 'Article', 'PRM-R03', 'BUD-FONC', 'CH-61', 'RUB-612', 'ART-6121', '', 'Eau, électricité, gaz', E, M, 'Oui', 'Non'),
    ('PRM-A04', 'Article', 'PRM-R04', 'BUD-FONC', 'CH-62', 'RUB-621', 'ART-6211', '', 'Fournitures de bureau et consommables', E, M, 'Oui', 'Oui'),
    ('PRM-A05', 'Article', 'PRM-R05', 'BUD-FONC', 'CH-62', 'RUB-622', 'ART-6221', '', 'Carburant', E, M, 'Oui', 'Oui'),
    ('PRM-A06', 'Article', 'PRM-R06', 'BUD-FONC', 'CH-63', 'RUB-631', 'ART-6311', '', 'Frais de mission et déplacement', E, M, 'Oui', 'Oui'),
    ('PRM-A07', 'Article', 'PRM-R07', 'BUD-FONC', 'CH-64', 'RUB-641', 'ART-6411', '', 'Abonnements téléphone et internet', E, M, 'Oui', 'Non'),
    # --- Équipement
    ('PRM-C08', 'Chapitre', 'PRM-B05', 'BUD-EQUIP', 'CH-21', '', '', '', 'Chapitre 21 : Matériel & équipements informatiques', E, A, 'Non', 'Non'),
    ('PRM-C09', 'Chapitre', 'PRM-B05', 'BUD-EQUIP', 'CH-22', '', '', '', 'Chapitre 22 : Mobilier & aménagements', E, A, 'Non', 'Non'),
    ('PRM-R12', 'Rubrique', 'PRM-C08', 'BUD-EQUIP', 'CH-21', 'RUB-211', '', '', 'Matériel informatique', E, A, 'Non', 'Oui'),
    ('PRM-R13', 'Rubrique', 'PRM-C09', 'BUD-EQUIP', 'CH-22', 'RUB-221', '', '', 'Mobilier de bureau', E, A, 'Non', 'Oui'),
    ('PRM-R14', 'Rubrique', 'PRM-C09', 'BUD-EQUIP', 'CH-22', 'RUB-222', '', '', 'Aménagement des locaux', E, A, 'Non', 'Oui'),
    ('PRM-A12', 'Article', 'PRM-R12', 'BUD-EQUIP', 'CH-21', 'RUB-211', 'ART-2111', '', 'Ordinateurs et périphériques', E, A, 'Oui', 'Oui'),
    ('PRM-A13', 'Article', 'PRM-R13', 'BUD-EQUIP', 'CH-22', 'RUB-221', 'ART-2211', '', 'Mobilier de bureau', E, A, 'Oui', 'Oui'),
    ('PRM-A14', 'Article', 'PRM-R14', 'BUD-EQUIP', 'CH-22', 'RUB-222', 'ART-2221', '', 'Travaux d\'aménagement', E, A, 'Oui', 'Oui'),
    # --- Formation JP (agences)
    ('PRM-C02', 'Chapitre', 'PRM-B02', 'BUD-FORM', 'CH-70', '', '', '', 'Chapitre 70 : Accompagnement Jeunes Entrepreneurs', AG, M, 'Non', 'Non'),
    ('PRM-R02', 'Rubrique', 'PRM-C02', 'BUD-FORM', 'CH-70', 'RUB-701', '', '', "Formation et ateliers d'entrepreneuriat", AG, M, 'Non', 'Oui'),
    ('PRM-R08', 'Rubrique', 'PRM-C02', 'BUD-FORM', 'CH-70', 'RUB-702', '', '', 'Événements et salons', AG, A, 'Non', 'Oui'),
    ('PRM-A02', 'Article', 'PRM-R02', 'BUD-FORM', 'CH-70', 'RUB-701', 'ART-7011', '', 'Sessions de formation et coaching', AG, M, 'Oui', 'Oui'),
    ('PRM-A08', 'Article', 'PRM-R08', 'BUD-FORM', 'CH-70', 'RUB-702', 'ART-7021', '', 'Salons et événements entrepreneuriat', AG, A, 'Oui', 'Oui'),
    # --- Financement
    ('PRM-C06', 'Chapitre', 'PRM-B03', 'BUD-FIN', 'CH-71', '', '', '', 'Chapitre 71 : Financement des projets jeunes', E, M, 'Non', 'Non'),
    ('PRM-R09', 'Rubrique', 'PRM-C06', 'BUD-FIN', 'CH-71', 'RUB-711', '', '', "Prêts d'honneur", E, M, 'Non', 'Oui'),
    ('PRM-R10', 'Rubrique', 'PRM-C06', 'BUD-FIN', 'CH-71', 'RUB-712', '', '', 'Micro-financement', E, M, 'Non', 'Oui'),
    ('PRM-A09', 'Article', 'PRM-R09', 'BUD-FIN', 'CH-71', 'RUB-711', 'ART-7111', '', "Prêts d'honneur aux jeunes porteurs de projets", E, M, 'Oui', 'Oui'),
    ('PRM-A10', 'Article', 'PRM-R10', 'BUD-FIN', 'CH-71', 'RUB-712', 'ART-7121', '', 'Micro-financement de projets', E, M, 'Oui', 'Oui'),
    # --- Recouvrement
    ('PRM-C07', 'Chapitre', 'PRM-B04', 'BUD-REC', 'CH-80', '', '', '', 'Chapitre 80 : Recouvrement des créances (recettes)', E, M, 'Non', 'Non'),
    ('PRM-R11', 'Rubrique', 'PRM-C07', 'BUD-REC', 'CH-80', 'RUB-801', '', '', 'Recouvrement des prêts d\'honneur', E, M, 'Non', 'Non'),
    ('PRM-R15', 'Rubrique', 'PRM-C07', 'BUD-REC', 'CH-80', 'RUB-802', '', '', 'Recouvrement du micro-financement', E, M, 'Non', 'Non'),
    ('PRM-A11', 'Article', 'PRM-R11', 'BUD-REC', 'CH-80', 'RUB-801', 'ART-8011', '', 'Recouvrement — prêts d\'honneur', E, M, 'Oui', 'Non'),
    ('PRM-A15', 'Article', 'PRM-R15', 'BUD-REC', 'CH-80', 'RUB-802', 'ART-8021', '', 'Recouvrement — micro-financement', E, M, 'Oui', 'Non'),
]
# Suivi en nombre (Nbr) : article -> (unité, prix moyen d'une unité, utilisé pour les données fictives)
NBR = {
    'PRM-A02': ('Jeunes formés', 2500),        # hypothèse à confirmer : Formation JP suivie aussi en nombre
    'PRM-A12': ('Équipements acquis', 45000),
    'PRM-A13': ('Équipements acquis', 12000),
    'PRM-A09': ('Dossiers financés', 50000),
    'PRM-A10': ('Dossiers financés', 30000),
    'PRM-A11': ('Dossiers recouvrés', 4000),
    'PRM-A15': ('Dossiers recouvrés', 3000),
}
NATURE = {'BUD-REC': 'Recette'}   # tous les autres budgets sont des dépenses
ecrire('nomenclature',
       ['ID_Ligne_Param', 'ID_Exercice', 'Niveau_Arborescence', 'ID_Parent', 'Code_Budget', 'Code_Chapitre',
        'Code_Rubrique', 'Code_Article', 'Code_Sous_Article', 'Intitule_Ligne', 'Perimetre_Structure',
        'Mode_Suivi', 'Est_Imputable', 'Fiche_Engagement', 'Statut_N1_N', 'Nature', 'Suivi_Quantite',
        'Unite_Quantite'],
       [[n[0], 'EX-2026', n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12], 'Reconduit',
         NATURE.get(n[3], 'Dépense'), 'Oui' if n[0] in NBR else 'Non', NBR[n[0]][0] if n[0] in NBR else '']
        for n in NOM])
PARAM = {n[0]: n for n in NOM}

# ----------------------------------------------------------------------------- budgets par structure
ORDRE_DG = ['PRM-A01', 'PRM-A03', 'PRM-A04', 'PRM-A05', 'PRM-A06', 'PRM-A07',
            'PRM-A12', 'PRM-A13', 'PRM-A14', 'PRM-A09', 'PRM-A10', 'PRM-A11', 'PRM-A15']
ORDRE_AG = ['PRM-A01', 'PRM-A02', 'PRM-A03', 'PRM-A04', 'PRM-A05', 'PRM-A06', 'PRM-A07', 'PRM-A08',
            'PRM-A12', 'PRM-A13', 'PRM-A14', 'PRM-A09', 'PRM-A10', 'PRM-A11', 'PRM-A15']
NOTIFIE = {  # montants notifiés par article et par structure (A01/A02 : valeurs de ton Excel)
    'PRM-A01': {'DG': 100000, 'AW-16': 45000, 'AW-31': 38000, 'AW-25': 36000, 'AW-30': 30000, 'AW-23': 28000},
    'PRM-A02': {'AW-16': 90000, 'AW-31': 75000, 'AW-25': 70000, 'AW-30': 55000, 'AW-23': 50000},
    'PRM-A03': {'DG': 28000, 'AW-16': 12000, 'AW-31': 10500, 'AW-25': 10000, 'AW-30': 14000, 'AW-23': 9000},
    'PRM-A04': {'DG': 40000, 'AW-16': 14000, 'AW-31': 12000, 'AW-25': 11000, 'AW-30': 9000, 'AW-23': 8000},
    'PRM-A05': {'DG': 30000, 'AW-16': 20000, 'AW-31': 18000, 'AW-25': 16000, 'AW-30': 24000, 'AW-23': 14000},
    'PRM-A06': {'DG': 60000, 'AW-16': 25000, 'AW-31': 22000, 'AW-25': 18000, 'AW-30': 15000, 'AW-23': 16000},
    'PRM-A07': {'DG': 24000, 'AW-16': 9000, 'AW-31': 8000, 'AW-25': 7000, 'AW-30': 8500, 'AW-23': 6000},
    'PRM-A08': {'AW-16': 35000, 'AW-31': 28000, 'AW-25': 25000, 'AW-30': 20000, 'AW-23': 22000},
    'PRM-A12': {'DG': 250000, 'AW-16': 80000, 'AW-31': 70000, 'AW-25': 60000, 'AW-30': 55000, 'AW-23': 45000},
    'PRM-A13': {'DG': 120000, 'AW-16': 40000, 'AW-31': 35000, 'AW-25': 30000, 'AW-30': 28000, 'AW-23': 22000},
    'PRM-A14': {'DG': 200000, 'AW-16': 60000, 'AW-31': 50000, 'AW-25': 45000, 'AW-30': 70000, 'AW-23': 40000},
    'PRM-A09': {'DG': 1500000, 'AW-16': 400000, 'AW-31': 350000, 'AW-25': 300000, 'AW-30': 260000, 'AW-23': 220000},
    'PRM-A10': {'DG': 300000, 'AW-16': 150000, 'AW-31': 120000, 'AW-25': 100000, 'AW-30': 90000, 'AW-23': 80000},
    'PRM-A11': {'DG': 120000, 'AW-16': 40000, 'AW-31': 35000, 'AW-25': 30000, 'AW-30': 28000, 'AW-23': 25000},
    'PRM-A15': {'DG': 60000, 'AW-16': 20000, 'AW-31': 18000, 'AW-25': 16000, 'AW-30': 15000, 'AW-23': 12000},
}
REALISE_EXCEL = {('DG', 'PRM-A01'): (95000, 110000), ('AW-16', 'PRM-A01'): (42000, 48000),
                 ('AW-16', 'PRM-A02'): (80000, 95000), ('AW-31', 'PRM-A02'): (70000, 82000)}

# Fonctionnement : certaines structures suivent la ligne par ANNÉE au lieu de par mois.
MODE_STRUCT = {('AW-30', 'PRM-A07'): 'Annuel', ('AW-23', 'PRM-A07'): 'Annuel', ('AW-25', 'PRM-A03'): 'Annuel'}
lignes_bud = []   # (id, struct, param, realiseN1, demande, notifie)
for s in STRUCTS:
    code = s[0]
    ordre = ORDRE_DG if code == 'DG' else ORDRE_AG
    for i, pid in enumerate(ordre, start=1):
        notif = NOTIFIE[pid][code]
        if (code, pid) in REALISE_EXCEL:
            real, dem = REALISE_EXCEL[(code, pid)]
        else:
            real = round(notif * rnd.uniform(0.9, 1.05), -2)
            dem = round(notif * rnd.uniform(1.05, 1.15), -2)
        lignes_bud.append((f"LB-26-{code.replace('-', '')}-{i:02d}", code, pid, real, dem, notif))
LB = {l[0]: l for l in lignes_bud}
def qte_prevue(pid, notif):
    return round(notif / NBR[pid][1]) if pid in NBR else 0


ecrire('budgets',
       ['ID_Ligne_Bud', 'ID_Exercice', 'Code_Structure', 'ID_Ligne_Param', 'Realise_N1',
        'Demande_Structure', 'Budget_Notifie', 'Mode_Suivi', 'Quantite_Prevue'],
       [[l[0], 'EX-2026', l[1], l[2], int(l[3]), int(l[4]), int(l[5]),
         MODE_STRUCT.get((l[1], l[2]), ''), qte_prevue(l[2], l[5])] for l in lignes_bud])

# ----------------------------------------------------------------------------- mouvements
MVT = [
    ['MVT-001', 'Réaménagement', '2026-03-10', 'AW-16', 'LB-26-AW16-02', 'AW-16', 'LB-26-AW16-01', 5000, 'Ajustement loyers agence Alger', 'Validé', 'USR-002', '2026-03-12'],
    ['MVT-002', 'Transfert', '2026-04-08', 'DG', 'LB-26-DG-01', 'AW-31', 'LB-26-AW31-02', 8000, 'Appui sessions formation Oran', 'Validé', 'USR-002', '2026-04-10'],
    ['MVT-003', 'Transfert', '2026-05-20', 'AW-16', 'LB-26-AW16-02', 'AW-31', 'LB-26-AW31-02', 4000, 'Demande transfert en attente de validation', 'En attente', '', ''],
    ['MVT-004', 'Réaménagement', '2026-06-08', 'AW-25', 'LB-26-AW25-10', 'AW-25', 'LB-26-AW25-06', 1500, 'Crédits mobilier réaffectés aux missions (salon régional)', 'Validé', 'USR-002', '2026-06-12'],
    ['MVT-005', 'Transfert', '2026-06-28', 'DG', 'LB-26-DG-03', 'AW-30', 'LB-26-AW30-04', 5000, 'Appui fournitures agence Ouargla', 'Validé', 'USR-002', '2026-07-02'],
    ['MVT-006', 'Réaménagement', '2026-11-18', 'DG', 'LB-26-DG-02', 'DG', 'LB-26-DG-05', 4000, 'Renfort missions fin d\'année', 'En attente', '', ''],
    ['MVT-007', 'Transfert', '2026-09-14', 'AW-31', 'LB-26-AW31-08', 'AW-23', 'LB-26-AW23-08', 3000, 'Appui événement Annaba', 'Rejeté', 'USR-002', '2026-09-20'],
    ['MVT-008', 'Transfert', '2026-11-25', 'AW-16', 'LB-26-AW16-09', 'AW-30', 'LB-26-AW30-09', 10000, 'Soutien équipement informatique Sud', 'En attente', '', ''],
]
ecrire('mouvements',
       ['ID_Mouvement', 'Type_Mouvement', 'Date_Demande', 'Code_Structure_Source', 'ID_Ligne_Bud_Source',
        'Code_Structure_Cible', 'ID_Ligne_Bud_Cible', 'Montant', 'Motif', 'Statut_Validation', 'Valideur',
        'Date_Validation'], MVT)

# ----------------------------------------------------------------------------- engagements + opérations
TABLE_EXEC = {'PRM-A02': 'EXEC_BUD_ACCOMPAGNEMENT', 'PRM-A08': 'EXEC_BUD_ACCOMPAGNEMENT',
              'PRM-A09': 'EXEC_BUD_FINANCEMENT', 'PRM-A10': 'EXEC_BUD_FINANCEMENT',
              'PRM-A11': 'EXEC_BUD_RECOUVREMENT', 'PRM-A15': 'EXEC_BUD_RECOUVREMENT'}
OBJET = {
    'PRM-A01': 'Bail et charges locatives {s}', 'PRM-A02': 'Sessions de formation et coaching {s}',
    'PRM-A04': 'Achat fournitures de bureau {s}', 'PRM-A05': 'Dotation carburant véhicules {s}',
    'PRM-A06': 'Missions et déplacements {s}', 'PRM-A08': 'Salons et événements {s}',
    'PRM-A09': "Prêts d'honneur jeunes porteurs {s}", 'PRM-A10': 'Micro-financement de projets {s}',
    'PRM-A11': 'Recouvrement prêts d\'honneur {s}', 'PRM-A12': 'Acquisition matériel informatique {s}',
    'PRM-A13': 'Acquisition mobilier de bureau {s}', 'PRM-A14': "Travaux d'aménagement des locaux {s}",
    'PRM-A15': 'Actions de relance et de suivi des créances {s}',
}
LIBELLE = {
    'PRM-A01': 'Paiement loyer et charges {m}', 'PRM-A02': 'Facture formateurs session {m}',
    'PRM-A03': 'Facture énergie {m}', 'PRM-A04': 'Achat fournitures {m}', 'PRM-A05': 'Bons carburant {m}',
    'PRM-A06': 'Frais de mission {m}', 'PRM-A07': 'Abonnement télécom {m}',
    'PRM-A08': 'Participation salon / événement {m}', 'PRM-A09': "Décaissement prêts d'honneur {m}",
    'PRM-A10': 'Décaissement micro-financement {m}', 'PRM-A11': 'Recouvrement prêts d\'honneur {m}',
    'PRM-A12': 'Livraison matériel informatique {m}', 'PRM-A13': 'Livraison mobilier {m}',
    'PRM-A14': 'Situation de travaux {m}', 'PRM-A15': 'Recouvrement micro-financement {m}',
}
MOIS = ['Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet', 'Août', 'Septembre',
        'Octobre', 'Novembre', 'Décembre']
FICHE_REQUISE = {p[0]: p[12] == 'Oui' for p in NOM}
RECETTES = {p[0] for p in NOM if p[3] == 'BUD-REC'}

# Valeurs imposées par ton Excel : (fiche, montant) et opérations existantes.
FICHES_EXCEL = {'LB-26-DG-01': ('FE-2026-001', 75000, 'Bail siège / charges locatives', '2026-02-05', 'USR-002'),
                'LB-26-AW16-01': ('FE-2026-002', 35000, 'Loyer locaux Agence Alger', '2026-02-12', 'USR-005'),
                'LB-26-AW16-02': ('FE-2026-003', 65000, 'Sessions formation jeunes Alger', '2026-03-01', 'USR-005'),
                'LB-26-AW31-02': ('FE-2026-004', 50000, 'Ateliers accompagnement Oran', '2026-03-18', 'USR-006')}
OPS_EXCEL = {'LB-26-DG-01': [('EXEC_BUD_EXPLOITATION', 'FE-2026-001', '2026-02-20', 'Février', 'Paiement loyer & charges Février', 24000)],
             'LB-26-AW16-01': [('EXEC_BUD_EXPLOITATION', 'FE-2026-002', '2026-02-25', 'Février', 'Paiement loyer Agence Alger Février', 11000)],
             'LB-26-AW16-02': [('EXEC_BUD_ACCOMPAGNEMENT', 'FE-2026-003', '2026-03-15', 'Mars', 'Facture formateurs module 1 Alger', 28000)],
             'LB-26-AW31-02': [('EXEC_BUD_ACCOMPAGNEMENT', 'FE-2026-004', '2026-04-02', 'Avril', 'Facture ateliers Oran Avril', 22000)]}
VISEUR = {'DG': 'USR-002', 'AW-16': 'USR-005', 'AW-31': 'USR-006', 'AW-25': 'USR-008', 'AW-30': 'USR-007', 'AW-23': 'USR-002'}
# Cas particuliers pour montrer les alertes : (facteur engagé/notifié, ratio consommé/engagé)
SPECIAL = {'LB-26-AW25-05': (0.98, 0.96),    # SEUIL > 85 %
           'LB-26-AW30-06': (1.00, 1.04),    # DÉPASSEMENT (consommé > budget)
           'LB-26-AW23-05': (1.06, 0.60)}    # SUR-ENGAGÉ (engagé > budget)

engagements, operations = [], []
num_fiche = 4   # 001..004 réservées à ton Excel
num_op = 4
fiche_de_ligne = {}

for lb in lignes_bud:
    lid, code, pid, real, dem, notif = lb
    sname = next(s[1] for s in STRUCTS if s[0] == code).replace("Agence Wilaya ", '').replace('Direction Générale', 'DG')
    if lid in FICHES_EXCEL:
        num, mont, objet, d, viseur = FICHES_EXCEL[lid]
        facteur, ratio = None, None
    elif FICHE_REQUISE[pid] and pid not in RECETTES:
        num_fiche += 1
        num = f'FE-2026-{num_fiche:03d}'
        facteur, ratio = SPECIAL.get(lid, (rnd.uniform(0.80, 0.95), rnd.uniform(0.45, 0.80)))
        mont = round(notif * facteur, -2)
        objet = OBJET[pid].format(s=sname)
        d = f'2026-0{rnd.randint(1, 3)}-{rnd.randint(5, 25):02d}'
        viseur = VISEUR[code]
    else:
        num, mont = '', 0
        facteur, ratio = None, None
    if num:
        engagements.append([num, 'EX-2026', code, lid, d, objet, int(mont), 'Visé', viseur, ''])
        fiche_de_ligne[lid] = (num, mont)

    # --- opérations
    mode = MODE_STRUCT.get((code, pid), PARAM[pid][10])
    mensuel = mode == 'Mensuel'
    equip = PARAM[pid][3] == 'BUD-EQUIP'
    table = TABLE_EXEC.get(pid, 'EXEC_BUD_EXPLOITATION')
    deja = OPS_EXCEL.get(lid, [])
    if lid in FICHES_EXCEL:
        ratio_cible = rnd.uniform(0.55, 0.8)
        cible = round(mont * ratio_cible, -2)
    elif num:
        cible = round(mont * ratio, -2)
    elif pid in RECETTES:   # recettes : recouvré par rapport à l'objectif (une ligne volontairement en retard)
        cible = round(notif * (0.55 if lid == 'LB-26-AW30-14' else rnd.uniform(0.86, 1.04)), -2)
    else:   # lignes sans fiche (eau, télécom) : consommation directe
        cible = round(notif * rnd.uniform(0.62, 0.84), -2)
    reste = cible - sum(o[5] for o in deja)
    if mensuel:
        mois_idx = [m for m in range(2, 12)]   # Février à Novembre
    elif equip:   # équipement : quelques livraisons dans l'année, à n'importe quel mois
        mois_idx = sorted(rnd.sample(range(2, 12), rnd.randint(2, 4)))
    else:
        mois_idx = [3, 6, 9, 11]
    mois_idx = [m for m in mois_idx if not any(MOIS.index(o[3]) + 1 == m for o in deja)]
    n = len(mois_idx)
    parts = []
    if reste > 0 and n > 0:
        base = reste / n
        for i, m in enumerate(mois_idx):
            v = round(base * rnd.uniform(0.85, 1.15), -2) if i < n - 1 else None
            parts.append([m, v])
        somme = sum(p[1] for p in parts if p[1] is not None)
        parts[-1][1] = max(round(reste - somme, -2), 100)
    ops_lid = list(deja)
    for m, v in parts:
        jour = rnd.randint(8, 26)
        ops_lid.append((table, num, f'2026-{m:02d}-{jour:02d}', MOIS[m - 1],
                        LIBELLE[pid].format(m=MOIS[m - 1]), int(v)))
    for o in ops_lid:
        num_op += 1 if o not in deja else 0
    # numérotation : les 4 opérations Excel gardent OP-001..004
    for o in ops_lid:
        if o in deja:
            idx = ['LB-26-DG-01', 'LB-26-AW16-01', 'LB-26-AW16-02', 'LB-26-AW31-02'].index(lid) + 1
            oid = f'OP-{idx:03d}'
        else:
            oid = None
        qte = max(1, round(o[5] / NBR[pid][1])) if pid in NBR else 0
        operations.append([oid, o[0], 'EX-2026', code, lid, o[1] if (num and FICHE_REQUISE[pid]) else '',
                           o[2], o[3] if mensuel else '', o[4], int(o[5]), 'Comptabilisé', qte])

# numérotation finale (OP-005...)
compteur = 4
for o in operations:
    if o[0] is None:
        compteur += 1
        o[0] = f'OP-{compteur:03d}'
# La colonne Mois ne concerne que les lignes mensuelles ; le calcul se base sur la date.

# Fiches récentes encore en attente de visa (ou rejetées), pour la démo du circuit de visa.
extra = [
    ('LB-26-AW16-04', "Renouvellement stock fournitures T4 Alger", 3500, '2026-11-20', 'En attente visa', '', ''),
    ('LB-26-AW31-06', 'Mission de suivi des projets — Tlemcen', 4200, '2026-11-24', 'En attente visa', '', ''),
    ('LB-26-DG-04', 'Dotation carburant parc automobile décembre', 3000, '2026-11-27', 'En attente visa', '', ''),
    ('LB-26-AW30-04', 'Achat mobilier de bureau (hors nomenclature)', 6000, '2026-10-05', 'Rejeté', 'USR-002', 'Rejeté : dépense hors ligne budgétaire.'),
]
for lid, objet, mont, d, statut, viseur, obs in extra:
    num_fiche += 1
    engagements.append([f'FE-2026-{num_fiche:03d}', 'EX-2026', LB[lid][1], lid, d, objet, mont, statut, viseur, obs])

engagements.sort(key=lambda e: e[0])
ecrire('engagements',
       ['N_Fiche_Eng', 'ID_Exercice', 'Code_Structure', 'ID_Ligne_Bud', 'Date_Engagement', 'Objet',
        'Montant_Engage', 'Statut_Visa', 'Viseur', 'Observations'], engagements)

operations.sort(key=lambda o: o[0])
# Quelques opérations "En cours" et une annulée pour montrer les statuts.
for o in operations[-6:-3]:
    if o[6] >= '2026-11':
        o[10] = 'En cours'
ecrire('operations',
       ['ID_Operation', 'Code_Table', 'ID_Exercice', 'Code_Structure', 'ID_Ligne_Bud', 'N_Fiche_Eng',
        'Date_Operation', 'Mois', 'Libelle_Operation', 'Montant_Consomme', 'Statut_Operation',
        'Quantite'], operations)

print('lignes budget :', len(lignes_bud), '| engagements :', len(engagements), '| opérations :', len(operations))


# ----------------------------------------------------------------------------- listes libres et paramètres
# Ces deux fichiers remplacent tout ce qui était « en dur » : ils se modifient dans l'écran Paramétrage.
LISTES = []
for i, z in enumerate(['National (Siège)', 'Wilayas Nord et Hauts Plateaux', 'Wilayas Sud', 'Wilayas Frontalières'], 1):
    LISTES.append(['zone_region', z, i, 'Oui'])
for i, d in enumerate(['Systèmes / IT', 'Budget', 'Comptabilité', 'Moyens généraux', 'Ressources humaines'], 1):
    LISTES.append(['departement', d, i, 'Oui'])
for i, u in enumerate(['Jeunes formés', 'Dossiers financés', 'Dossiers recouvrés', 'Équipements acquis'], 1):
    LISTES.append(['unite_quantite', u, i, 'Oui'])
ecrire('listes', ['Liste', 'Valeur', 'Ordre', 'Actif'], LISTES)

ecrire('parametres', ['Cle', 'Valeur', 'Description'], [
    ['nom_application', 'Gestion Budgétaire', "Nom affiché dans le menu et sur les documents"],
    ['nom_organisation', 'Organisation de promotion de l\'entrepreneuriat des jeunes', "Nom de l'organisation sur les documents"],
    ['devise', 'DA', 'Devise affichée à côté des montants'],
    ['seuil_alerte_defaut', '0.85', "Seuil d'alerte de consommation si l'exercice n'en définit pas"],
    ['seuil_recette_prorata', '0.8', "Recettes : alerte « sous objectif » si le recouvré est sous cette part de l'objectif au prorata des mois écoulés"],
    ['roles_globaux', 'Super admin|Admin', 'Rôles qui voient toutes les structures (séparés par |)'],
    ['signature_demandeur', 'Le demandeur', 'Titre de la case de signature du demandeur'],
    ['signature_budget', 'Département Budget', 'Titre de la case de signature du Budget'],
    ['signature_direction', 'La Direction', 'Titre de la case de signature de la Direction'],
])
