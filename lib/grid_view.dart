// La grille façon Excel : cellules, sélection, barre de formule, saisie au clavier.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'formula.dart';
import 'workbook.dart';

const double _rowH = 26;
const double _headH = 24;
const double _headW = 46;
const Color _gridLine = Color(0xFFD9D9D9);
const Color _headBg = Color(0xFFF1F1F1);
const Color _green = Color(0xFF217346);

class GridSheetView extends StatefulWidget {
  final Workbook wb;
  final int sheetIndex;
  const GridSheetView({super.key, required this.wb, required this.sheetIndex});

  @override
  State<GridSheetView> createState() => _GridSheetViewState();
}

class _GridSheetViewState extends State<GridSheetView> {
  final FocusNode _gridFocus = FocusNode();
  final FocusNode _editFocus = FocusNode();
  final FocusNode _barFocus = FocusNode();
  final TextEditingController _editCtl = TextEditingController();
  final TextEditingController _barCtl = TextEditingController();
  final ScrollController _vScroll = ScrollController();
  final ScrollController _hScroll = ScrollController();

  int selR = 0;
  int selC = 0;
  bool editing = false;

  Workbook get wb => widget.wb;
  int get si => widget.sheetIndex;

  @override
  void initState() {
    super.initState();
    _syncBar();
  }

  @override
  void dispose() {
    _gridFocus.dispose();
    _editFocus.dispose();
    _barFocus.dispose();
    _editCtl.dispose();
    _barCtl.dispose();
    _vScroll.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
  }

  void _syncBar() {
    _barCtl.text = wb.barText(si, selR, selC);
  }

  // ------------------------------------------------------------- navigation

  void _select(int r, int c) {
    if (editing) _commit();
    setState(() {
      selR = r;
      selC = c;
    });
    _syncBar();
    _gridFocus.requestFocus();
  }

  void _move(int dr, int dc) {
    final sh = wb.sheets[si];
    final r = math.max(0, math.min(sh.rowCount - 1, selR + dr));
    final c = math.max(0, math.min(sh.colCount - 1, selC + dc));
    setState(() {
      selR = r;
      selC = c;
    });
    _syncBar();
    _ensureVisible();
  }

  void _ensureVisible() {
    final sh = wb.sheets[si];
    if (_vScroll.hasClients) {
      final top = selR * _rowH;
      final vp = _vScroll.position.viewportDimension;
      final off = _vScroll.offset;
      final maxE = _vScroll.position.maxScrollExtent;
      if (top < off) {
        _vScroll.jumpTo(math.max(0, top));
      } else if (top + _rowH > off + vp) {
        _vScroll.jumpTo(math.min(maxE, top + _rowH - vp));
      }
    }
    if (_hScroll.hasClients) {
      var left = 0.0;
      for (var i = 0; i < selC; i++) {
        left += sh.colWidths[i];
      }
      final w = sh.colWidths[selC];
      final vp = _hScroll.position.viewportDimension;
      final off = _hScroll.offset;
      final maxE = _hScroll.position.maxScrollExtent;
      if (left < off) {
        _hScroll.jumpTo(math.max(0, left));
      } else if (left + w + _headW > off + vp) {
        _hScroll.jumpTo(math.min(maxE, left + w + _headW - vp));
      }
    }
  }

  // ---------------------------------------------------------------- saisie

