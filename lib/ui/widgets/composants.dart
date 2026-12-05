// Petits composants réutilisés partout : puces de statut, en-tête de page, filtres, messages.

import 'package:flutter/material.dart';

import '../../config/valeurs.dart';
import '../dashboard/dash_theme.dart';

/// Couleur associée à un statut (même vocabulaire que les listes de l'Excel).
Color couleurStatut(String statut, DashTheme th) {
  switch (statut) {
    case Alerte.ok:
    case StatutMouvement.valide:
    case StatutVisa.vise:
    case StatutOperation.comptabilise:
    case 'Active':
    case 'Actif':
      return th.pos;
    case StatutMouvement.enAttente:
    case StatutVisa.enAttente:
    case StatutOperation.enCours:
    case Alerte.seuil:
    case Alerte.sousObjectif:
      return th.warn;
    case StatutMouvement.rejete:
    case StatutOperation.annule:
    case Alerte.surEngage:
    case Alerte.depassement:
    case 'Inactive':
    case 'Inactif':
      return th.bad;
    default:
      return th.ink2;
  }
}

/// Petite pastille colorée avec un texte (statut, alerte...).
class Puce extends StatelessWidget {
  final String texte;
  final Color couleur;
  const Puce(this.texte, this.couleur, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withAlpha(36),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: couleur.withAlpha(90), width: .75),
      ),
      child: Text(texte,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: couleur)),
    );
  }
}

class PuceStatut extends StatelessWidget {
  final String statut;
  final DashTheme th;
  const PuceStatut(this.statut, this.th, {super.key});

  @override
  Widget build(BuildContext context) => Puce(statut, couleurStatut(statut, th));
}

/// Titre de page + sous-titre + boutons d'action à droite.
class EnteteDePage extends StatelessWidget {
  final String titre;
  final String sousTitre;
  final List<Widget> actions;
  final DashTheme th;
  const EnteteDePage({
    super.key,
    required this.titre,
    required this.sousTitre,
    required this.th,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(titre,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: th.ink)),
              const SizedBox(height: 2),
              Text(sousTitre, style: TextStyle(fontSize: 12, color: th.ink2)),
            ],
          ),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }
}

/// Carte avec fond, bordure fine et ombre : le "bloc" de base de l'interface.
class Carte extends StatelessWidget {
  final Widget child;
  final DashTheme th;
  final EdgeInsets padding;
  const Carte({super.key, required this.child, required this.th, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: th.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: th.line, width: .75),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(th.night ? 70 : 18),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Bouton principal (dégradé) ou secondaire (contour), cohérent avec le tableau de bord.
class BoutonAction extends StatelessWidget {
  final String texte;
  final IconData icone;
  final VoidCallback? onTap;
  final DashTheme th;
  final bool principal;
  final Color? couleur;
  const BoutonAction({
    super.key,
    required this.texte,
    required this.icone,
    required this.th,
    required this.onTap,
    this.principal = false,
    this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    final actif = onTap != null;
    final fg = principal ? Colors.white : (couleur ?? th.ink);
    return Opacity(
      opacity: actif ? 1 : .45,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: principal ? LinearGradient(colors: [th.g1, th.g2]) : null,
            color: principal ? null : th.glass,
            borderRadius: BorderRadius.circular(18),
            border: principal ? null : Border.all(color: th.line, width: .75),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 17, color: principal ? Colors.white : (couleur ?? th.primary)),
            const SizedBox(width: 7),
            Text(texte, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
          ]),
        ),
      ),
    );
  }
}

/// Liste déroulante compacte pour filtrer (avec une entrée « Tous »).
class FiltreChoix extends StatelessWidget {
  final String label;
  final String valeur; // '' = tous
  final List<MapEntry<String, String>> options; // valeur -> libellé
  final ValueChanged<String> onChanged;
  final DashTheme th;
  final double largeur;
  const FiltreChoix({
    super.key,
    required this.label,
    required this.valeur,
    required this.options,
    required this.onChanged,
    required this.th,
    this.largeur = 190,
  });

