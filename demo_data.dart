// Construit le classeur de démonstration : données de ventes (fictives) + feuille de calculs.
import 'format.dart';
import 'models.dart';
import 'workbook.dart';

final RegExp _reAddr = RegExp(r'^([A-Z]+)(\d+)$');

void _put(SheetData s, String addr, String text) {
  final m = _reAddr.firstMatch(addr)!;
  final c = colIndex(m.group(1)!);
  final r = int.parse(m.group(2)!) - 1;
  s.raw[r][c] = text;
}

Workbook buildDemoWorkbook(String csv) {
  final lines = csv.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
  final nRows = lines.length;
  final data = SheetData.grid('Données', rows: nRows + 30, cols: 26);
  for (var r = 0; r < nRows; r++) {
    final parts = lines[r].split(',');
    for (var c = 0; c < parts.length && c < 26; c++) {
      data.raw[r][c] = parts[c];
    }
  }
  data.headerRows.add(0);
  const widths = [92.0, 120.0, 120.0, 110.0, 110.0, 100.0, 110.0, 84.0, 100.0, 90.0, 100.0, 84.0];
  for (var i = 0; i < widths.length; i++) {
    data.colWidths[i] = widths[i];
  }

  // Feuille "Calculs" : formules visibles uniquement par l'admin
  final calc = SheetData.grid('Calculs', rows: 60, cols: 12);
  calc.colWidths[0] = 230;
  calc.colWidths[1] = 120;
  calc.colWidths[2] = 120;
  calc.colWidths[3] = 120;
  calc.colWidths[4] = 100;
  calc.colWidths[5] = 190;
  calc.headerRows.addAll([0, 2, 11, 12, 16]);

  _put(calc, 'A1', 'Calculs et formules (démonstration)');
  for (final e in {
    'A3': 'Région',
    'B3': 'Ventes',
    'C3': 'Coût',
    'D3': 'Marge',
    'E3': 'Marge %',
    'F3': 'Position',
  }.entries) {
    _put(calc, e.key, e.value);
  }
  const regions = ['Algiers', 'Annaba', 'Blida', 'Constantine', 'Oran', 'Setif'];
  for (var i = 0; i < regions.length; i++) {
    final n = 4 + i;
    _put(calc, 'A$n', regions[i]);
    _put(calc, 'B$n', '=SOMME.SI(Données!E:E;A$n;Données!I:I)');
    _put(calc, 'C$n', '=SOMME.SI(Données!E:E;A$n;Données!K:K)');
    _put(calc, 'D$n', '=B$n-C$n');
    _put(calc, 'E$n', '=ARRONDI(D$n/B$n*100;1)');
    _put(calc, 'F$n', '=SI(E$n>=\$E\$10;"Au-dessus de la moyenne";"Sous la moyenne")');
  }
  _put(calc, 'A10', 'Total');
  _put(calc, 'B10', '=SOMME(B4:B9)');
  _put(calc, 'C10', '=SOMME(C4:C9)');
  _put(calc, 'D10', '=B10-C10');
  _put(calc, 'E10', '=ARRONDI(D10/B10*100;1)');

  _put(calc, 'A12', 'Recherche d’une commande (RECHERCHEV)');
  _put(calc, 'A13', 'N° de commande (modifiable)');
  _put(calc, 'B13', 'Produit');
  _put(calc, 'C13', 'Région');
  _put(calc, 'D13', 'Ventes');
  _put(calc, 'A14', 'ORD-00005');
  _put(calc, 'B14', '=SIERREUR(RECHERCHEV(\$A14;Données!\$B:\$L;2;FAUX);"Introuvable")');
  _put(calc, 'C14', '=SIERREUR(RECHERCHEV(\$A14;Données!\$B:\$L;4;FAUX);"Introuvable")');
  _put(calc, 'D14', '=SIERREUR(RECHERCHEV(\$A14;Données!\$B:\$L;8;FAUX);"Introuvable")');

  _put(calc, 'A17', 'Statistiques générales');
  _put(calc, 'A18', 'Nombre de commandes');
  _put(calc, 'B18', '=NBVAL(Données!B:B)-1');
  _put(calc, 'A19', 'Vente maximale');
  _put(calc, 'B19', '=MAX(Données!I:I)');
  _put(calc, 'A20', 'Vente moyenne');
  _put(calc, 'B20', '=ARRONDI(MOYENNE(Données!I:I);2)');
  _put(calc, 'A21', 'Lignes avec retours');
  _put(calc, 'B21', '=NB.SI(Données!L:L;">0")');
  _put(calc, 'A22', 'Part des ventes Online (%)');
  _put(calc, 'B22', '=ARRONDI(SOMME.SI(Données!G:G;"Online";Données!I:I)/SOMME(Données!I:I)*100;1)');

  final wb = Workbook();
  wb.sheets.add(data);
  wb.sheets.add(calc);
  return wb;
}
