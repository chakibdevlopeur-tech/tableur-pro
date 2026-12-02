# Guide : mettre Tableur Pro sur GitHub puis sur Vercel (sans rien installer)

Principe : tu n'installes rien sur ton PC. Tu envoies le code sur GitHub, GitHub le
**compile tout seul** (GitHub Actions), puis Vercel **publie** le résultat.

```
Ton code ──► GitHub (branche main) ──► GitHub Actions compile Flutter
                                        │
                                        ▼
                         branche "deploy" (site déjà compilé)
                                        │
                                        ▼
                                 Vercel publie le site
```

> Rappel important : c'est une **démo avec des données fictives**. N'y mets jamais de
> vraies données de l'entreprise. Fais-le avec ton compte personnel, de préférence sur
> ton propre appareil / ton temps personnel.

---

## Étape 1 — Créer le dépôt sur GitHub

1. Connecte-toi à https://github.com
2. En haut à droite : **+** → **New repository**
3. Nom : `tableur-pro` · laisse **Public** ou choisis **Private** (les deux marchent avec Vercel)
4. Ne coche **rien** (pas de README, pas de .gitignore) → **Create repository**

## Étape 2 — Envoyer les fichiers

1. Décompresse le fichier `tableur_pro.zip` sur ton PC.
2. Sur la page du dépôt vide, clique **uploading an existing file**.
3. Glisse-dépose **le contenu** du dossier `tableur_pro` (les dossiers `lib`, `assets`, `web`
   et les fichiers `pubspec.yaml`, `.gitignore`, etc.), pas le zip lui-même.
4. En bas : **Commit changes**.

### Le fichier du workflow (important)

Le dossier caché `.github` est parfois ignoré par le glisser-déposer. Vérifie qu'il existe
dans ton dépôt (`.github/workflows/deploy.yml`). Sinon, crée-le à la main :

1. Dans le dépôt : **Add file** → **Create new file**
2. Dans le nom, tape exactement : `.github/workflows/deploy.yml`
   (les `/` créent les dossiers automatiquement)
3. Copie-colle le contenu du fichier `deploy.yml` fourni
4. **Commit changes**

## Étape 3 — Laisser GitHub compiler

1. Onglet **Actions** du dépôt. Un travail « Compiler le site web et le publier » démarre.
2. Attends la coche verte (3 à 6 minutes la première fois).
3. **Si c'est rouge** : clique sur le travail, ouvre l'étape en erreur, copie le message
   et envoie-le moi. Comme je n'ai pas pu compiler le code moi-même, il est possible
   qu'il reste une petite erreur à corriger ensemble.
4. Quand c'est vert, une nouvelle branche **deploy** apparaît dans le dépôt : elle contient
   le site déjà compilé.

Si l'onglet Actions est vide : **Settings → Actions → General** → autorise les actions,
puis **Actions → Compiler le site… → Run workflow**.

Si l'étape finale échoue avec une erreur de permission : **Settings → Actions → General →
Workflow permissions → Read and write permissions → Save**, puis relance.

## Étape 4 — Publier sur Vercel

1. Va sur https://vercel.com → connecte-toi (avec GitHub, c'est le plus simple).
2. **Add New… → Project** → choisis le dépôt `tableur-pro` → **Import**.
3. Réglages à faire avant de cliquer sur Deploy :
   - **Framework Preset** : `Other`
   - **Build Command** : active **Override** et laisse **vide**
   - **Output Directory** : active **Override** et écris `.`
   - **Install Command** : active **Override** et laisse **vide**
4. **Deploy**. (Ce premier déploiement publie le code source de `main` et ne montrera pas
   l'application : c'est normal, on règle ça juste après.)
5. Dans le projet Vercel : **Settings → Environments → Production → Branch Tracking**
   (ou **Settings → Git → Production Branch** selon la version de l'interface) et mets
   la branche **`deploy`**.
6. Onglet **Deployments** → sur le dernier déploiement de la branche `deploy` : **Redeploy**
   (ou relance le workflow GitHub). Ouvre le lien : ton application s'affiche.

À partir de là, chaque fois que tu modifies le code sur `main`, GitHub recompile et Vercel
republie tout seul.

---

## Utiliser la démo

- **Admin** (par défaut) : voit les formules, peut générer le tableau de bord (bouton
  « Macro »), créer des TCD, masquer / protéger des feuilles.
- **Utilisateur** (bouton en haut à droite) : saisit dans les cellules non protégées, ne voit
  pas les formules, ne peut pas en taper, ne voit pas les feuilles masquées.
- Feuille **Calculs** : exemples SOMME.SI, SI, RECHERCHEV, NB.SI… Essaie en
  utilisateur de changer le n° de commande (`ORD-00010`) : les formules se recalculent.
- Formules disponibles : SOMME, MOYENNE, MIN, MAX, MEDIANE, NB, NBVAL, SI, SIERREUR, ET, OU,
  NON, ABS, ENT, ARRONDI, PUISSANCE, RACINE, SOMME.SI, SOMME.SI.ENS, NB.SI, NB.SI.ENS,
  MOYENNE.SI, RECHERCHEV, CONCATENER, GAUCHE, DROITE, NBCAR, MAJUSCULE, MINUSCULE,
  SUPPRESPACE, ESTVIDE, ESTNUM. Séparateur d'arguments : `;` (ou `,`).
- Clavier : flèches, Entrée, Tab, F2 (modifier), Suppr (effacer), taper pour remplacer.

## Limites connues du prototype

- Un seul utilisateur à la fois, tout est en mémoire : **recharger la page remet la démo à zéro**.
- Les rôles sont simulés par un bouton. Les vrais droits (comptes, mots de passe) demandent
  un serveur : c'est l'étape 2 et 3 de la feuille de route, avec l'IT.
- Pas de VBA : la macro « tableau de bord universel » est réécrite en Dart (bouton Macro).
- Pas encore d'import .xlsx, de mise en forme (couleurs, bordures), de copier-coller,
  de graphiques à la demande ni de dates réelles Excel (les dates sont du texte jj/mm/aaaa).
