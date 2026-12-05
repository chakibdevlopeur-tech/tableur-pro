// Charge les données de démonstration depuis les fichiers CSV du dossier assets/donnees/.
// Pour changer les données de démo : ouvre le CSV avec Excel, modifie, enregistre en
// "CSV UTF-8 (séparateur point-virgule)" puis remets-le dans le dossier.

import 'package:flutter/services.dart' show rootBundle;

import '../domain/entites.dart';
import 'csv.dart';
import 'depot.dart';
import 'parametres.dart';

Future<List<Ligne>> _lire(String nom) async =>
    lireCsv(await rootBundle.loadString('assets/donnees/$nom.csv'));

Future<DepotDonnees> chargerDepotDemo() async {
  final u = await _lire('utilisateurs');
  final s = await _lire('structures');
  final t = await _lire('tables');
  final p = await _lire('permissions');
  final e = await _lire('exercices');
  final n = await _lire('nomenclature');
  final b = await _lire('budgets');
  final m = await _lire('mouvements');
  final g = await _lire('engagements');
  final o = await _lire('operations');
  final r = await _lire('parametres');
  final li = await _lire('listes');
  return DepotDonnees(
    utilisateurs: u.map(Utilisateur.depuisLigne).toList(),
    structures: s.map(Structure.depuisLigne).toList(),
    tables: t.map(TableMeta.depuisLigne).toList(),
    permissions: p.map(Permission.depuisLigne).toList(),
    exercices: e.map(Exercice.depuisLigne).toList(),
    nomenclature: n.map(LigneParam.depuisLigne).toList(),
    budgets: b.map(LigneBudget.depuisLigne).toList(),
    mouvements: m.map(Mouvement.depuisLigne).toList(),
    engagements: g.map(Engagement.depuisLigne).toList(),
    operations: o.map(Operation.depuisLigne).toList(),
    parametres: Parametres([
      for (final x in r) Parametre(x['Cle'] ?? '', x['Valeur'] ?? '', x['Description'] ?? ''),
    ]),
    listes: Listes([
      for (final x in li)
        ValeurListe(x['Liste'] ?? '', (x['Valeur'] ?? '').trim(), int.tryParse(x['Ordre'] ?? '') ?? 0,
            (x['Actif'] ?? 'Oui') == 'Oui'),
    ]),
  );
}
