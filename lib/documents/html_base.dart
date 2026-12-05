// Briques communes des documents imprimables : style, en-tête, tableaux, signatures.
// Les documents sont des pages HTML : le navigateur sait les imprimer ou les enregistrer en PDF.
// Pour changer l'allure de TOUS les documents (police, couleurs, marges) : modifie `_css`.

import '../core/format.dart';

/// Protège le texte saisi (évite que < ou & cassent la page).
String esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String montant(double v) => esc(fmtMontant(v));

const String _css = '''
  @page { size: A4; margin: 14mm; }
  * { box-sizing: border-box; }
  body { font-family: "Segoe UI", Arial, sans-serif; color: #111827; font-size: 12px; margin: 0; padding: 18px; }
  .barre { position: sticky; top: 0; background: #eef2ff; border: 1px solid #c7d2fe; padding: 10px 14px;
           margin: -18px -18px 18px; display: flex; gap: 12px; align-items: center; }
  .barre button { background: #4f46e5; color: #fff; border: 0; padding: 8px 16px; border-radius: 6px;
                  font-size: 13px; cursor: pointer; }
  .entete { display: flex; justify-content: space-between; border-bottom: 2px solid #111827; padding-bottom: 8px; }
  .entete .org { font-weight: 700; font-size: 13px; }
  .entete .ref { text-align: right; font-size: 11px; color: #374151; }
  h1 { text-align: center; font-size: 18px; margin: 18px 0 4px; text-transform: uppercase; letter-spacing: .5px; }
  .sous-titre { text-align: center; color: #4b5563; margin-bottom: 16px; }
  table { border-collapse: collapse; width: 100%; margin: 8px 0 14px; }
  th, td { border: 1px solid #9ca3af; padding: 5px 7px; vertical-align: top; }
  th { background: #e5e7eb; text-align: left; font-size: 11px; }
  td.n, th.n { text-align: right; white-space: nowrap; }
  tr.total td { font-weight: 700; background: #f3f4f6; }
  tr.groupe td { font-weight: 700; background: #eef2ff; }
  .fiche td.lib { width: 32%; background: #f3f4f6; font-weight: 600; }
  .alerte-DEPASSEMENT, .alerte-SURENGAGE { color: #b91c1c; font-weight: 700; }
  .alerte-SOUSOBJECTIF { color: #b45309; font-weight: 700; }
  .alerte-SEUIL { color: #b45309; font-weight: 700; }
  .signatures { display: flex; gap: 14px; margin-top: 26px; page-break-inside: avoid; }
  .signatures .case { flex: 1; border: 1px solid #6b7280; height: 120px; padding: 6px 8px; font-size: 11px; }
  .signatures .case b { display: block; margin-bottom: 4px; }
  .pied { margin-top: 18px; font-size: 10px; color: #6b7280; border-top: 1px solid #d1d5db; padding-top: 6px; }
  @media print { .barre { display: none; } body { padding: 0; } }
''';

/// Enveloppe un contenu dans une page HTML complète avec la barre « Imprimer / PDF ».
String page({
  required String titreOnglet,
  required String corps,
  bool paysage = false,
}) {
  final css = paysage ? _css.replaceFirst('size: A4;', 'size: A4 landscape;') : _css;
  return '''<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8"><title>${esc(titreOnglet)}</title>
<style>$css</style></head><body>
<div class="barre"><button onclick="window.print()">Imprimer / Enregistrer en PDF</button>
<span>Astuce : dans la fenêtre d'impression, choisissez « Enregistrer au format PDF ».</span></div>
$corps
</body></html>''';
}

String entete({
  required String reference,
  required String date,
  required String organisation,
  required String application,
}) =>
    '''
<div class="entete">
  <div><div class="org">${esc(organisation)}</div>
       <div>${esc(application)}</div></div>
  <div class="ref">${esc(reference)}<br>Édité le ${esc(date)}</div>
</div>''';

String titre(String t, [String sous = '']) => '''
<h1>${esc(t)}</h1>${sous.isEmpty ? '' : '<div class="sous-titre">${esc(sous)}</div>'}''';

/// Tableau à deux colonnes (libellé / valeur) pour les fiches.
String ficheTable(List<MapEntry<String, String>> lignes) {
  final b = StringBuffer('<table class="fiche">');
  for (final l in lignes) {
    b.write('<tr><td class="lib">${esc(l.key)}</td><td>${l.value}</td></tr>');
  }
  b.write('</table>');
  return b.toString();
}

/// Cases de signature. `cases` = titres des cases (ex : « Le demandeur », « Visa »...).
String signatures(List<String> cases) {
  final b = StringBuffer('<div class="signatures">');
  for (final c in cases) {
    b.write('<div class="case"><b>${esc(c)}</b>Nom, date et signature :</div>');
  }
  b.write('</div>');
  return b.toString();
}

String pied(String texte) => '<div class="pied">${esc(texte)}</div>';

String classeAlerte(String alerte) => 'alerte-${alerte.replaceAll('É', 'E').replaceAll('-', '').replaceAll(' ', '')}';
