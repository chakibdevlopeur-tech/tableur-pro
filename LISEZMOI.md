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
