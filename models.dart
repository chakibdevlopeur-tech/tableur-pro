// Modeles de donnees du classeur.

enum Role { admin, user }

enum SheetKind { grid, dashboard, pivot }

enum PivotAgg { sum, avg, count, min, max }

String aggLabel(PivotAgg a) {
  switch (a) {
    case PivotAgg.sum:
      return 'Somme';
    case PivotAgg.avg:
      return 'Moyenne';
    case PivotAgg.count:
      return 'Nombre';
    case PivotAgg.min:
      return 'Min';
    case PivotAgg.max:
      return 'Max';
  }
}

/// Reglages du tableau de bord (equivalent des choix automatiques de la macro VBA).
class DashConfig {
  int? m1; // mesure principale (ex: Ventes)
  int? m2; // mesure secondaire (ex: Cout)
  int? bad; // mesure "negative" (ex: Retours)
  int? dimA; // axe 1 (barres, carte thermique)
  int? dimB; // axe 2 (anneau)
  int? dimC; // axe 3 (classement top 5)
  int? dimD; // axe 4 (graphique de la mesure negative)
  final Map<int, Set<String>> filters = {}; // colonne -> valeurs choisies (vide = tout)
  bool night = true; // design Nuit / Jour
  String accent = 'indigo'; // indigo, emerald, ocean, rose, amber
  int anim = 0; // change quand on clique sur "Animer"

  void copyDetected(DashConfig n) {
    m1 = n.m1;
    m2 = n.m2;
    bad = n.bad;
    dimA = n.dimA;
    dimB = n.dimB;
    dimC = n.dimC;
    dimD = n.dimD;
    filters
      ..clear()
      ..addAll(n.filters);
  }
}

class PivotConfig {
  int? rowField;
  int? colField;
  int? valueField;
  PivotAgg agg = PivotAgg.sum;
}

class SheetData {
  String name;
  final SheetKind kind;
  bool hidden = false;
  bool protected = false; // lecture seule pour les utilisateurs
  final List<List<String>> raw;
  final List<double> colWidths;
  final Set<int> headerRows;
  DashConfig? dash;
  PivotConfig? pivot;

  SheetData.grid(this.name, {int rows = 100, int cols = 26})
      : kind = SheetKind.grid,
        raw = List.generate(rows, (_) => List<String>.filled(cols, '')),
        colWidths = List<double>.filled(cols, 110),
        headerRows = <int>{};

  SheetData.special(this.name, this.kind)
      : raw = <List<String>>[],
        colWidths = <double>[],
        headerRows = <int>{};

  int get rowCount => raw.length;
  int get colCount => raw.isEmpty ? 0 : raw[0].length;
}
