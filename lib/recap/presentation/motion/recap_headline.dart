import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// A letter, word or digit of a Display, at its place.
class _Unit {
  _Unit(this.text, this.x, this.line, this.width, {this.place = 0});
  final String text;
  final double x, width;
  final int line;

  /// The digit's place value; 0 for anything that is not a digit.
  final int place;
}

/// A screen's one Display. Laid out and rasterised once, then moved in its
/// chapter's own way.
class RecapHeadline {
  RecapHeadline(this.type, String text, {String suffix = ''})
      : _number = RegExp(r'^[\d,.]+%?$').hasMatch(text) {
    var percent = suffix;
    var value = text;
    if (_number && value.endsWith('%')) {
      percent = '%';
      value = value.substring(0, value.length - 1);
    }
    _value = value;
    final oneWord = !value.contains(' ');
    var size = _number || oneWord ? type.displaySize / RecapType.unit : 42.0;
    // Numbers never wrap: they shrink until they fit.
    for (;;) {
      _lay(value, percent, size);
      if (_widest <= RecapType.wide || size < 20) break;
      dispose();
      size *= min(0.95, RecapType.wide / _widest);
    }
  }

  final RecapType type;
  final bool _number;
  late final String _value;

  /// One map per weight; only the weighing chapter has more than one.
  final List<Map<String, RecapTextImage>> _images = [];
  final List<_Unit> _units = [];
  final List<double> _lines = [];
  RecapTextImage? _suffix;
  double _line = 0, _size = 0, _widest = 0;

  double get height => _line * _lines.length;

  bool get _byLetter =>
      _number ||
      type.move == RecapMove.letters ||
      type.move == RecapMove.float;

