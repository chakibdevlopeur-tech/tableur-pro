// Point d'entrée de l'application « Gestion Budgétaire » (démo).
//
// Organisation du code (chaque dossier a UN rôle) :
//   config/     réglages, listes de valeurs, thème
//   core/       outils généraux (formats, impression)
//   domain/     le métier : entités, calculs, règles, droits   <- le plus important
//   data/       chargement et stockage des données (CSV aujourd'hui, API demain)
//   documents/  fiches à signer et situations (HTML imprimable)
//   state/      état de l'application (utilisateur, exercice, thème)
//   ui/         écrans et composants
// Voir LISEZMOI.md pour le détail.

import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'config/theme.dart';
import 'data/chargeur.dart';
import 'state/app_state.dart';
import 'ui/shell.dart';

void main() {
  runApp(const BudgetApp());
}

class BudgetApp extends StatefulWidget {
  const BudgetApp({super.key});

  @override
  State<BudgetApp> createState() => _BudgetAppState();
}

class _BudgetAppState extends State<BudgetApp> {
  late final Future<AppState> _chargement = chargerDepotDemo().then(AppState.new);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppState>(
      future: _chargement,
      builder: (context, snap) {
        if (snap.hasError) {
          return MaterialApp(
            home: Scaffold(body: Center(child: Text('Erreur de chargement des données : ${snap.error}'))),
          );
        }
        final app = snap.data;
        if (app == null) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return ListenableBuilder(
          listenable: app,
          builder: (context, _) => MaterialApp(
            title: AppConfig.nomAppli,
            debugShowCheckedModeBanner: false,
            theme: construireTheme(app.th),
            home: Coque(app: app),
          ),
        );
      },
    );
  }
}
