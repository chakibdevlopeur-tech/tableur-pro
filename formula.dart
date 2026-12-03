// Moteur de formules : lecture (parser) et calcul des formules type Excel.
import 'dart:math' as math;
import 'format.dart';

class XError {
  final String code;
  const XError(this.code);
  @override
  String toString() => code;
}

class XThrow implements Exception {
  final XError error;
  XThrow(this.error);
}

XThrow _e(String code) => XThrow(XError(code));

/// Ce que le moteur de formules doit pouvoir demander au classeur.
abstract class CellSource {
  Object? cellValue(int sheet, int r, int c);
  int sheetIndexByName(String name);
  int rowCountOf(int sheet);
}

class EvalCtx {
  final CellSource src;
  final int sheet;
  const EvalCtx(this.src, this.sheet);
}

class RangeVal {
  final CellSource src;
  final int sheet, r1, c1, r2, c2;
  RangeVal(this.src, this.sheet, this.r1, this.c1, this.r2, this.c2);
  int get rows => r2 - r1 + 1;
  int get cols => c2 - c1 + 1;
  Object? at(int i, int j) => src.cellValue(sheet, r1 + i, c1 + j);
  Iterable<Object?> get values sync* {
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        yield at(i, j);
      }
    }
  }
}

String displayText(Object? v) {
  if (v == null) return '';
  if (v is double) return fmtNum(v);
  if (v is bool) return v ? 'VRAI' : 'FAUX';
  return v.toString();
}

// ---------------------------------------------------------------- conversions

Object? scalar(Object? v) {
  if (v is RangeVal) v = v.at(0, 0);
  if (v is XError) throw XThrow(v);
  return v;
}

double toNum(Object? v) {
  final x = scalar(v);
  if (x == null) return 0.0;
  if (x is double) return x;
  if (x is bool) return x ? 1.0 : 0.0;
  if (x is String) {
    final d = parseNumberText(x);
    if (d != null) return d;
  }
  throw _e('#VALEUR!');
}

String toText(Object? v) {
  final x = scalar(v);
  if (x == null) return '';
  if (x is double) return numText(x);
  if (x is bool) return x ? 'VRAI' : 'FAUX';
  return x.toString();
}

bool toBool(Object? v) {
  final x = scalar(v);
  if (x == null) return false;
  if (x is bool) return x;
  if (x is double) return x != 0;
  if (x is String) {
    final u = x.toUpperCase();
    if (u == 'VRAI' || u == 'TRUE') return true;
    if (u == 'FAUX' || u == 'FALSE') return false;
  }
  throw _e('#VALEUR!');
}

int compareValues(Object? a, Object? b) {
  int rank(Object? v) => v is double ? 0 : (v is String ? 1 : (v is bool ? 2 : -1));
  Object? x = a;
  Object? y = b;
  if (x == null) x = (y is String) ? '' : ((y is bool) ? false : 0.0);
  if (y == null) y = (x is String) ? '' : ((x is bool) ? false : 0.0);
  final rx = rank(x);
  final ry = rank(y);
  if (rx != ry) return rx.compareTo(ry);
  if (x is double && y is double) return x.compareTo(y);
  if (x is String && y is String) return x.toLowerCase().compareTo(y.toLowerCase());
  if (x is bool && y is bool) return (x ? 1 : 0).compareTo(y ? 1 : 0);
  return 0;
}

// ---------------------------------------------------------------------- noeuds

abstract class Node {
  Object? eval(EvalCtx ctx);
}

class NumNode extends Node {
  final double v;
  NumNode(this.v);
  @override
  Object? eval(EvalCtx ctx) => v;
}

class StrNode extends Node {
  final String v;
  StrNode(this.v);
  @override
  Object? eval(EvalCtx ctx) => v;
}

class BoolNode extends Node {
  final bool v;
  BoolNode(this.v);
  @override
  Object? eval(EvalCtx ctx) => v;
}

class RefNode extends Node {
  final String? sheet;
  final int r, c;
  RefNode(this.sheet, this.r, this.c);
  @override
  Object? eval(EvalCtx ctx) {
    final s = sheet == null ? ctx.sheet : ctx.src.sheetIndexByName(sheet!);
    if (s < 0) return const XError('#REF!');
    return ctx.src.cellValue(s, r, c);
  }
}

