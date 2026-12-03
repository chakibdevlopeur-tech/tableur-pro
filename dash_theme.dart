// Palettes du design "Flagship" : Nuit / Jour et 5 jeux de couleurs (comme la macro VBA).
import 'package:flutter/material.dart';

Color _c(int r, int g, int b) => Color.fromARGB(255, r, g, b);

const List<String> kAccents = ['indigo', 'emerald', 'ocean', 'rose', 'amber'];

String accentLabel(String k) {
  switch (k) {
    case 'emerald':
      return 'Émeraude';
    case 'ocean':
      return 'Océan';
    case 'rose':
      return 'Rose';
    case 'amber':
      return 'Ambre';
    default:
      return 'Indigo';
  }
}

class DashTheme {
  final bool night;
  final Color bg, card, surf2, line, ink, ink2, bad, pos, warn;
  final Color primary, primaryLt, accent, g1, g2;
  final List<Color> series;

  DashTheme._(this.night, this.bg, this.card, this.surf2, this.line, this.ink, this.ink2,
      this.bad, this.pos, this.warn, this.primary, this.primaryLt, this.accent, this.g1,
      this.g2, this.series);

  factory DashTheme.of(bool night, String acc) {
    final isDay = !night;
    Color bg, card, surf2, line, ink, ink2, bad, pos, warn;
    if (isDay) {
      bg = _c(244, 245, 248);
      card = _c(255, 255, 254);
      surf2 = _c(241, 243, 247);
      line = _c(228, 231, 237);
      ink = _c(16, 24, 40);
      ink2 = _c(102, 112, 133);
      bad = _c(196, 38, 70);
      pos = _c(4, 122, 86);
      warn = _c(174, 110, 6);
    } else {
      bg = _c(11, 15, 25);
      card = _c(19, 25, 39);
      surf2 = _c(28, 36, 54);
      line = _c(39, 48, 69);
      ink = _c(235, 238, 245);
      ink2 = _c(141, 150, 171);
      bad = _c(241, 113, 129);
      pos = _c(62, 196, 145);
      warn = _c(234, 181, 86);
    }

    Color p, lt, a, g1, g2;
    List<String> order;
    switch (acc) {
      case 'emerald':
        p = isDay ? _c(4, 120, 87) : _c(58, 201, 145);
        lt = isDay ? _c(52, 168, 120) : _c(140, 226, 186);
        a = isDay ? _c(176, 124, 24) : _c(230, 188, 92);
        g1 = _c(16, 185, 129);
        g2 = _c(6, 182, 212);
        order = ['blue', 'rose', 'violet', 'cyan', 'orange', 'slate'];
        break;
      case 'ocean':
        p = isDay ? _c(3, 105, 161) : _c(84, 176, 232);
        lt = isDay ? _c(64, 156, 214) : _c(150, 208, 245);
        a = isDay ? _c(14, 140, 130) : _c(72, 208, 188);
        g1 = _c(14, 165, 233);
        g2 = _c(99, 102, 241);
        order = ['amber', 'rose', 'violet', 'green', 'orange', 'slate'];
        break;
      case 'rose':
        p = isDay ? _c(181, 32, 94) : _c(240, 124, 168);
        lt = isDay ? _c(222, 96, 146) : _c(248, 176, 204);
        a = isDay ? _c(99, 79, 196) : _c(166, 150, 245);
        g1 = _c(244, 63, 94);
        g2 = _c(245, 158, 11);
        order = ['blue', 'amber', 'teal', 'green', 'orange', 'slate'];
        break;
      case 'amber':
        p = isDay ? _c(156, 96, 8) : _c(232, 180, 84);
        lt = isDay ? _c(204, 146, 40) : _c(244, 210, 138);
        a = isDay ? _c(37, 78, 170) : _c(116, 162, 250);
        g1 = _c(245, 158, 11);
        g2 = _c(244, 63, 94);
        order = ['teal', 'rose', 'violet', 'green', 'brick', 'slate'];
        break;
      default:
        p = isDay ? _c(59, 91, 219) : _c(122, 146, 255);
        lt = isDay ? _c(116, 143, 252) : _c(168, 187, 255);
        a = isDay ? _c(12, 138, 150) : _c(56, 201, 190);
        g1 = _c(99, 102, 241);
        g2 = _c(168, 85, 247);
        order = ['amber', 'rose', 'violet', 'green', 'orange', 'slate'];
    }

    Color hue(String k) {
      switch (k) {
        case 'blue':
          return isDay ? _c(59, 91, 219) : _c(122, 146, 255);
        case 'teal':
          return isDay ? _c(12, 138, 150) : _c(56, 201, 190);
        case 'amber':
          return isDay ? _c(208, 138, 11) : _c(242, 190, 92);
        case 'rose':
          return isDay ? _c(194, 65, 107) : _c(242, 123, 160);
        case 'violet':
          return isDay ? _c(124, 92, 214) : _c(169, 146, 250);
        case 'green':
          return isDay ? _c(47, 158, 91) : _c(93, 211, 158);
        case 'orange':
          return isDay ? _c(224, 106, 44) : _c(255, 148, 102);
        case 'cyan':
          return isDay ? _c(28, 155, 214) : _c(92, 196, 242);
        case 'brick':
          return isDay ? _c(176, 58, 46) : _c(240, 128, 112);
        default:
          return isDay ? _c(100, 116, 139) : _c(148, 163, 184);
      }
    }

    final series = <Color>[p, a, for (final k in order) hue(k)];
    return DashTheme._(
        night, bg, card, surf2, line, ink, ink2, bad, pos, warn, p, lt, a, g1, g2, series);
  }

  Color mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

  /// Fond "verre" des cartes (leger effet de transparence).
  Color get glass => card.withAlpha(night ? 224 : 250);

  Color onColor(Color c) => c.computeLuminance() > 0.5 ? const Color(0xFF111827) : Colors.white;

  Color levelColor(int level) => level >= 2 ? bad : (level == 1 ? warn : pos);

  Color seriesAt(int i) => series[i % series.length];
}
