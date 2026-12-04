// Fonctions utilitaires d'affichage : nombres, montants, dates, pourcentages.
// Tout le formatage "à la française" est ici : si tu veux changer un format, c'est ici.

const List<String> kMoisCourts = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
];

final RegExp _reNum = RegExp(r'^[-+]?(\d+([.,]\d+)?|[.,]\d+)$');

/// Lit un nombre écrit en texte (accepte la virgule ou le point, ignore les espaces).
double? parseNumberText(String s) {
  final t = s.trim().replaceAll(' ', '').replaceAll(' ', '');
  if (t.isEmpty || !_reNum.hasMatch(t)) return null;
  return double.tryParse(t.replaceAll(',', '.'));
}

/// Format français : 12 345,67
String fmtNum(double v, {int maxDec = 2}) {
  if (v.isNaN || v.isInfinite) return '-';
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

/// Montant en dinars sans décimales : 1 250 000
String fmtMontant(double v) => fmtNum(v, maxDec: 0);

/// Format court pour les cartes : 1,2 M, 45,3 k
String fmtCompact(double v) {
  final a = v.abs();
  if (a >= 1e9) return '${fmtNum(v / 1e9, maxDec: 2)} Md';
  if (a >= 1e6) return '${fmtNum(v / 1e6, maxDec: 2)} M';
  if (a >= 1e4) return '${fmtNum(v / 1e3, maxDec: 1)} k';
  return fmtNum(v, maxDec: a >= 100 ? 0 : 2);
}

/// 0.853 -> "85,3 %"
String fmtPct(double frac, {int dec = 1}) => '${fmtNum(frac * 100, maxDec: dec)} %';

final RegExp _reDmy = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');
final RegExp _reIso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})');

DateTime? _mk(int y, int mo, int d) {
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(y, mo, d);
}

/// Lit une date écrite jj/mm/aaaa ou aaaa-mm-jj.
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

/// jj/mm/aaaa
String fmtDate(DateTime? d) {
  if (d == null) return '';
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

/// aaaa-mm-jj (pour les champs de saisie et les fichiers CSV)
String isoDate(DateTime? d) {
  if (d == null) return '';
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd';
}

/// 5000.0 -> "5000" (pour pré-remplir un champ de saisie).
String numTexte(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
