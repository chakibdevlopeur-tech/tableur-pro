# Gestion Budgétaire — démo (Flutter Web)

Application de planification, suivi et contrôle du budget (Direction Générale + Agences Wilaya),
construite à partir du fichier `modele-budget-complet-v4.xlsx`. **Données fictives.**

## Ce que fait l'application

| Page | Rôle |
|---|---|
| Tableau de bord | Indicateurs, courbes, carte thermique, alertes, classement (design « Flagship ») |
| Budget | Une ligne par structure et par poste : demande, notifié, mouvements, engagé, consommé, disponible, contrôle |
| Mouvements | Réaménagements (même structure) et transferts (structures différentes), avec validation |
| Engagements | Fiches d'engagement et visa |
| Exécution | Opérations de consommation (4 tables : exploitation, financement, recouvrement, accompagnement) |
| Situations et documents | États imprimables / PDF avec cases de signature |
| Paramétrage | Cycle des exercices, nomenclature à 5 niveaux, structures, utilisateurs, permissions, tables |

En haut à droite, la liste « utilisateur » simule la connexion : change d'utilisateur pour voir
ce que chaque rôle (Super admin, Admin, Utilisateur) a le droit de faire.

## Où est quoi ? (pour modifier le code)

```
lib/
  config/      valeurs.dart (toutes les listes : statuts, rôles, tables...)  app_config.dart (nom, devise)  theme.dart
  core/        format.dart (nombres, dates)   impression.dart (ouvre un document à imprimer)
  domain/      LE MÉTIER
                 entites.dart          une classe par feuille Excel
                 calculateur.dart      budget actuel, engagé, consommé, alertes
                 service_budget.dart   toutes les règles + actions (créer, valider, viser...)
                 droits.dart           qui a le droit de faire quoi
  data/        depot.dart (les données en mémoire)  chargeur.dart + csv.dart (lecture des CSV)
  documents/   html_base.dart (style commun)  modeles.dart (les fiches et situations)
  state/       app_state.dart (utilisateur, exercice, thème)
  ui/          shell.dart (menu)  pages/ (une page par fichier)  widgets/ (tableau, formulaire...)  dashboard/
assets/donnees/   les données de démo en CSV (s'ouvrent avec Excel)
test/             tests des règles métier
outils/           script qui a généré les CSV
```

## Rien en dur : ce qui se modifie sans toucher au code

Tout se change dans l'écran **Paramétrage** (Département Budget) :

| Onglet | Ce que tu modifies |
|---|---|
| Nomenclature | Budgets, chapitres, rubriques, articles, sous-articles ; nature (Dépense / Recette) ; suivi par mois ou par année ; suivi en nombre (Nbr) et son unité |
| Structures / Utilisateurs / Permissions | Ajout, modification, désactivation |
| Listes | Zones, départements, unités du Nbr (renommer = mis à jour partout ; désactiver = retiré des choix) |
| Paramètres | Nom de l'application et de l'organisation, devise, seuils d'alerte, titres des cases de signature |

Les règles qui pilotent le fonctionnement (étapes du cycle, rôles, statuts de visa...) restent dans `lib/config/valeurs.dart`.
Les données de démo sont dans `assets/donnees/*.csv` (dont `listes.csv` et `parametres.csv`) ; plus tard, une base de données les remplacera.

## Dépenses et recettes

- Budgets de **dépenses** : Fonctionnement, Équipement, Formation JP, Financement. Budget actuel = notifié + mouvements validés ; engagé = fiches visées ; consommé = opérations comptabilisées.
- Budget de **recettes** : Recouvrement. Objectif = notifié ; recouvré = opérations comptabilisées. Ni engagement, ni réaménagement, ni transfert. Alerte « SOUS OBJECTIF » si le recouvré est sous 80 % de l'objectif au prorata des mois écoulés (réglage `seuil_recette_prorata`).
- Recettes et dépenses ne sont **jamais additionnées** : totaux, situations imprimées et tableau de bord les séparent. Le tableau de bord a un sélecteur « Budget affiché ».
- **Nbr** : une ligne peut être suivie en montant ET en nombre (équipements acquis, dossiers financés, dossiers recouvrés...), avec un nombre prévu sur la ligne de budget et un nombre à chaque opération.
- **Mode de suivi par structure** : chaque ligne de budget peut être suivie par mois ou par année, au choix de la structure (sinon, mode de la nomenclature). Pour l'annuel, le mois n'est pas demandé.

## Recettes (cas courants)

- **Changer un libellé de statut ou une liste** : `lib/config/valeurs.dart`.
- **Changer le seuil d'alerte** : page Paramétrage > Exercices (icône de réglage), ou dans le CSV `exercices.csv`.
- **Changer une règle métier** (ex : autoriser le dépassement) : `lib/domain/service_budget.dart`, la méthode concernée.
- **Changer la formule du budget actuel / de l'alerte** : `lib/domain/calculateur.dart`.
- **Modifier un document imprimé** : `lib/documents/modeles.dart` (contenu) et `html_base.dart` (apparence).
- **Ajouter une colonne à un tableau** : dans la page, ajouter un `Colonne(...)` à la liste `colonnes`.
- **Ajouter un champ à un formulaire** : ajouter un `ChampTexte` / `ChampNombre` / `ChampDate` / `ChampChoix`.
- **Modifier les données de démo** : éditer les CSV de `assets/donnees/` (séparateur `;`, UTF-8).

## Vers la vraie base de données

Toute l'application passe par `DepotDonnees` (`lib/data/depot.dart`). Aujourd'hui il est rempli depuis les CSV.
Plus tard : remplir ces listes depuis une API (serveur + base) et envoyer les changements au serveur
dans les méthodes `ajouter...`. Les écrans et les règles n'auront pas à changer.
Les règles (`service_budget.dart`) devront aussi être appliquées côté serveur.

## Publier sur GitHub Pages

1. Envoyer tout le contenu du projet dans le dépôt (y compris le dossier caché `.github`).
2. L'onglet **Actions** compile automatiquement et publie sur la branche `deploy`.
3. Le site apparaît sur `https://<compte>.github.io/tableur-pro/`.
4. Si la compilation est rouge, ouvrir l'étape en erreur et copier les lignes rouges.

## Lancer les tests (sur un PC avec Flutter)

```
flutter pub get
flutter test
```
