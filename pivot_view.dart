// Tableau croisé dynamique (TCD) : réglé par l'admin, lisible par tous.
import 'package:flutter/material.dart';

import 'dashboard_logic.dart';
import 'format.dart';
import 'models.dart';
import 'table_data.dart';
import 'workbook.dart';

class PivotView extends StatelessWidget {
  final Workbook wb;
  final int sheetIndex;
  const PivotView({super.key, required this.wb, required this.sheetIndex});

  @override
  Widget build(BuildContext context) {
    final sh = wb.sheets[sheetIndex];
    final cfg = sh.pivot!;
    final t = wb.tableData();
    final res = computePivot(t, cfg);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sh.name,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text('Tableau croisé dynamique sur la feuille « ${wb.sheets[wb.dataSheet].name} »',
              style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 12),
          if (wb.isAdmin) _config(t, cfg) else _readOnlyInfo(t, cfg),
          const SizedBox(height: 14),
          if (res == null)
            const Text('Choisissez au moins un champ en lignes et un champ de valeurs.')
          else
            _table(res, cfg),
        ],
      ),
    );
  }

  Widget _readOnlyInfo(TableData t, PivotConfig cfg) {
    String h(int? c) => (c == null || c >= t.headers.length) ? '—' : t.headers[c];
    return Row(children: [
      const Icon(Icons.lock_outline, size: 16, color: Colors.black45),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          'Lignes : ${h(cfg.rowField)} · Colonnes : ${h(cfg.colField)} · ${aggLabel(cfg.agg)} de ${h(cfg.valueField)}  (réglages réservés à l’admin)',
          style: const TextStyle(color: Colors.black54),
        ),
      ),
    ]);
  }

  Widget _config(TableData t, PivotConfig cfg) {
    final all = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++) MapEntry(c, t.headers[c])
    ];
    final nums = <MapEntry<int, String>>[
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.number) MapEntry(c, t.headers[c])
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E3E3)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _drop('Lignes', cfg.rowField, all, false, (v) => cfg.rowField = v),
          _drop('Colonnes', cfg.colField, all, true, (v) => cfg.colField = v),
          _drop('Valeurs', cfg.valueField, nums, true, (v) => cfg.valueField = v),
          SizedBox(
            width: 170,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Calcul',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<PivotAgg>(
                  value: cfg.agg,
                  isDense: true,
                  isExpanded: true,
                  items: [
                    for (final a in PivotAgg.values)
                      DropdownMenuItem(value: a, child: Text(aggLabel(a))),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    cfg.agg = v;
                    wb.refresh();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drop(String label, int? value, List<MapEntry<int, String>> items, bool allowNone,
      void Function(int?) set) {
    final valid = items.any((e) => e.key == value);
    return SizedBox(
      width: 190,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: valid ? value : -1,
            isDense: true,
            isExpanded: true,
            items: [
              if (allowNone || !valid) const DropdownMenuItem(value: -1, child: Text('—')),
              for (final e in items) DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) {
              set(v == null || v < 0 ? null : v);
              wb.refresh();
            },
          ),
        ),
      ),
    );
  }

  Widget _table(PivotResult res, PivotConfig cfg) {
    const sep = '\u0001';
    final hasCols = cfg.colField != null;
    final cols = hasCols ? res.colKeys : <String>[];
    String f(double? v) => v == null ? '' : fmtNum(v);

    Widget cell(String text,
        {bool bold = false,
        bool right = true,
        Color? bg,
        Color? fg}) {
      return Container(
        height: 30,
        color: bg,
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: fg ?? Colors.black87)),
      );
    }

    const headBg = Color(0xFFE4F1EA);
    const totBg = Color(0xFFF3F3F3);

    final rows = <TableRow>[
      TableRow(children: [
        cell('Étiquettes de lignes', bold: true, right: false, bg: headBg),
        for (final c in cols) cell(c, bold: true, bg: headBg),
        cell(hasCols ? 'Total' : aggLabel(cfg.agg), bold: true, bg: headBg),
      ]),
      for (final r in res.rowKeys)
        TableRow(children: [
          cell(r, right: false, bg: Colors.white),
          for (final c in cols)
            Builder(builder: (context) {
              final v = res.cells['$r$sep$c'];
              final a = (v == null || res.maxCell <= 0) ? 0.0 : (v / res.maxCell).clamp(0.0, 1.0).toDouble();
              return cell(f(v),
                  bg: Color.fromARGB((a * 150).round(), 33, 115, 70),
                  fg: a > 0.65 ? Colors.white : Colors.black87);
            }),
          cell(f(res.rowTotals[r]), bold: true, bg: totBg),
        ]),
      TableRow(children: [
        cell('Total général', bold: true, right: false, bg: totBg),
        for (final c in cols) cell(f(res.colTotals[c]), bold: true, bg: totBg),
        cell(f(res.grand), bold: true, bg: totBg),
      ]),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const FixedColumnWidth(104),
        columnWidths: const {0: FixedColumnWidth(190)},
        border: TableBorder.all(color: const Color(0xFFE0E0E0)),
        children: rows,
      ),
    );
  }
}