class RangeNode extends Node {
  final String? sheet;
  final int r1, c1, r2, c2;
  final bool wholeCols;
  RangeNode(this.sheet, int ra, int ca, int rb, int cb, this.wholeCols)
      : r1 = math.min(ra, rb),
        r2 = math.max(ra, rb),
        c1 = math.min(ca, cb),
        c2 = math.max(ca, cb);
  @override
  Object? eval(EvalCtx ctx) {
    final s = sheet == null ? ctx.sheet : ctx.src.sheetIndexByName(sheet!);
    if (s < 0) return const XError('#REF!');
    final last = wholeCols ? ctx.src.rowCountOf(s) - 1 : r2;
    return RangeVal(ctx.src, s, wholeCols ? 0 : r1, c1, last, c2);
  }
}

class NegNode extends Node {
  final Node a;
  NegNode(this.a);
  @override
  Object? eval(EvalCtx ctx) => -toNum(a.eval(ctx));
}

class PercentNode extends Node {
  final Node a;
  PercentNode(this.a);
  @override
  Object? eval(EvalCtx ctx) => toNum(a.eval(ctx)) / 100;
}

class BinNode extends Node {
  final String op;
  final Node l, r;
  BinNode(this.op, this.l, this.r);
  @override
  Object? eval(EvalCtx ctx) {
    final a = scalar(l.eval(ctx));
    final b = scalar(r.eval(ctx));
    switch (op) {
      case '&':
        return toText(a) + toText(b);
      case '=':
        return compareValues(a, b) == 0;
      case '<>':
        return compareValues(a, b) != 0;
      case '<':
        return compareValues(a, b) < 0;
      case '>':
        return compareValues(a, b) > 0;
      case '<=':
        return compareValues(a, b) <= 0;
      case '>=':
        return compareValues(a, b) >= 0;
    }
    final x = toNum(a);
    final y = toNum(b);
    switch (op) {
      case '+':
        return x + y;
      case '-':
        return x - y;
      case '*':
        return x * y;
      case '/':
        if (y == 0) throw _e('#DIV/0!');
        return x / y;
      case '^':
        final p = math.pow(x, y).toDouble();
        if (p.isNaN || p.isInfinite) throw _e('#NOMBRE!');
        return p;
    }
    throw _e('#VALEUR!');
  }
}

class CallNode extends Node {
  final String name;
  final List<Node> args;
  CallNode(this.name, this.args);
  @override
  Object? eval(EvalCtx ctx) => callFunction(name, args, ctx);
}

// ------------------------------------------------------------------ fonctions

const Map<String, String> _alias = {
  'SOMME': 'SUM',
  'MOYENNE': 'AVERAGE',
  'NB': 'COUNT',
  'NBVAL': 'COUNTA',
  'SI': 'IF',
  'SIERREUR': 'IFERROR',
  'ET': 'AND',
  'OU': 'OR',
  'NON': 'NOT',
  'ENT': 'INT',
  'ARRONDI': 'ROUND',
  'PUISSANCE': 'POWER',
  'RACINE': 'SQRT',
  'MEDIANE': 'MEDIAN',
  'SOMME.SI': 'SUMIF',
  'NB.SI': 'COUNTIF',
  'MOYENNE.SI': 'AVERAGEIF',
  'SOMME.SI.ENS': 'SUMIFS',
  'NB.SI.ENS': 'COUNTIFS',
  'RECHERCHEV': 'VLOOKUP',
  'CONCATENER': 'CONCAT',
  'CONCATENATE': 'CONCAT',
  'GAUCHE': 'LEFT',
  'DROITE': 'RIGHT',
  'NBCAR': 'LEN',
  'MAJUSCULE': 'UPPER',
  'MINUSCULE': 'LOWER',
  'SUPPRESPACE': 'TRIM',
  'ESTVIDE': 'ISBLANK',
  'ESTNUM': 'ISNUMBER',
};

List<Object?> _flat(List<Node> a, EvalCtx ctx) {
  final out = <Object?>[];
  for (final n in a) {
    final v = n.eval(ctx);
    if (v is RangeVal) {
      out.addAll(v.values);
    } else {
      out.add(v);
    }
  }
  return out;
}

List<double> _dbls(List<Object?> list) {
  final out = <double>[];
  for (final x in list) {
    if (x is XError) throw XThrow(x);
    if (x is double) out.add(x);
  }
  return out;
}

RangeVal _rng(Node n, EvalCtx ctx) {
  final v = n.eval(ctx);
  if (v is RangeVal) return v;
  throw _e('#VALEUR!');
}

