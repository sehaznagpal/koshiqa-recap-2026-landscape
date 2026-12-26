import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink_line.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Where a plain stat begins, as the 844 tall design has it.
double recapStatTop(double height) => height * 198 / 844;

const double recapLeadGap = 9, recapTailGap = 7, recapNoteGap = 14;

/// One centred line in its own line box.
class RecapPlainLine {
  RecapPlainLine(String text, TextStyle style,
      [double widest = RecapLayout.wide]) {
    var painter = _lay(text, style);
    if (painter.width > widest) {
      final size = style.fontSize! * widest / painter.width;
      painter.dispose();
      painter = _lay(text, style.copyWith(fontSize: size));
    }
    _painter = painter;
  }

  static TextPainter _lay(String text, TextStyle style) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr)
    ..layout();

  late final TextPainter _painter;

  double get width => _painter.width;
  double get height => _painter.height;

  void paint(Canvas canvas, double top, Color colour, [double alpha = 1]) {
    if (alpha <= 0) return;
    final at = Offset((RecapLayout.screen - width) / 2, top);
    if (alpha >= 1 && colour == const Color(0xFFFFFFFF)) {
      _painter.paint(canvas, at);
      return;
    }
    canvas.saveLayer(
        (at & _painter.size).inflate(4),
        Paint()
          ..colorFilter = ColorFilter.mode(
              colour.withValues(alpha: colour.a * alpha), BlendMode.srcIn));
    _painter.paint(canvas, at);
    canvas.restore();
  }

  void dispose() => _painter.dispose();
}

/// A line rising 12 with a fade [since] its moment.
void recapLand(Canvas canvas, RecapPlainLine line, double top, Color colour,
    double since) {
  final p = Curves.easeOutCubic.transform(recapSpan(since, 0, 0.35));
  if (p <= 0) return;
  line.paint(canvas, top + (RecapType.calm ? 0 : 12 * (1 - p)), colour, p);
}

enum _Kind { line, block, note, small, medals }

/// One piece of a stat: what it says, how it is set and when it lands.
class _Piece {
  _Piece(this.kind, this.at, [this.lines = const []]);

  final _Kind kind;
  final double at;
  final List<RecapPlainLine> lines;
}

/// The one way a stat is set: a centred column with a block behind its main
/// number or phrase.
class RecapTextLayout {
  RecapTextLayout(
      this.stat, this.stage, int chapter, double textScale) {
    final scale = textScale.clamp(0.9, 1.15);
    const white = Color(0xFFFFFFFF);
    _Piece words(_Kind kind, String text, double at) {
      final style = switch (kind) {
        _Kind.note => RecapType.text(16 * scale),
        _Kind.small => RecapType.text(14 * scale),
        _ => RecapType.text(RecapLayout.support * scale),
      }
          .copyWith(color: white);
      return _Piece(kind, at, [
        for (final line
            in RecapInkLine.split(text, style, RecapLayout.wide))
          RecapPlainLine(line, style)
      ]);
    }

    final key = stat.big ?? stat.number!;
    final counted = RegExp(r'^\d').hasMatch(key);
    _pieces = [
      words(_Kind.line, stat.lead, stat.leadAt),
      _Piece(_Kind.block, stat.numberAt, [
        RecapPlainLine(
            key,
            RecapType.key(counted ? RecapLayout.number : 26 * scale)
                .copyWith(color: white),
            RecapLayout.wide - 20),
      ]),
      if (stat.medals.isNotEmpty) ...[
        _Piece(_Kind.medals, stat.medalsAt, [
          for (final place in stat.medals)
            RecapPlainLine(place,
                RecapType.text(14 * scale).copyWith(color: white), 110),
        ]),
        words(_Kind.line, stat.closing!, stat.closingAt),
        words(_Kind.line, stat.pill!, stat.closingAt + 0.5),
        if (stat.together case final everyone?)
          words(_Kind.small, everyone, stat.closingAt + 1.2),
      ] else if (stat.tight && stat.pill != null) ...[
        // The biggest day: its unit, its date and the question.
        words(_Kind.line, stat.unit!, stat.numberAt + 0.5),
        words(_Kind.note, stat.pill!, stat.numberAt + 0.9),
        words(_Kind.note, stat.closing!, stat.closingAt),
      ] else if (stat.tight) ...[
        // Days: the excuses, then the answer to them.
        words(_Kind.note, stat.closing!, stat.closingAt),
        words(_Kind.line, stat.unit!, stat.closingAt + 1),
      ] else ...[
        if (stat.unit case final unit?)
          words(_Kind.line, unit, stat.numberAt + 0.5),
        if (stat.closing case final closing?)
          words(_Kind.note, closing, stat.closingAt),
      ],
    ];
  }

