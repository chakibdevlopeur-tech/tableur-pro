// Lecture de la feuille de donnees comme un tableau (en-tetes + lignes typees).
import 'format.dart';
import 'formula.dart';
import 'workbook.dart';

enum ColKind { text, number, date }

class TableData {
  final List<String> headers;
  final List<ColKind> kinds;
  final List<bool> virtual; // colonnes calculees (Annee, Mois)
  final List<List<Object?>> rows; // texte -> String, nombre -> double?, date -> DateTime?
  final int? dateCol;
  final Map<int, List<String>> _distinct = {};

  TableData(this.headers, this.kinds, this.virtual, this.rows, this.dateCol);

  /// Valeurs distinctes d'une colonne (en texte), triees.
  List<String> distinct(int c) {
    return _distinct.putIfAbsent(c, () {
      final s = <String>{};
      for (final r in rows) {
        s.add(r[c]?.toString() ?? '');
      }
      final l = s.toList()..sort(naturalCompare);
      return l;
    });
  }

  static TableData build(Workbook wb, int si) {
    final sh = wb.sheets[si];
    var nc = 0;
    while (nc < sh.colCount && wb.displayOf(si, 0, nc).trim().isNotEmpty) {
      nc++;
    }
    final headers = <String>[
      for (var c = 0; c < nc; c++) wb.displayOf(si, 0, c).trim()
    ];

    final raw = <List<Object?>>[];
    for (var r = 1; r < sh.rowCount; r++) {
      var any = false;
      final row = List<Object?>.filled(nc, null, growable: true);
      for (var c = 0; c < nc; c++) {
        final v = wb.valueOf(si, r, c);
        row[c] = v;
        if (v != null && !(v is String && v.trim().isEmpty)) any = true;
      }
      if (any) raw.add(row);
    }

    final kinds = <ColKind>[];
    for (var c = 0; c < nc; c++) {
      var any = false;
      var allNum = true;
      var allDate = true;
      for (final row in raw) {
        final v = row[c];
        if (v == null) continue;
        any = true;
        if (v is! double) allNum = false;
        if (!(v is String && parseDate(v) != null)) allDate = false;
        if (!allNum && !allDate) break;
      }
      kinds.add(!any
          ? ColKind.text
          : allNum
              ? ColKind.number
              : allDate
                  ? ColKind.date
                  : ColKind.text);
    }

    for (final row in raw) {
      for (var c = 0; c < nc; c++) {
        final v = row[c];
        switch (kinds[c]) {
          case ColKind.number:
            row[c] = v is double ? v : null;
            break;
          case ColKind.date:
            row[c] = v is String ? parseDate(v) : null;
            break;
          case ColKind.text:
            row[c] = v == null ? '' : (v is String ? v : displayText(v));
            break;
        }
      }
    }

    final virtual = List<bool>.filled(nc, false, growable: true);
    int? dateCol;
    for (var c = 0; c < nc; c++) {
      if (kinds[c] == ColKind.date) {
        dateCol = c;
        break;
      }
    }
    if (dateCol != null) {
      headers.addAll(['Année', 'Mois']);
      kinds.addAll([ColKind.text, ColKind.text]);
      virtual.addAll([true, true]);
      for (final row in raw) {
        final d = row[dateCol];
        if (d is DateTime) {
          row.add('${d.year}');
          row.add('${d.year}-${d.month.toString().padLeft(2, '0')}');
        } else {
          row.add('');
          row.add('');
        }
      }
    }
    return TableData(headers, kinds, virtual, raw, dateCol);
  }
}
