// Tableur Pro : prototype de tableur type Excel (démo, données fictives).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dashboard_view.dart';
import 'demo_data.dart';
import 'grid_view.dart';
import 'models.dart';
import 'pivot_view.dart';
import 'workbook.dart';

void main() {
  runApp(const TableurApp());
}

const Color kGreen = Color(0xFF217346);

class TableurApp extends StatelessWidget {
  const TableurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tableur Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: kGreen,
        scaffoldBackgroundColor: const Color(0xFFF6F7F8),
      ),
      home: const _Boot(),
    );
  }
}

class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late final Future<Workbook> _future = _load();

  Future<Workbook> _load() async {
    final csv = await rootBundle.loadString('assets/donnees_ventes.csv');
    return buildDemoWorkbook(csv);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Workbook>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(body: Center(child: Text('Erreur de chargement : ${snap.error}')));
        }
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return Shell(wb: snap.data!);
      },
    );
  }
}

class Shell extends StatelessWidget {
  final Workbook wb;
  const Shell({super.key, required this.wb});

  void _say(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: wb,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _topBar(context),
                _toolbar(context),
                Expanded(child: _body()),
                _tabs(context),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body() {
    final sh = wb.cur;
    switch (sh.kind) {
      case SheetKind.grid:
        return GridSheetView(key: ValueKey('g${wb.current}'), wb: wb, sheetIndex: wb.current);
      case SheetKind.dashboard:
        return DashboardView(key: ValueKey('d${wb.current}'), wb: wb, sheetIndex: wb.current);
      case SheetKind.pivot:
        return PivotView(key: ValueKey('p${wb.current}'), wb: wb, sheetIndex: wb.current);
    }
  }

  Widget _topBar(BuildContext context) {
    return Container(
      color: kGreen,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        spacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.grid_on, color: Colors.white),
              const SizedBox(width: 8),
              const Text('Tableur Pro',
                  style: TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('PROTOTYPE · données fictives · un seul utilisateur',
                    style: TextStyle(color: Colors.white, fontSize: 11)),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Connecté en tant que :',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Admin'),
                avatar: const Icon(Icons.admin_panel_settings, size: 16),
                selected: wb.isAdmin,
                onSelected: (_) => wb.setRole(Role.admin),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('Utilisateur'),
                avatar: const Icon(Icons.person_outline, size: 16),
                selected: !wb.isAdmin,
                onSelected: (_) => wb.setRole(Role.user),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    if (!wb.isAdmin) {
      return Container(
        width: double.infinity,
        color: const Color(0xFFFFF4D6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, size: 16, color: Colors.black54),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Mode utilisateur : vous pouvez saisir dans les cellules non protégées. Les formules, le tableau de bord, les TCD et les feuilles masquées sont gérés par l’admin.',
                style: TextStyle(fontSize: 12, color: Colors.black87),
              ),
            ),
          ],
        ),
      );
    }
    final sh = wb.cur;
    return Container(
      width: double.infinity,
      color: const Color(0xFFEFEFEF),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('ADMIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
          FilledButton.icon(
            onPressed: () => _say(context, wb.generateDashboard()),
            icon: const Icon(Icons.dashboard_customize, size: 18),
            label: const Text('Macro : générer le tableau de bord'),
          ),
          OutlinedButton.icon(
            onPressed: wb.addPivot,
            icon: const Icon(Icons.pivot_table_chart_outlined, size: 18),
            label: const Text('Nouveau TCD'),
          ),
          OutlinedButton.icon(
            onPressed: wb.addGrid,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Nouvelle feuille'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              if (!wb.toggleHidden(wb.current)) {
                _say(context, 'Impossible : il faut garder au moins une feuille visible.');
              } else {
                _say(
                    context,
                    wb.cur.hidden
                        ? 'Feuille masquée pour les utilisateurs (vous la voyez encore en tant qu’admin).'
                        : 'Feuille de nouveau visible pour tous.');
              }
            },
            icon: Icon(sh.hidden ? Icons.visibility : Icons.visibility_off_outlined, size: 18),
            label: Text(sh.hidden ? 'Afficher la feuille' : 'Masquer la feuille'),
          ),
          if (sh.kind == SheetKind.grid)
            OutlinedButton.icon(
              onPressed: () => wb.toggleProtect(wb.current),
              icon: Icon(sh.protected ? Icons.lock : Icons.lock_open, size: 18),
              label: Text(sh.protected ? 'Feuille protégée' : 'Protéger la feuille'),
            ),
          Tooltip(
            message: 'Étape 4 de la feuille de route : import / export .xlsx (admin uniquement)',
            child: const OutlinedButton(
              onPressed: null,
              child: Text('Importer .xlsx (bientôt)'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs(BuildContext context) {
    final vis = wb.visibleSheets;
    return Container(
      height: 40,
      color: const Color(0xFFE6E6E6),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final i in vis) _tab(i),
        ],
      ),
    );
  }

  Widget _tab(int i) {
    final sh = wb.sheets[i];
    final sel = i == wb.current;
    IconData icon;
    switch (sh.kind) {
      case SheetKind.grid:
        icon = Icons.table_chart_outlined;
        break;
      case SheetKind.dashboard:
        icon = Icons.dashboard_outlined;
        break;
      case SheetKind.pivot:
        icon = Icons.pivot_table_chart_outlined;
        break;
    }
    return InkWell(
      onTap: () => wb.selectSheet(i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: sel ? Colors.white : Colors.transparent,
          border: Border(
            top: BorderSide(color: sel ? kGreen : Colors.transparent, width: 3),
            right: const BorderSide(color: Color(0xFFD0D0D0)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: sel ? kGreen : Colors.black54),
            const SizedBox(width: 6),
            Text(sh.name,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                    color: sh.hidden ? Colors.black38 : Colors.black87)),
            if (sh.hidden) ...[
              const SizedBox(width: 4),
              const Icon(Icons.visibility_off_outlined, size: 14, color: Colors.black38),
            ],
            if (sh.protected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.lock, size: 13, color: Colors.black45),
            ],
          ],
        ),
      ),
    );
  }
}
