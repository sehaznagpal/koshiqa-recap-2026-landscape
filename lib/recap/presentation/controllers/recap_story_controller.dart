import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/constants/recap_analytics_events.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/usecases/build_recap_story_usecase.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';

enum RecapLoadState { loading, ready, empty, error }

class RecapStoryController extends ChangeNotifier {
  RecapStoryController({
    required FetchRecapUseCase fetchRecap,
    required BuildRecapStoryUseCase buildStory,
    required RecapAnalytics analytics,
    Future<RecapArt> Function() loadArt = RecapArt.load,
  })  : _fetchRecap = fetchRecap,
        _buildStory = buildStory,
        _analytics = analytics,
        _loadArt = loadArt;

  final FetchRecapUseCase _fetchRecap;
  final BuildRecapStoryUseCase _buildStory;
  final RecapAnalytics _analytics;
  final Future<RecapArt> Function() _loadArt;

  RecapLoadState _state = RecapLoadState.loading;
  RecapStoryEntity? _story;
  RecapArt? _art;
  String? _error;
  Future<void>? _inFlight;
  bool _disposed = false;

  RecapLoadState get state => _state;
  RecapStoryEntity? get story => _story;
  RecapArt? get art => _art;
  String? get error => _error;

  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    _state = RecapLoadState.loading;
    _notify();
    final artLoad = _loadArt();
    final result = await _fetchRecap();
    final art = await artLoad;
    if (_disposed) return;
    result.fold(
      (failure) {
        _error = failure.message;
        _state = RecapLoadState.error;
      },
      (data) {
        if (data.isEmpty) {
          _state = RecapLoadState.empty;
          return;
        }
        _art = art;
        _story = _buildStory(BuildRecapStoryParams(
          data: data,
          builtFamilies: RecapSceneRegistry.builtFamilies,
        ));
        _state = RecapLoadState.ready;
        _analytics.track(RecapAnalyticsEvents.screenViewed);
      },
    );
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
