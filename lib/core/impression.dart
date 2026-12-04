// Ouvre un document HTML dans un nouvel onglet du navigateur, prêt à imprimer
// ou à enregistrer en PDF (bouton « Imprimer / PDF » en haut du document).
//
// La fonction JavaScript `ouvrirDocument` est définie dans web/index.html.
// Ce fichier ne fonctionne que dans le navigateur (application web).

import 'dart:js_interop';

@JS('ouvrirDocument')
external void _ouvrirDocument(JSString html);

void ouvrirDocument(String html) => _ouvrirDocument(html.toJS);