RegExp _wild(String p) {
  final b = StringBuffer('^');
  for (final ch in p.split('')) {
    if (ch == '*') {
      b.write('.*');
    } else if (ch == '?') {
      b.write('.');
    } else {
      b.write(RegExp.escape(ch));
    }
  }
  b.write(r'$');
  return RegExp(b.toString(), caseSensitive: false);
}

final RegExp _reCrit = RegExp(r'^(<=|>=|<>|<|>|=)(.*)$');

bool Function(Object?) _matcher(Object? crit) {
  if (crit is double) {
    return (v) => v is double && v == crit;
  }
  if (crit is bool) {
    return (v) => v is bool && v == crit;
  }
  final t = crit == null ? '' : crit.toString();
  var op = '=';
  var rest = t;
  final m = _reCrit.firstMatch(t);
  if (m != null) {
    op = m.group(1)!;
    rest = m.group(2)!;
  }
  final d = parseNumberText(rest);
  if (d != null) {
    return (v) {
      if (v is double) {
        switch (op) {
          case '=':
            return v == d;
          case '<>':
            return v != d;
          case '<':
            return v < d;
          case '>':
            return v > d;
          case '<=':
            return v <= d;
          default:
            return v >= d;
        }
      }
      return op == '<>';
    };
  }
  final re = _wild(rest);
  final low = rest.toLowerCase();
  return (v) {
    final s = v == null ? '' : (v is String ? v : (v is double ? numText(v) : v.toString()));
    switch (op) {
      case '=':
        return re.hasMatch(s);
      case '<>':
        return !re.hasMatch(s);
      case '<':
        return s.toLowerCase().compareTo(low) < 0;
      case '>':
        return s.toLowerCase().compareTo(low) > 0;
      case '<=':
        return s.toLowerCase().compareTo(low) <= 0;
      default:
        return s.toLowerCase().compareTo(low) >= 0;
    }
  };
}

/// Indices (ligne*colonnes+colonne) des cellules qui respectent tous les criteres.
List<int> _matches(List<RangeVal> rs, List<Object?> cs) {
  final r0 = rs[0];
  final ms = [for (final c in cs) _matcher(c)];
  final res = <int>[];
  final n = r0.rows * r0.cols;
  for (var k = 0; k < n; k++) {
    final i = k ~/ r0.cols;
    final j = k % r0.cols;
    var ok = true;
    for (var t = 0; t < rs.length && ok; t++) {
      ok = ms[t](rs[t].at(i, j));
    }
    if (ok) res.add(k);
  }
  return res;
}

bool _eq(Object? a, Object? b) {
  if (a == null && b == null) return true;
  if (a == null || b == null) return false;
  if (a is double && b is double) return a == b;
  if (a is String && b is String) return a.toLowerCase() == b.toLowerCase();
  if (a is bool && b is bool) return a == b;
  return false;
}

void _need(List<Node> a, int n) {
  if (a.length < n) throw _e('#VALEUR!');
}

