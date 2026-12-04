// Formulaire de saisie générique (fenêtre de dialogue).
//
// Pour créer un formulaire il suffit de lister les champs :
//
//   await afficherFormulaire(context,
//     titre: 'Nouvel engagement',
//     champs: [ChampTexte(cle: 'objet', label: 'Objet', obligatoire: true), ...],
//     enregistrer: (valeurs) => service.creerEngagement(...));   // renvoie les erreurs
//
// `enregistrer` reçoit les valeurs saisies (texte) et renvoie la liste d'erreurs de
// règles métier ; si la liste est vide, la fenêtre se ferme. Sinon les erreurs
// s'affichent en rouge dans le formulaire et l'utilisateur corrige.

import 'package:flutter/material.dart';

import '../../core/format.dart';

typedef Valeurs = Map<String, String>;

class Option {
  final String valeur;
  final String libelle;
  const Option(this.valeur, this.libelle);
}

abstract class Champ {
  final String cle;
  final String label;
  final bool obligatoire;
  final String initial;
  final String? aide;
  final bool lectureSeule;

  /// Permet de masquer le champ selon les autres valeurs (ex : motif seulement si ...).
  final bool Function(Valeurs)? visible;
  const Champ({
    required this.cle,
    required this.label,
    this.obligatoire = false,
    this.initial = '',
    this.aide,
    this.lectureSeule = false,
    this.visible,
  });
}

class ChampTexte extends Champ {
  final int lignes;
  const ChampTexte({
    required super.cle,
    required super.label,
    super.obligatoire,
    super.initial,
    super.aide,
    super.lectureSeule,
    super.visible,
    this.lignes = 1,
  });
}

class ChampNombre extends Champ {
  const ChampNombre({
    required super.cle,
    required super.label,
    super.obligatoire,
    super.initial,
    super.aide,
    super.lectureSeule,
    super.visible,
  });
}

class ChampDate extends Champ {
  const ChampDate({
    required super.cle,
    required super.label,
    super.obligatoire,
    super.initial,
    super.aide,
    super.lectureSeule,
    super.visible,
  });
}

class ChampChoix extends Champ {
  /// Les options peuvent dépendre des autres valeurs (ex : lignes d'une structure choisie).
  final List<Option> Function(Valeurs) options;
  const ChampChoix({
    required super.cle,
    required super.label,
    required this.options,
    super.obligatoire,
    super.initial,
    super.aide,
    super.lectureSeule,
    super.visible,
  });
}

/// Affiche le formulaire. Renvoie vrai si l'enregistrement a réussi.
Future<bool> afficherFormulaire(
  BuildContext context, {
  required String titre,
  required List<Champ> champs,
  required List<String> Function(Valeurs) enregistrer,
  String boutonOk = 'Enregistrer',
  String? intro,
}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _FormulaireDialog(
      titre: titre,
      champs: champs,
      enregistrer: enregistrer,
      boutonOk: boutonOk,
      intro: intro,
    ),
  );
  return r ?? false;
}

class _FormulaireDialog extends StatefulWidget {
  final String titre, boutonOk;
  final String? intro;
  final List<Champ> champs;
  final List<String> Function(Valeurs) enregistrer;
  const _FormulaireDialog({
    required this.titre,
    required this.champs,
    required this.enregistrer,
    required this.boutonOk,
    this.intro,
  });

  @override
  State<_FormulaireDialog> createState() => _FormulaireDialogState();
}

class _FormulaireDialogState extends State<_FormulaireDialog> {
  final Valeurs _v = {};
  final Map<String, TextEditingController> _ctrl = {};
  List<String> _erreurs = [];

  @override
  void initState() {
    super.initState();
    for (final c in widget.champs) {
      _v[c.cle] = c.initial;
      if (c is! ChampChoix) {
        final texte = c is ChampDate ? fmtDate(parseDate(c.initial)) : c.initial;
        _ctrl[c.cle] = TextEditingController(text: texte);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _valider() {
    final err = <String>[];
    for (final c in widget.champs) {
      if (c.visible != null && !c.visible!(_v)) continue;
      final val = (_v[c.cle] ?? '').trim();
      if (c.obligatoire && val.isEmpty) {
        err.add('« ${c.label} » est obligatoire.');
      } else if (c is ChampNombre && val.isNotEmpty && parseNumberText(val) == null) {
        err.add('« ${c.label} » doit être un nombre.');
      }
    }
    if (err.isEmpty) {
      // On ne transmet que les champs visibles.
      final transmis = <String, String>{
        for (final c in widget.champs)
          c.cle: (c.visible == null || c.visible!(_v)) ? (_v[c.cle] ?? '').trim() : '',
      };
      err.addAll(widget.enregistrer(transmis));
    }
    if (err.isEmpty) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _erreurs = err);
    }
  }

  Widget _champ(Champ c) {
    if (c is ChampChoix) {
      final opts = c.options(_v);
      final ok = opts.any((o) => o.valeur == _v[c.cle]);
      if (!ok && (_v[c.cle] ?? '').isNotEmpty) {
        // L'ancienne valeur n'est plus proposée (le choix précédent a changé).
        _v[c.cle] = '';
      }
      return DropdownButtonFormField<String>(
        key: ValueKey('${c.cle}-${opts.length}-${_v[c.cle]}'),
        value: (_v[c.cle] ?? '').isEmpty ? null : _v[c.cle],
        isExpanded: true,
        decoration: InputDecoration(labelText: c.label + (c.obligatoire ? ' *' : ''), helperText: c.aide),
        items: [
          for (final o in opts)
            DropdownMenuItem(value: o.valeur, child: Text(o.libelle, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: c.lectureSeule ? null : (x) => setState(() => _v[c.cle] = x ?? ''),
      );
    }
    if (c is ChampDate) {
      return TextField(
        controller: _ctrl[c.cle],
        readOnly: true,
        decoration: InputDecoration(
          labelText: c.label + (c.obligatoire ? ' *' : ''),
          helperText: c.aide,
          suffixIcon: const Icon(Icons.calendar_month_outlined, size: 20),
        ),
        onTap: c.lectureSeule
            ? null
            : () async {
                final init = parseDate(_v[c.cle] ?? '') ?? DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  initialDate: init,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                );
                if (d != null) {
                  _ctrl[c.cle]!.text = fmtDate(d);
                  setState(() => _v[c.cle] = isoDate(d));
                }
              },
      );
    }
    final nombre = c is ChampNombre;
    return TextField(
      controller: _ctrl[c.cle],
      readOnly: c.lectureSeule,
      minLines: c is ChampTexte ? c.lignes : 1,
      maxLines: c is ChampTexte ? c.lignes : 1,
      keyboardType: nombre ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(
        labelText: c.label + (c.obligatoire ? ' *' : ''),
        helperText: c.aide,
        suffixText: nombre ? 'DA' : null,
      ),
      onChanged: (x) => _v[c.cle] = x,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibles = [for (final c in widget.champs) if (c.visible == null || c.visible!(_v)) c];
    return AlertDialog(
      title: Text(widget.titre),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.intro != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(widget.intro!, style: Theme.of(context).textTheme.bodySmall),
                ),
              for (final c in visibles)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: _champ(c)),
              if (_erreurs.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.redAccent.withAlpha(120)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in _erreurs)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Icon(Icons.error_outline, size: 16, color: Colors.redAccent),
                            const SizedBox(width: 6),
                            Expanded(child: Text(e, style: const TextStyle(fontSize: 12.5))),
                          ]),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Annuler')),
        FilledButton(onPressed: _valider, child: Text(widget.boutonOk)),
      ],
    );
  }
}
