// Fonctions utilitaires : noms de colonnes, formats de nombres, dates.

const List<String> kMoisCourts = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
];

/// 0 -> A, 25 -> Z, 26 -> AA
String colName(int c) {
  var n = c + 1;
  var s = '';
  while (n > 0) {
    final m = (n - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

/// A -> 0, Z -> 25, AA -> 26
int colIndex(String letters) {
  var n = 0;
  for (final ch in letters.toUpperCase().codeUnits) {
    n = n * 26 + (ch - 64);
  }
  return n - 1;
}

final RegExp _reNum = RegExp(r'^[-+]?(\d+([.,]\d+)?|[.,]\d+)$');

/// Lit un nombre ecrit en texte (accepte la virgule ou le point).
double? parseNumberText(String s) {
  final t = s.trim();
  if (t.isEmpty || !_reNum.hasMatch(t)) return null;
  return double.tryParse(t.replaceAll(',', '.'));
}

/// Format francais : 12 345,67
String fmtNum(double v, {int maxDec = 2}) {
  if (v.isNaN || v.isInfinite) return '#NOMBRE!';
  var s = v.abs().toStringAsFixed(maxDec);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  final parts = s.split('.');
  final ip = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < ip.length; i++) {
    if (i > 0 && (ip.length - i) % 3 == 0) buf.write(' ');
    buf.write(ip[i]);
  }
  var out = buf.toString();
  if (parts.length > 1) out += ',${parts[1]}';
  if (v < 0 && out != '0') out = '-$out';
  return out;
}

/// Format court pour les cartes : 1,2 M, 45,3 k
String fmtCompact(double v) {
  final a = v.abs();
  if (a >= 1e9) return '${fmtNum(v / 1e9, maxDec: 2)} Md';
  if (a >= 1e6) return '${fmtNum(v / 1e6, maxDec: 2)} M';
  if (a >= 1e4) return '${fmtNum(v / 1e3, maxDec: 1)} k';
  return fmtNum(v, maxDec: a >= 100 ? 0 : 2);
}

/// Nombre -> texte simple (pour la concatenation).
String numText(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toStringAsFixed(0);
  var s = v.toStringAsPrecision(12);
  if (s.contains('e')) return v.toString().replaceAll('.', ',');
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s.replaceAll('.', ',');
}

final RegExp _reDmy = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');
final RegExp _reIso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');

DateTime? _mk(int y, int mo, int d) {
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(y, mo, d);
}

/// Lit une date ecrite jj/mm/aaaa ou aaaa-mm-jj.
DateTime? parseDate(String s) {
  final t = s.trim();
  var m = _reDmy.firstMatch(t);
  if (m != null) {
    return _mk(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
  }
  m = _reIso.firstMatch(t);
  if (m != null) {
    return _mk(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  }
  return null;
}

String fmtDate(DateTime d) {
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

/// "2025-03" -> "mars 25"
String monthLabel(String ym) {
  final p = ym.split('-');
  if (p.length != 2 || p[0].length < 4) return ym;
  final m = int.tryParse(p[1]) ?? 0;
  if (m < 1 || m > 12) return ym;
  return '${kMoisCourts[m - 1]} ${p[0].substring(2)}';
}

/// Tri "naturel" : nombres comme des nombres, texte sans tenir compte de la casse.
int naturalCompare(String a, String b) {
  final x = parseNumberText(a);
  final y = parseNumberText(b);
  if (x != null && y != null) return x.compareTo(y);
  return a.toLowerCase().compareTo(b.toLowerCase());
}