  @override
  Widget build(BuildContext context) {
    final ok = valeur.isEmpty || options.any((o) => o.key == valeur);
    return SizedBox(
      width: largeur,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: ok ? valeur : '',
            isDense: true,
            isExpanded: true,
            items: [
              const DropdownMenuItem(value: '', child: Text('Tous')),
              for (final o in options)
                DropdownMenuItem(value: o.key, child: Text(o.value, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => onChanged(v ?? ''),
          ),
        ),
      ),
    );
  }
}

/// Champ de recherche.
class ChampRecherche extends StatelessWidget {
  final ValueChanged<String> onChanged;
  final double largeur;
  const ChampRecherche({super.key, required this.onChanged, this.largeur = 240});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largeur,
      child: TextField(
        onChanged: onChanged,
        decoration: const InputDecoration(
          labelText: 'Rechercher',
          prefixIcon: Icon(Icons.search, size: 20),
        ),
      ),
    );
  }
}

void afficherMessage(BuildContext context, String texte, {bool erreur = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texte),
      backgroundColor: erreur ? Colors.red.shade800 : null,
      duration: Duration(seconds: erreur ? 6 : 3),
    ));
}

/// Affiche une liste d'erreurs de règles métier dans une boîte de dialogue.
Future<void> afficherErreurs(BuildContext context, String titre, List<String> erreurs) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in erreurs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.error_outline, size: 18, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(e)),
                ]),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Compris'))],
    ),
  );
}

Future<bool> confirmer(BuildContext context, String titre, String texte,
    {String boutonOk = 'Confirmer'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: SizedBox(width: 420, child: Text(texte)),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(boutonOk)),
      ],
    ),
  );
  return r ?? false;
}

/// Mise en page standard d'une page « liste » : en-tête, filtres, tableau qui remplit l'écran.
class PageListe extends StatelessWidget {
  final DashTheme th;
  final String titre;
  final String sousTitre;
  final List<Widget> actions;
  final List<Widget> filtres;
  final Widget grille;
  final Widget? bandeau; // message sous le titre (ex : exercice clôturé)
  const PageListe({
    super.key,
    required this.th,
    required this.titre,
    required this.sousTitre,
    required this.grille,
    this.actions = const [],
    this.filtres = const [],
    this.bandeau,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EnteteDePage(titre: titre, sousTitre: sousTitre, th: th, actions: actions),
          if (bandeau != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: bandeau),
          if (filtres.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: filtres),
            ),
          Expanded(child: Carte(th: th, padding: const EdgeInsets.all(6), child: grille)),
        ],
      ),
    );
  }
}

/// Bandeau d'information coloré (ex : « Exercice clôturé : lecture seule »).
class Bandeau extends StatelessWidget {
  final String texte;
  final IconData icone;
  final Color couleur;
  const Bandeau(this.texte, this.icone, this.couleur, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: couleur.withAlpha(30),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: couleur.withAlpha(110), width: .75),
      ),
      child: Row(children: [
        Icon(icone, size: 18, color: couleur),
        const SizedBox(width: 8),
        Expanded(child: Text(texte, style: TextStyle(fontSize: 12.5, color: couleur))),
      ]),
    );
  }
}

/// Affiché à la place d'une page quand l'utilisateur n'a aucun droit sur la table.
class AccesRefuse extends StatelessWidget {
  final DashTheme th;
  final String table;
  const AccesRefuse({super.key, required this.th, required this.table});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Carte(
        th: th,
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline, size: 40, color: th.warn),
          const SizedBox(height: 10),
          Text('Accès non autorisé', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: th.ink)),
          const SizedBox(height: 6),
          SizedBox(
            width: 340,
            child: Text(
              'Tu n\'as aucun droit sur la table « $table ». '
              'Demande au Département Budget de te l\'accorder (feuille Permission).',
              textAlign: TextAlign.center,
              style: TextStyle(color: th.ink2),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Petit bouton-icône d'action dans une ligne de tableau.
class IconeAction extends StatelessWidget {
  final IconData icone;
  final String aide;
  final Color couleur;
  final VoidCallback? onTap;
  const IconeAction({super.key, required this.icone, required this.aide, required this.couleur, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: aide,
      visualDensity: VisualDensity.compact,
      iconSize: 19,
      color: couleur,
      onPressed: onTap,
      icon: Icon(icone),
    );
  }
}