  void _startEdit({String? initial}) {
    if (!wb.canEdit(si, selR, selC)) {
      _toast(wb.sheets[si].protected && !wb.isAdmin
          ? 'Feuille protégée : seul l’admin peut la modifier.'
          : 'Cellule protégée : seul l’admin peut modifier une formule.');
      return;
    }
    final text = initial ?? wb.rawOf(si, selR, selC);
    _editCtl.text = text;
    _editCtl.selection = TextSelection.collapsed(offset: text.length);
    setState(() => editing = true);
    _barCtl.text = text;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && editing) _editFocus.requestFocus();
    });
  }

  void _commit({int dr = 0, int dc = 0}) {
    if (!editing) return;
    final text = _editCtl.text;
    editing = false;
    final err = wb.setCell(si, selR, selC, text);
    if (err != null) _toast(err);
    if (mounted) {
      setState(() {});
      _syncBar();
      _gridFocus.requestFocus();
      if (dr != 0 || dc != 0) _move(dr, dc);
    }
  }

  void _cancel() {
    if (!editing) return;
    setState(() => editing = false);
    _syncBar();
    _gridFocus.requestFocus();
  }

  void _clearCell() {
    if (!wb.canEdit(si, selR, selC)) {
      _toast('Cellule protégée.');
      return;
    }
    wb.setCell(si, selR, selC, '');
    _syncBar();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (editing) return KeyEventResult.ignored;
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.enter) {
      _move(1, 0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp) {
      _move(-1, 0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowLeft) {
      _move(0, -1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.tab) {
      _move(0, 1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.pageDown) {
      _move(15, 0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.pageUp) {
      _move(-15, 0);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.f2) {
      _startEdit();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) {
      _clearCell();
      return KeyEventResult.handled;
    }
    final ch = e.character;
    if (ch != null &&
        ch.isNotEmpty &&
        ch.codeUnitAt(0) >= 32 &&
        ch.codeUnitAt(0) != 127 &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isMetaPressed) {
      _startEdit(initial: ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _onEditKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.tab) {
      _commit(dc: 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final sh = wb.sheets[si];
    var totalW = _headW;
    for (final w in sh.colWidths) {
      totalW += w;
    }
    return Column(
      children: [
        _formulaBar(),
        Expanded(
          child: Focus(
            focusNode: _gridFocus,
            autofocus: true,
            onKeyEvent: _onKey,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: totalW,
                child: Column(
                  children: [
                    _headerRow(sh.colWidths),
                    Expanded(
                      child: ListView.builder(
                        controller: _vScroll,
                        itemExtent: _rowH,
                        itemCount: sh.rowCount,
                        itemBuilder: (context, r) => _row(r),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _formulaBar() {
    final canEditSel = wb.canEdit(si, selR, selC);
    return Container(
      height: 34,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Container(
            width: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: _gridLine),
              borderRadius: BorderRadius.circular(3),
            ),
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text('${colName(selC)}${selR + 1}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          const Text('fx',
              style: TextStyle(
                  fontStyle: FontStyle.italic, color: _green, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _barCtl,
              focusNode: _barFocus,
              readOnly: !canEditSel,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: canEditSel ? null : 'Lecture seule',
              ),
              onSubmitted: (t) {
                final err = wb.setCell(si, selR, selC, t);
                if (err != null) _toast(err);
                _syncBar();
                _gridFocus.requestFocus();
              },
            ),
          ),
          if (!canEditSel) const Icon(Icons.lock_outline, size: 16, color: Colors.black45),
        ],
      ),
    );
  }

  Widget _headerRow(List<double> widths) {
    return SizedBox(
      height: _headH,
      child: Row(
        children: [
          Container(
            width: _headW,
            height: _headH,
            decoration: const BoxDecoration(
              color: _headBg,
              border: Border(
                right: BorderSide(color: _gridLine),
                bottom: BorderSide(color: _gridLine),
              ),
            ),
          ),
          for (var c = 0; c < widths.length; c++)
            Container(
              width: widths[c],
              height: _headH,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c == selC ? const Color(0xFFD3E8DB) : _headBg,
                border: const Border(
                  right: BorderSide(color: _gridLine),
                  bottom: BorderSide(color: _gridLine),
                ),
              ),
              child: Text(colName(c),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: c == selC ? FontWeight.bold : FontWeight.w500,
                      color: Colors.black87)),
            ),
        ],
      ),
    );
  }

  Widget _row(int r) {
    final sh = wb.sheets[si];
    final isHeader = sh.headerRows.contains(r);
    return Row(
      children: [
        Container(
          width: _headW,
          height: _rowH,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: r == selR ? const Color(0xFFD3E8DB) : _headBg,
            border: const Border(
              right: BorderSide(color: _gridLine),
              bottom: BorderSide(color: _gridLine),
            ),
          ),
          child: Text('${r + 1}',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: r == selR ? FontWeight.bold : FontWeight.normal,
                  color: Colors.black87)),
        ),
        for (var c = 0; c < sh.colCount; c++) _cell(r, c, isHeader),
      ],
    );
  }

  Widget _cell(int r, int c, bool isHeader) {
    final sh = wb.sheets[si];
    final sel = r == selR && c == selC;
    final v = wb.valueOf(si, r, c);
    final isNum = v is double;
    final isErr = v is XError;
    final text = displayText(v);

    Widget child;
    if (sel && editing) {
      child = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onEditKey,
        child: TextField(
          controller: _editCtl,
          focusNode: _editFocus,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (t) => _barCtl.text = t,
          onSubmitted: (_) => _commit(dr: 1),
        ),
      );
    } else {
      child = Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.clip,
        softWrap: false,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isErr ? Colors.red.shade700 : Colors.black87,
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _select(r, c),
      onDoubleTap: () {
        _select(r, c);
        _startEdit();
      },
      child: Container(
        width: sh.colWidths[c],
        height: _rowH,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: isNum ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: isHeader ? const Color(0xFFE4F1EA) : Colors.white,
          border: sel
              ? Border.all(color: _green, width: 2)
              : const Border(
                  right: BorderSide(color: _gridLine),
                  bottom: BorderSide(color: _gridLine),
                ),
        ),
        child: child,
      ),
    );
  }
}