Object? callFunction(String rawName, List<Node> a, EvalCtx ctx) {
  final up = rawName.toUpperCase();
  final name = _alias[up] ?? up;
  switch (name) {
    case 'SUM':
      return _dbls(_flat(a, ctx)).fold<double>(0.0, (p, e) => p + e);
    case 'AVERAGE':
      {
        final d = _dbls(_flat(a, ctx));
        if (d.isEmpty) throw _e('#DIV/0!');
        return d.fold<double>(0.0, (p, e) => p + e) / d.length;
      }
    case 'MIN':
      {
        final d = _dbls(_flat(a, ctx));
        if (d.isEmpty) return 0.0;
        return d.reduce((x, y) => x < y ? x : y);
      }
    case 'MAX':
      {
        final d = _dbls(_flat(a, ctx));
        if (d.isEmpty) return 0.0;
        return d.reduce((x, y) => x > y ? x : y);
      }
    case 'MEDIAN':
      {
        final d = _dbls(_flat(a, ctx))..sort();
        if (d.isEmpty) throw _e('#NOMBRE!');
        final m = d.length ~/ 2;
        return d.length.isOdd ? d[m] : (d[m - 1] + d[m]) / 2;
      }
    case 'COUNT':
      return _flat(a, ctx).where((x) => x is double).length.toDouble();
    case 'COUNTA':
      return _flat(a, ctx)
          .where((x) => x != null && !(x is String && x.isEmpty))
          .length
          .toDouble();
    case 'IF':
      {
        _need(a, 2);
        if (toBool(a[0].eval(ctx))) return a[1].eval(ctx);
        return a.length > 2 ? a[2].eval(ctx) : false;
      }
    case 'IFERROR':
      {
        _need(a, 2);
        try {
          return scalar(a[0].eval(ctx));
        } on XThrow {
          return a[1].eval(ctx);
        }
      }
    case 'AND':
      {
        final l = _flat(a, ctx).where((x) => x != null);
        return l.every((x) => toBool(x));
      }
    case 'OR':
      {
        final l = _flat(a, ctx).where((x) => x != null);
        return l.any((x) => toBool(x));
      }
    case 'NOT':
      _need(a, 1);
      return !toBool(a[0].eval(ctx));
    case 'ABS':
      _need(a, 1);
      return toNum(a[0].eval(ctx)).abs();
    case 'INT':
      _need(a, 1);
      return toNum(a[0].eval(ctx)).floorToDouble();
    case 'ROUND':
      {
        _need(a, 1);
        final x = toNum(a[0].eval(ctx));
        final n = a.length > 1 ? toNum(a[1].eval(ctx)).toInt() : 0;
        final m = math.pow(10, n).toDouble();
        return (x * m).roundToDouble() / m;
      }
    case 'POWER':
      {
        _need(a, 2);
        final p = math.pow(toNum(a[0].eval(ctx)), toNum(a[1].eval(ctx))).toDouble();
        if (p.isNaN || p.isInfinite) throw _e('#NOMBRE!');
        return p;
      }
    case 'SQRT':
      {
        _need(a, 1);
        final x = toNum(a[0].eval(ctx));
        if (x < 0) throw _e('#NOMBRE!');
        return math.sqrt(x);
      }
    case 'SUMIF':
    case 'AVERAGEIF':
      {
        _need(a, 2);
        final r = _rng(a[0], ctx);
        final crit = scalar(a[1].eval(ctx));
        final sr = a.length > 2 ? _rng(a[2], ctx) : r;
        final idx = _matches([r], [crit]);
        var s = 0.0;
        var n = 0;
        for (final k in idx) {
          final v = sr.at(k ~/ r.cols, k % r.cols);
          if (v is double) {
            s += v;
            n++;
          }
        }
        if (name == 'SUMIF') return s;
        if (n == 0) throw _e('#DIV/0!');
        return s / n;
      }
    case 'COUNTIF':
      {
        _need(a, 2);
        final r = _rng(a[0], ctx);
        final crit = scalar(a[1].eval(ctx));
        return _matches([r], [crit]).length.toDouble();
      }
    case 'SUMIFS':
      {
        _need(a, 3);
        final sr = _rng(a[0], ctx);
        final rs = <RangeVal>[];
        final cs = <Object?>[];
        for (var k = 1; k + 1 < a.length; k += 2) {
          rs.add(_rng(a[k], ctx));
          cs.add(scalar(a[k + 1].eval(ctx)));
        }
        final idx = _matches(rs, cs);
        var s = 0.0;
        for (final k in idx) {
          final v = sr.at(k ~/ rs[0].cols, k % rs[0].cols);
          if (v is double) s += v;
        }
        return s;
      }
    case 'COUNTIFS':
      {
        _need(a, 2);
        final rs = <RangeVal>[];
        final cs = <Object?>[];
        for (var k = 0; k + 1 < a.length; k += 2) {
          rs.add(_rng(a[k], ctx));
          cs.add(scalar(a[k + 1].eval(ctx)));
        }
        return _matches(rs, cs).length.toDouble();
      }
    case 'VLOOKUP':
      {
        _need(a, 3);
        final key = scalar(a[0].eval(ctx));
        final tbl = _rng(a[1], ctx);
        final col = toNum(a[2].eval(ctx)).toInt();
        final exact = a.length > 3 ? !toBool(a[3].eval(ctx)) : false;
        if (col < 1 || col > tbl.cols) throw _e('#REF!');
        if (exact) {
          for (var i = 0; i < tbl.rows; i++) {
            if (_eq(tbl.at(i, 0), key)) return tbl.at(i, col - 1);
          }
          throw _e('#N/A');
        }
        var found = -1;
        for (var i = 0; i < tbl.rows; i++) {
          final v = tbl.at(i, 0);
          if (v == null) continue;
          if ((v is double) != (key is double)) continue;
          if (compareValues(v, key) <= 0) {
            found = i;
          } else {
            break;
          }
        }
        if (found < 0) throw _e('#N/A');
        return tbl.at(found, col - 1);
      }
    case 'CONCAT':
      return _flat(a, ctx).map((x) => toText(x)).join();
    case 'LEFT':
      {
        _need(a, 1);
        final t = toText(a[0].eval(ctx));
        final n = a.length > 1 ? toNum(a[1].eval(ctx)).toInt() : 1;
        if (n < 0) throw _e('#VALEUR!');
        return t.substring(0, math.min(n, t.length));
      }
    case 'RIGHT':
      {
        _need(a, 1);
        final t = toText(a[0].eval(ctx));
        final n = a.length > 1 ? toNum(a[1].eval(ctx)).toInt() : 1;
        if (n < 0) throw _e('#VALEUR!');
        return t.substring(t.length - math.min(n, t.length));
      }
    case 'LEN':
      _need(a, 1);
      return toText(a[0].eval(ctx)).length.toDouble();
    case 'UPPER':
      _need(a, 1);
      return toText(a[0].eval(ctx)).toUpperCase();
    case 'LOWER':
      _need(a, 1);
      return toText(a[0].eval(ctx)).toLowerCase();
    case 'TRIM':
      _need(a, 1);
      return toText(a[0].eval(ctx)).trim().replaceAll(RegExp(r'\s+'), ' ');
    case 'ISBLANK':
      {
        _need(a, 1);
        var v = a[0].eval(ctx);
        if (v is RangeVal) v = v.at(0, 0);
        return v == null;
      }
    case 'ISNUMBER':
      {
        _need(a, 1);
        var v = a[0].eval(ctx);
        if (v is RangeVal) v = v.at(0, 0);
        return v is double;
      }
  }
  throw _e('#NOM?');
}

