// Lecture d'un fichier CSV (séparateur `;`, guillemets acceptés).
// Les CSV du dossier assets/donnees/ s'ouvrent et se modifient avec Excel.

import '../domain/entites.dart';

/// Transforme le texte d'un CSV en liste de lignes (clé = nom de colonne).
List<Ligne> lireCsv(String texte, {String separateur = ';'}) {
  final rows = <List<String>>[];
  var champ = StringBuffer();
  var ligne = <String>[];
  var entreGuillemets = false;

  void finChamp() {
    ligne.add(champ.toString());
    champ = StringBuffer();
  }

  void finLigne() {
    finChamp();
    if (!(ligne.length == 1 && ligne[0].trim().isEmpty)) rows.add(ligne);
    ligne = <String>[];
  }

  final t = texte.startsWith('﻿') ? texte.substring(1) : texte;
  for (var i = 0; i < t.length; i++) {
    final c = t[i];
    if (entreGuillemets) {
      if (c == '"') {
        if (i + 1 < t.length && t[i + 1] == '"') {
          champ.write('"');
          i++;
        } else {
          entreGuillemets = false;
        }
      } else {
        champ.write(c);
      }
    } else if (c == '"') {
      entreGuillemets = true;
    } else if (c == separateur) {
      finChamp();
    } else if (c == '\n') {
      finLigne();
    } else if (c != '\r') {
      champ.write(c);
    }
  }
  if (champ.isNotEmpty || ligne.isNotEmpty) finLigne();

  if (rows.isEmpty) return const [];
  final entetes = rows.first.map((e) => e.trim()).toList();
  return [
    for (final r in rows.skip(1))
      {
        for (var i = 0; i < entetes.length; i++) entetes[i]: i < r.length ? r[i] : '',
      }
  ];
}
