// Tableau de données réutilisable : en-têtes triables, lignes défilantes, ligne de totaux.
// Toutes les pages (budget, mouvements, engagements...) l'utilisent : on décrit juste
// les colonnes (voir `Colonne`) et on donne la liste des lignes.

import 'package:flutter/material.dart';

import '../dashboard/dash_theme.dart';

class Colonne<T> {
  final String titre;
  final double largeur;
  final String Function(T) texte;
  final bool droite;

  /// Valeur utilisée pour trier (nombre ou texte). Si absent, la colonne n'est pas triable.
  final Comparable<Object> Function(T)? tri;

  /// Contenu personnalisé de la cellule (puce de statut, boutons...). Sinon on affiche `texte`.
  final Widget Function(BuildContext, T)? cellule;

  const Colonne(
    this.titre,
    this.largeur,
    this.texte, {
    this.droite = false,
    this.tri,
    this.cellule,
  });
}

class GrilleDonnees<T> extends StatefulWidget {
  final List<Colonne<T>> colonnes;
  final List<T> lignes;
  final DashTheme th;
  final void Function(T)? onTap;

  /// Textes de la ligne de totaux (un par colonne, '' si rien). Optionnel.
  final List<String>? totaux;
  final String messageVide;

  const GrilleDonnees({
    super.key,
    required this.colonnes,
    required this.lignes,
    required this.th,
    this.onTap,
    this.totaux,
    this.messageVide = 'Aucune donnée à afficher.',
  });

  @override
  State<GrilleDonnees<T>> createState() => _GrilleDonneesState<T>();
}

class _GrilleDonneesState<T> extends State<GrilleDonnees<T>> {
  int? _colTri;
  bool _asc = true;

  List<T> _tries() {
    final l = List<T>.of(widget.lignes);
    final c = _colTri;
    if (c == null) return l;
    final f = widget.colonnes[c].tri;
    if (f == null) return l;
    l.sort((a, b) {
      final r = Comparable.compare(f(a), f(b));
      return _asc ? r : -r;
    });
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final th = widget.th;
    final cols = widget.colonnes;
    return LayoutBuilder(builder: (context, bc) {
      final somme = cols.fold<double>(0, (a, c) => a + c.largeur);
      final dispo = bc.maxWidth.isFinite ? bc.maxWidth : somme;
      final facteur = dispo > somme ? dispo / somme : 1.0;
      final largeurs = [for (final c in cols) c.largeur * facteur];
      final total = largeurs.fold<double>(0, (a, b) => a + b);
      final lignes = _tries();

      Widget cellule(int i, Widget w) => SizedBox(
            width: largeurs[i],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(
                alignment: cols[i].droite ? Alignment.centerRight : Alignment.centerLeft,
                child: w,
              ),
            ),
          );

      final entete = Container(
        height: 38,
        decoration: BoxDecoration(
          color: th.surf2,
          border: Border(bottom: BorderSide(color: th.line)),
        ),
        child: Row(children: [
          for (var i = 0; i < cols.length; i++)
            cellule(
              i,
              InkWell(
                onTap: cols[i].tri == null
                    ? null
                    : () => setState(() {
                          if (_colTri == i) {
                            _asc = !_asc;
                          } else {
                            _colTri = i;
                            _asc = true;
                          }
                        }),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(cols[i].titre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700, color: th.ink2)),
                  ),
                  if (_colTri == i)
                    Icon(_asc ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 13, color: th.primary),
                ]),
              ),
            ),
        ]),
      );

      final corps = lignes.isEmpty
          ? Center(child: Text(widget.messageVide, style: TextStyle(color: th.ink2)))
          : ListView.builder(
              itemExtent: 42,
              itemCount: lignes.length,
              itemBuilder: (context, r) {
                final ligne = lignes[r];
                return InkWell(
                  onTap: widget.onTap == null ? null : () => widget.onTap!(ligne),
                  child: Container(
                    decoration: BoxDecoration(
                      color: r.isOdd ? th.surf2.withAlpha(th.night ? 90 : 120) : Colors.transparent,
                      border: Border(bottom: BorderSide(color: th.line, width: .5)),
                    ),
                    child: Row(children: [
                      for (var i = 0; i < cols.length; i++)
                        cellule(
                          i,
                          cols[i].cellule != null
                              ? cols[i].cellule!(context, ligne)
                              : Text(cols[i].texte(ligne),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: cols[i].droite ? TextAlign.right : TextAlign.left,
                                  style: TextStyle(fontSize: 12.5, color: th.ink)),
                        ),
                    ]),
                  ),
                );
              },
            );

      Widget pied = const SizedBox.shrink();
      if (widget.totaux != null) {
        pied = Container(
          height: 40,
          decoration: BoxDecoration(
            color: th.mix(th.card, th.primary, .12),
            border: Border(top: BorderSide(color: th.primary.withAlpha(120))),
          ),
          child: Row(children: [
            for (var i = 0; i < cols.length; i++)
              cellule(
                i,
                Text(i < widget.totaux!.length ? widget.totaux![i] : '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: th.ink)),
              ),
          ]),
        );
      }

      final contenu = SizedBox(
        width: total,
        child: Column(children: [entete, Expanded(child: corps), pied]),
      );

      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: total > dispo
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(height: bc.maxHeight, child: contenu))
            : contenu,
      );
    });
  }
}
