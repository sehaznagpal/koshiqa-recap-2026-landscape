import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/constants/recap_analytics_events.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';

enum RecapLoadState { loading, ready, empty, error }

class RecapStoryController extends ChangeNotifier {
  RecapStoryController({
    required FetchRecapUseCase fetchRecap,
    required RecapAnalytics analytics,
  })  : _fetchRecap = fetchRecap,
        _analytics = analytics;

  static const int pageCount = 2;

  final FetchRecapUseCase _fetchRecap;
  final RecapAnalytics _analytics;

  RecapLoadState _state = RecapLoadState.loading;
  RecapEntity? _recap;
  int _page = 0;
  bool _stepsCollected = false;
  Future<void>? _inFlight;
  bool _disposed = false;

  RecapLoadState get state => _state;
  RecapEntity? get recap => _recap;
  int get page => _page;
  bool get stepsCollected => _stepsCollected;

  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    _state = RecapLoadState.loading;
    _notify();
    final result = await _fetchRecap();
    result.fold(
      (failure) => _state = RecapLoadState.error,
      (recap) {
        _recap = recap;
        _state = recap == null ? RecapLoadState.empty : RecapLoadState.ready;
        if (recap != null) _trackPage();
      },
    );
    _notify();
  }

  void next() => _goTo(_page + 1);

  void previous() => _goTo(_page - 1);

  /// The steps sticker has landed. It stays collected if the user goes back.
  void collectSteps() {
    if (_stepsCollected) return;
    _stepsCollected = true;
    _notify();
  }

  void close() => _analytics.track(RecapAnalyticsEvents.closed);

  void _goTo(int page) {
    if (_state != RecapLoadState.ready || page < 0 || page >= pageCount) return;
    _page = page;
    _trackPage();
    _notify();
  }

  void _trackPage() =>
      _analytics.track(RecapAnalyticsEvents.pageViewed, {'page': _page});

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
