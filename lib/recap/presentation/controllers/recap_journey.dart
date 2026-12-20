import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// The single clock behind the scenery. Everything moves in whole steps.
class RecapJourney extends ChangeNotifier {
  RecapJourney({required this.speed}) {
    _timer = Timer.periodic(RecapDimens.tick, (_) => advance());
  }

  final int speed;
  late final Timer _timer;

  int _tick = 0;
  int _pageTick = 0;
  int _from = -RecapDimens.segment;
  int _distance = -RecapDimens.segment;
  int _target = 0;

  /// Length of the line currently being typed out, if any.
  int typedLength = 0;
  bool _typingSkipped = false;

  int get tick => _tick;
  int get distance => _distance;
  bool get walking => _distance != _target;
  int get ticksOnPage => _tick - _pageTick;

  /// True once the user has moved past the first arrival.
  bool get hasAdvanced => _from >= 0;

  /// 0 when leaving a stop, 1 on arrival at the next.
  double get progress =>
      _target == _from ? 1 : (_distance - _from) / (_target - _from);

  int get typedCount =>
      _typingSkipped ? typedLength : math.min(typedLength, ticksOnPage * 2);

  void goTo(int page) {
    _from = _distance;
    _target = page * RecapDimens.segment;
    _pageTick = _tick;
    _typingSkipped = false;
    notifyListeners();
  }

  /// Shows the whole line. Returns false if there was nothing left to type.
  bool skipTyping() {
    if (typedCount >= typedLength) return false;
    _typingSkipped = true;
    notifyListeners();
    return true;
  }

  void advance() {
    _tick++;
    if (_distance < _target) {
      _distance = math.min(_target, _distance + speed);
    } else if (_distance > _target) {
      _distance = math.max(_target, _distance - speed);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
