import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';

class RecapAnalyticsImpl implements RecapAnalytics {
  @override
  void track(String event, [Map<String, Object>? params]) {
    debugPrint('$event ${params ?? ''}');
  }
}