  final RecapStat stat;
  final RecapStage stage;
  late final List<_Piece> _pieces;

  /// How long it takes to go once tapped.
  double get leaves => RecapLayout.exit;

  static const double _medalWide = 52, _medal = 70, _blockTall = 64;

  double _gap(_Piece before, _Piece next) => switch (next.kind) {
        _Kind.block => recapLeadGap,
        _Kind.note || _Kind.small || _Kind.medals => recapNoteGap,
        _Kind.line =>
          before.kind == _Kind.block ? recapTailGap : recapNoteGap / 2,
      };

  double _tall(_Piece piece) => switch (piece.kind) {
        _Kind.block => _blockTall,
        _Kind.medals => _medal + piece.lines.first.height,
        _ => piece.lines.fold(0, (h, line) => h + line.height),
      };

  void paint(Canvas canvas, double t, double height, RecapPlainInk ink) {
    var total = 0.0;
    for (var i = 0; i < _pieces.length; i++) {
      total += _tall(_pieces[i]) +
          (i == 0 ? 0 : _gap(_pieces[i - 1], _pieces[i]));
    }
    var y = max(
        8.0,
        min(recapStatTop(height),
            RecapStage.headTop(height) - 12 - total));
    for (var i = 0; i < _pieces.length; i++) {
      final piece = _pieces[i];
      if (i > 0) y += _gap(_pieces[i - 1], piece);
      final since = t - piece.at;
      switch (piece.kind) {
        case _Kind.block:
          final words = piece.lines.first;
          final area = Rect.fromCenter(
              center: Offset(RecapLayout.screen / 2, y + _blockTall / 2),
              width: words.width + 20,
              height: _blockTall);
          recapBlock(canvas, area, ink.block,
              wipe: recapWipe(since),
              draw: () => words.paint(
                  canvas, area.center.dy - words.height / 2, ink.onBlock));
        case _Kind.medals:
          _medals(canvas, piece, since, y, ink.text);
        default:
          var at = y;
          for (final line in piece.lines) {
            recapLand(canvas, line, at, ink.text, since);
            at += line.height;
          }
      }
      y += _tall(piece);
    }
  }

  void _medals(Canvas canvas, _Piece piece, double since, double top,
      Color colour) {
    for (var i = 0; i < piece.lines.length; i++) {
      final s = since - i * 0.35;
      if (s < 0) continue;
      final x = RecapLayout.screen / 2 +
          (i - (piece.lines.length - 1) / 2) * 120;
      final alpha = recapSpan(s, 0, 0.25);
      stage.image(canvas, stage.art.items[RecapItem.medal]!,
          Rect.fromLTWH(x - _medalWide / 2, top, _medalWide, _medal), alpha);
      final label = piece.lines[i];
      canvas.save();
      canvas.translate(x - RecapLayout.screen / 2, 0);
      label.paint(canvas, top + _medal, colour, alpha);
      canvas.restore();
    }
  }

  void dispose() {
    for (final piece in _pieces) {
      for (final line in piece.lines) {
        line.dispose();
      }
    }
  }
}