// ---------------------------------------------------------------------- parser

final RegExp _reSheet = RegExp(r"('([^']+)'|[A-Za-zÀ-ÿ_][A-Za-zÀ-ÿ_0-9.]*)!");
final RegExp _reFn = RegExp(r"[A-Za-zÀ-ÿ_][A-Za-zÀ-ÿ_0-9.]*(?=\()");
final RegExp _reRange = RegExp(r"\$?([A-Za-z]{1,3})\$?(\d+):\$?([A-Za-z]{1,3})\$?(\d+)");
final RegExp _reColRange = RegExp(r"\$?([A-Za-z]{1,3}):\$?([A-Za-z]{1,3})(?![A-Za-z0-9_(])");
final RegExp _reCell = RegExp(r"\$?([A-Za-z]{1,3})\$?(\d+)(?![A-Za-z0-9_(.])");
final RegExp _reWord = RegExp(r"[A-Za-zÀ-ÿ_][A-Za-zÀ-ÿ_0-9.]*");

class Parser {
  final String s;
  int i = 0;
  int depth = 0;
  final bool decComma;
  Parser(this.s) : decComma = s.contains(';');

  Node parse() {
    final n = _expr();
    _ws();
    if (i < s.length) throw const FormatException('caractere inattendu');
    return n;
  }

  String get _cur => i < s.length ? s[i] : '';

  void _ws() {
    while (i < s.length && (s[i] == ' ' || s[i] == '\t')) {
      i++;
    }
  }

  bool _isDigit(String ch) => ch.isNotEmpty && ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;

  Node _expr() {
    var l = _concat();
    while (true) {
      _ws();
      String? op;
      for (final o in const ['<=', '>=', '<>', '<', '>', '=']) {
        if (s.startsWith(o, i)) {
          op = o;
          break;
        }
      }
      if (op == null) return l;
      i += op.length;
      l = BinNode(op, l, _concat());
    }
  }

  Node _concat() {
    var l = _add();
    while (true) {
      _ws();
      if (_cur == '&') {
        i++;
        l = BinNode('&', l, _add());
      } else {
        return l;
      }
    }
  }

  Node _add() {
    var l = _mul();
    while (true) {
      _ws();
      if (_cur == '+' || _cur == '-') {
        final op = _cur;
        i++;
        l = BinNode(op, l, _mul());
      } else {
        return l;
      }
    }
  }

  Node _mul() {
    var l = _pow();
    while (true) {
      _ws();
      if (_cur == '*' || _cur == '/') {
        final op = _cur;
        i++;
        l = BinNode(op, l, _pow());
      } else {
        return l;
      }
    }
  }

  Node _pow() {
    var l = _unary();
    while (true) {
      _ws();
      if (_cur == '^') {
        i++;
        l = BinNode('^', l, _unary());
      } else {
        return l;
      }
    }
  }