  void _lay(String text, String suffix, double size) {
    _units.clear();
    _lines.clear();
    _images.clear();
    _size = size * RecapType.unit;
    final weights = [type.displayWeight];
    final style = type.display(size: size);
    RecapTextImage draw(String part, TextStyle style) =>
        RecapTextImage(part, style, pad: true);

    Map<String, double> widths = {};
    double wide(String part) => widths[part] ??= () {
          final painter = TextPainter(
              text: TextSpan(text: part, style: style),
              textDirection: TextDirection.ltr)
            ..layout();
          _line = painter.height;
          final width = painter.width;
          painter.dispose();
          return width;
        }();

    var lines = [text];
    final words = text.split(' ');
    if (!_number && words.length > 1 && wide(text) > RecapType.wide) {
      // Two lines, as even as they can be.
      var best = double.infinity;
      for (var i = 1; i < words.length; i++) {
        final pair = [
          words.sublist(0, i).join(' '),
          words.sublist(i).join(' ')
        ];
        final longest = max(wide(pair[0]), wide(pair[1]));
        if (longest < best) {
          best = longest;
          lines = pair;
        }
      }
    }

    final needed = <String>{};
    if (_number) {
      final column =
          [for (var i = 0; i < 10; i++) wide('$i')].reduce(max);
      final decimals =
          text.contains('.') ? text.length - text.indexOf('.') - 1 : 0;
      var place = 1;
      final cells = <(String, double, int)>[];
      var total = 0.0;
      for (var i = text.length - 1; i >= 0; i--) {
        final digit = int.tryParse(text[i]);
        final width = digit == null ? wide(text[i]) : column;
        cells.add((text[i], width, digit == null ? 0 : place));
        if (digit != null) place *= 10;
        total += width;
      }
      _scale = pow(10, decimals).toInt();
      var x = 0.0;
      for (final (char, width, at) in cells.reversed) {
        _units.add(_Unit(char, x, 0, width, place: at));
        x += width;
      }
      needed.addAll('0123456789'.split(''));
      needed.addAll([for (final unit in _units) unit.text]);
      if (suffix.isNotEmpty) {
        final pixel = type.move == RecapMove.weigh && suffix == '%';
        final face =
            pixel ? type.percent : type.display(size: size * 44 / 72);
        _suffix = draw(suffix, face);
        _suffixGap = pixel ? 4 * RecapType.unit : 0;
        _suffixDrop = _baseline('0', style) - _baseline(suffix, face);
        total += _suffixGap + _suffix!.width;
      }
      _lines.add(total);
    } else {
      for (var line = 0; line < lines.length; line++) {
        final part = lines[line];
        final painter = TextPainter(
            text: TextSpan(text: part, style: style),
            textDirection: TextDirection.ltr)
          ..layout();
        _line = painter.height;
        _lines.add(painter.width);
        final pieces = _byLetter ? part.split('') : part.split(' ');
        var at = 0;
        for (final piece in pieces) {
          final end = at + piece.length;
          final boxes = painter.getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: end));
          if (piece.trim().isNotEmpty && boxes.isNotEmpty) {
            _units.add(
                _Unit(piece, boxes.first.left, line, wide(piece)));
            needed.add(piece);
          }
          at = _byLetter ? end : end + 1;
        }
        painter.dispose();
      }
    }
    for (final weight in weights) {
      final face = type.display(size: size, weight: weight);
      _images.add({for (final part in needed) part: draw(part, face)});
    }
    _widest = _lines.reduce(max);
  }

  int _scale = 1;
  double _suffixGap = 0, _suffixDrop = 0;

  static double _baseline(String text, TextStyle style) {
    final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr)
      ..layout();
    final baseline =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.dispose();
    return baseline;
  }
  final Paint _layer = Paint();

  static double _span(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  static double _out(double t, double from, [double length = 0.7]) =>
      Curves.easeOutExpo.transform(_span(t, from, from + length));

  void _soft(Canvas canvas, Rect area, double sigma, double alpha,
      void Function() draw) {
    _layer
      ..color = RecapColors.opaque.withValues(alpha: alpha.clamp(0, 1))
      ..imageFilter = sigma > 0.2
          ? ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma)
          : null;
    canvas.saveLayer(area.inflate(24), _layer);
    draw();
    canvas.restore();
  }

  /// [t] is the time since the Display began. [value] is the count to show;
  /// left out, a number counts itself up in about a second.
  void paint(Canvas canvas, double t,
      {required double top,
      required Color colour,
      double? value,
      double opacity = 1}) {
    if (t <= 0 || opacity <= 0) return;
    const centre = RecapDimens.designWidth / 2;
    final calm = RecapType.calm;
    final move = calm ? null : type.move;
    final fade = _span(t, 0, calm ? 0.4 : 0.3);
    final area = Rect.fromLTWH(0, top, RecapDimens.designWidth, height);

    canvas.save();
    if (move == RecapMove.grow) {
      final scale = 0.92 + 0.08 * _out(t, 0);
      canvas.translate(centre, top + height / 2);
      canvas.scale(scale);
      canvas.translate(-centre, -top - height / 2);
    }

    final target =
        _number ? double.parse(_value.replaceAll(',', '')) : 0.0;
    final counted = calm
        ? target
        : value ?? target * Curves.easeOutCubic.transform(_span(t, 0, 1.0));
    final v = (counted * _scale).clamp(0.0, target * _scale);
    final weight = move == RecapMove.weigh
        ? (_span(t, 0, 1.0) * (_images.length - 1)).round()
        : _images.length - 1;
    final images = _images[weight];

    void unit(int i, Color colour, Offset shift, double alpha) {
      final u = _units[i];
      var x = centre - _lines[u.line] / 2 + u.x + shift.dx;
      var y = top + u.line * _line + shift.dy;
      var seen = alpha;
      var blur = 0.0;
      switch (move) {
        case RecapMove.letters:
          y += (1 - _out(t, i * 0.035, 0.6)) * _line;
        case RecapMove.float:
          final p = _out(t, 0, 0.8);
          y += (1 - p) * 24;
          x += (i - (_units.length - 1) / 2) * _size * 0.12 * (1 - p);
          seen *= p;
        case RecapMove.glow:
          final p = _out(t, i * 0.18, 0.6);
          seen *= p;
          blur = (1 - p) * 6;
        case RecapMove.odometer || RecapMove.weigh:
          y += (1 - _out(t, _number ? 0 : i * 0.06)) * _line * 0.5;
        case RecapMove.grow || null:
          break;
      }
      if (seen <= 0) return;

      void one(String text, double dy) {
        final image = images[text]!;
        image.paint(canvas, Offset(x + (u.width - image.width) / 2, y + dy),
            colour, seen);
      }

      void drawIt() {
        if (u.place == 0) {
          // A comma shows once there is a digit to its left.
          if (_number && i + 1 < _units.length) {
            final left = i > 0 ? _units[i - 1].place : 0;
            if (left > _scale && v < left) return;
          }
          one(u.text, 0);
          return;
        }
        if (u.place > _scale && v < u.place) return;
        final whole = (v + 1e-6).floor();
        final digit = (whole ~/ u.place) % 10;
        final below = v - (whole ~/ u.place) * u.place;
        final roll = move == RecapMove.odometer
            ? (below - (u.place - 1)).clamp(0.0, 1.0)
            : 0.0;
        if (roll <= 0) {
          one('$digit', 0);
          return;
        }
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(x - 2, y, u.width + 4, _line));
        one('$digit', -roll * _line);
        one('${(digit + 1) % 10}', (1 - roll) * _line);
        canvas.restore();
      }

      if (move == RecapMove.letters) {
        // Each letter slides up from behind the foot of its line.
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(x - 8, top + u.line * _line - 8,
            u.width + 16, _line + 12));
        drawIt();
        canvas.restore();
      } else if (blur > 0.2) {
        _soft(canvas, Rect.fromLTWH(x, y, u.width, _line), blur, 1, drawIt);
      } else {
        drawIt();
      }
    }

    void all(Color colour, Offset shift, double alpha) {
      for (var i = 0; i < _units.length; i++) {
        unit(i, colour, shift, alpha);
      }
      final suffix = _suffix;
      if (suffix != null) {
        // After the count, uncovered in three pixel steps.
        final steps = move == RecapMove.weigh
            ? (_span(t, 1.0, 1.3) * 3).ceil()
            : 3;
        if (steps > 0) {
          final at = Offset(
              centre + _lines.first / 2 - suffix.width + shift.dx,
              top + _suffixDrop + shift.dy);
          canvas.save();
          canvas.clipRect(Rect.fromLTWH(at.dx - 8, at.dy - 8,
              suffix.width + 16, (suffix.height + 16) * steps / 3));
          suffix.paint(canvas, at, colour, alpha);
          canvas.restore();
        }
      }
    }

    final alpha = opacity * (move == RecapMove.letters ? 1 : fade);
    if (type.move == RecapMove.grow && colour.computeLuminance() > 0.5) {
      // A hard shadow, no blur.
      all(const Color(0xFF2A1458), const Offset(2, 3), alpha * 0.55);
    }
    if (type.move == RecapMove.glow && colour.computeLuminance() > 0.5) {
      final grown = _span(t, 1.0, 1.8);
      final breath = calm ? 1.0 : 0.85 + 0.15 * sin(t * 1.6);
      if (grown > 0) {
        _soft(canvas, area, 9, 0.5 * grown * breath * opacity,
            () => all(const Color(0xFFFFD562), Offset.zero, 1));
      }
    }
    all(colour, Offset.zero, alpha);
    canvas.restore();
  }

  void dispose() {
    for (final set in _images) {
      for (final image in set.values) {
        image.dispose();
      }
    }
    _images.clear();
    _suffix?.dispose();
    _suffix = null;
  }
}

/// A subheading or body line rising from behind a mask, word by word.
void recapReveal(Canvas canvas, RecapWords words, double t,
    {required double top, required Color colour, double opacity = 1}) {
  words.paint(canvas, t,
      left: RecapDimens.designWidth / 2,
      top: top,
      at: 0,
      color: colour,
      opacity: opacity,
      whole: RecapType.calm,
      masked: !RecapType.calm,
      stagger: 0.05);
}
