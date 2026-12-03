// Le classeur : feuilles, droits (admin / utilisateur), calcul des cellules.
import 'package:flutter/foundation.dart';

import 'dashboard_logic.dart';
import 'format.dart';
import 'formula.dart';
import 'models.dart';
import 'table_data.dart';

class Workbook extends ChangeNotifier implements CellSource {
  Role role = Role.admin;
  final List<SheetData> sheets = [];
  int current = 0;

  final Map<String, Object?> _cache = {};
  final Set<String> _busy = {};
  final Map<String, Node?> _parsed = {};
  TableData? _table;

  bool get isAdmin => role == Role.admin;
  SheetData get cur => sheets[current];

  /// Index de la feuille qui contient les donnees (la premiere feuille de type grille).
  int get dataSheet => sheets.indexWhere((s) => s.kind == SheetKind.grid);

  bool isVisible(int i) => isAdmin || !sheets[i].hidden;
  List<int> get visibleSheets => [
        for (var i = 0; i < sheets.length; i++)
          if (isVisible(i)) i
      ];

  // ------------------------------------------------------------ CellSource

  @override
  int sheetIndexByName(String name) {
    final n = name.toLowerCase();
    for (var i = 0; i < sheets.length; i++) {
      if (sheets[i].name.toLowerCase() == n) return i;
    }
    return -1;
  }

  @override
  int rowCountOf(int sheet) =>
      (sheet < 0 || sheet >= sheets.length) ? 0 : sheets[sheet].rowCount;

  @override
  Object? cellValue(int s, int r, int c) {
    if (s < 0 || s >= sheets.length) return const XError('#REF!');
    final sh = sheets[s];
    if (sh.kind != SheetKind.grid) return null;
    if (r < 0 || c < 0 || r >= sh.rowCount || c >= sh.colCount) return null;
    final raw = sh.raw[r][c];
    if (raw.isEmpty) return null;
    if (!raw.startsWith('=')) {
      final d = parseNumberText(raw);
      return d ?? raw;
    }
    final key = '$s:$r:$c';
    if (_cache.containsKey(key)) return _cache[key];
    if (!_busy.add(key)) return const XError('#CIRC!');
    Object? res;
    try {
      if (!_parsed.containsKey(raw)) _parsed[raw] = parseFormula(raw);
      final node = _parsed[raw];
      res = node == null ? const XError('#NOM?') : evalFormula(node, this, s);
    } finally {
      _busy.remove(key);
    }
    _cache[key] = res;
    return res;
  }

  Object? valueOf(int s, int r, int c) => cellValue(s, r, c);

  String displayOf(int s, int r, int c) => displayText(cellValue(s, r, c));

  String rawOf(int s, int r, int c) {
    final sh = sheets[s];
    if (r < 0 || c < 0 || r >= sh.rowCount || c >= sh.colCount) return '';
    return sh.raw[r][c];
  }

  /// Texte affiche dans la barre de formule. Un utilisateur ne voit pas les formules.
  String barText(int s, int r, int c) {
    final raw = rawOf(s, r, c);
    if (raw.startsWith('=') && !isAdmin) return displayOf(s, r, c);
    return raw;
  }

  // ---------------------------------------------------------------- droits

  bool canEdit(int s, int r, int c) {
    final sh = sheets[s];
    if (sh.kind != SheetKind.grid) return false;
    if (r < 0 || c < 0 || r >= sh.rowCount || c >= sh.colCount) return false;
    if (isAdmin) return true;
    if (sh.protected) return false;
    return !sh.raw[r][c].startsWith('=');
  }

  /// Modifie une cellule. Retourne un message d'erreur si c'est refuse.
  String? setCell(int s, int r, int c, String text) {
    if (!canEdit(s, r, c)) {
      return sheets[s].protected && !isAdmin
          ? 'Feuille protégée : seul l’admin peut la modifier.'
          : 'Cellule protégée : seul l’admin peut modifier une formule.';
    }
    if (!isAdmin && text.trim().startsWith('=')) {
      return 'Les formules sont réservées à l’admin.';
    }
    if (sheets[s].raw[r][c] == text) return null;
    sheets[s].raw[r][c] = text;
    _invalidate();
    notifyListeners();
    return null;
  }

  void _invalidate() {
    _cache.clear();
    _table = null;
  }

  /// Redessine sans recalculer (changement de reglage d'affichage).
  void refresh() => notifyListeners();

  // ---------------------------------------------------------------- actions

  void setRole(Role r) {
    role = r;
    if (!isVisible(current)) {
      current = visibleSheets.isEmpty ? 0 : visibleSheets.first;
    }
    notifyListeners();
  }

  void selectSheet(int i) {
    if (i < 0 || i >= sheets.length || !isVisible(i)) return;
    current = i;
    notifyListeners();
  }

  void addGrid() {
    var n = 1;
    String name;
    do {
      name = 'Feuille$n';
      n++;
    } while (sheetIndexByName(name) >= 0);
    sheets.add(SheetData.grid(name));
    current = sheets.length - 1;
    notifyListeners();
  }

  /// Retourne false si on ne peut pas masquer (derniere feuille visible).
  bool toggleHidden(int i) {
    final sh = sheets[i];
    if (!sh.hidden) {
      final others = [
        for (var k = 0; k < sheets.length; k++)
          if (k != i && !sheets[k].hidden) k
      ];
      if (others.isEmpty) return false;
    }
    sh.hidden = !sh.hidden;
    notifyListeners();
    return true;
  }

  void toggleProtect(int i) {
    sheets[i].protected = !sheets[i].protected;
    notifyListeners();
  }

  /// Equivalent de la macro BuildDashboard : analyse les colonnes et cree la feuille.
  String generateDashboard() {
    final t0 = DateTime.now();
    final t = tableData();
    final cfg = autoDetect(t);
    var idx = sheets.indexWhere((s) => s.kind == SheetKind.dashboard);
    if (idx < 0) {
      sheets.add(SheetData.special('Tableau de bord', SheetKind.dashboard));
      idx = sheets.length - 1;
    }
    sheets[idx].dash = cfg;
    sheets[idx].hidden = false;
    current = idx;
    notifyListeners();
    final ms = DateTime.now().difference(t0).inMilliseconds;
    return 'Tableau de bord généré en $ms ms : ${t.rows.length} lignes, ${t.headers.length} colonnes analysées.';
  }

  void addPivot() {
    final t = tableData();
    final cfg = PivotConfig();
    final texts = [
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.text && !t.virtual[c]) c
    ];
    final nums = [
      for (var c = 0; c < t.headers.length; c++)
        if (t.kinds[c] == ColKind.number) c
    ];
    if (texts.isNotEmpty) cfg.rowField = texts.first;
    if (nums.isNotEmpty) cfg.valueField = nums.first;
    var n = 1;
    String name;
    do {
      name = 'TCD $n';
      n++;
    } while (sheetIndexByName(name) >= 0);
    final sh = SheetData.special(name, SheetKind.pivot);
    sh.pivot = cfg;
    sheets.add(sh);
    current = sheets.length - 1;
    notifyListeners();
  }

  TableData tableData() {
    final t = _table;
    if (t != null) return t;
    return _table = TableData.build(this, dataSheet);
  }
}