  Node _unary() {
    _ws();
    if (_cur == '-') {
      i++;
      return NegNode(_unary());
    }
    if (_cur == '+') {
      i++;
      return _unary();
    }
    var p = _primary();
    while (true) {
      _ws();
      if (_cur == '%') {
        i++;
        p = PercentNode(p);
      } else {
        break;
      }
    }
    return p;
  }

  Node _primary() {
    _ws();
    if (i >= s.length) throw const FormatException('fin inattendue');
    final ch = s[i];

    if (ch == '(') {
      i++;
      final n = _expr();
      _ws();
      if (_cur != ')') throw const FormatException('parenthese manquante');
      i++;
      return n;
    }

    if (ch == '"') {
      i++;
      final b = StringBuffer();
      while (true) {
        if (i >= s.length) throw const FormatException('texte non ferme');
        if (s[i] == '"') {
          if (i + 1 < s.length && s[i + 1] == '"') {
            b.write('"');
            i += 2;
          } else {
            i++;
            break;
          }
        } else {
          b.write(s[i]);
          i++;
        }
      }
      return StrNode(b.toString());
    }

    if (_isDigit(ch) || (ch == '.' && i + 1 < s.length && _isDigit(s[i + 1]))) {
      final st = i;
      while (i < s.length && _isDigit(s[i])) {
        i++;
      }
      final sepOk = _cur == '.' || (_cur == ',' && (decComma || depth == 0));
      if (sepOk && i + 1 < s.length && _isDigit(s[i + 1])) {
        i++;
        while (i < s.length && _isDigit(s[i])) {
          i++;
        }
      }
      return NumNode(double.parse(s.substring(st, i).replaceAll(',', '.')));
    }

    // prefixe de feuille : Feuille! ou 'Ma feuille'!
    String? sheetName;
    final ms = _reSheet.matchAsPrefix(s, i);
    if (ms != null) {
      sheetName = ms.group(2) ?? ms.group(1);
      i = ms.end;
    }

    if (sheetName == null) {
      final mf = _reFn.matchAsPrefix(s, i);
      if (mf != null) {
        final fname = mf.group(0)!;
        i = mf.end + 1; // saute la parenthese ouvrante
        depth++;
        final args = <Node>[];
        _ws();
        if (_cur == ')') {
          i++;
        } else {
          while (true) {
            args.add(_expr());
            _ws();
            if (_cur == ';' || _cur == ',') {
              i++;
            } else if (_cur == ')') {
              i++;
              break;
            } else {
              throw const FormatException('argument invalide');
            }
          }
        }
        depth--;
        return CallNode(fname, args);
      }
    }

    final mr = _reRange.matchAsPrefix(s, i);
    if (mr != null) {
      i = mr.end;
      return RangeNode(sheetName, int.parse(mr.group(2)!) - 1, colIndex(mr.group(1)!),
          int.parse(mr.group(4)!) - 1, colIndex(mr.group(3)!), false);
    }
    final mc = _reColRange.matchAsPrefix(s, i);
    if (mc != null) {
      i = mc.end;
      return RangeNode(sheetName, 0, colIndex(mc.group(1)!), 0, colIndex(mc.group(2)!), true);
    }
    final mcell = _reCell.matchAsPrefix(s, i);
    if (mcell != null) {
      i = mcell.end;
      return RefNode(sheetName, int.parse(mcell.group(2)!) - 1, colIndex(mcell.group(1)!));
    }

    if (sheetName == null) {
      final mw = _reWord.matchAsPrefix(s, i);
      if (mw != null) {
        final w = mw.group(0)!.toUpperCase();
        if (w == 'VRAI' || w == 'TRUE') {
          i = mw.end;
          return BoolNode(true);
        }
        if (w == 'FAUX' || w == 'FALSE') {
          i = mw.end;
          return BoolNode(false);
        }
      }
    }
    throw const FormatException('expression inconnue');
  }
}

/// Lit une formule (texte commencant par "="). Retourne null si la formule est invalide.
Node? parseFormula(String raw) {
  try {
    return Parser(raw.substring(1)).parse();
  } catch (_) {
    return null;
  }
}

/// Calcule une formule deja lue.
Object? evalFormula(Node node, CellSource src, int sheet) {
  try {
    final v = node.eval(EvalCtx(src, sheet));
    if (v is RangeVal) return v.at(0, 0);
    return v;
  } on XThrow catch (e) {
    return e.error;
  } catch (_) {
    return const XError('#VALEUR!');
  }
}
