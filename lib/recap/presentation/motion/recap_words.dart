import 'package:koshiqa/recap/constants/recap_timings.dart';

double recapSpan(double time, double start, double end) =>
    ((time - start) / (end - start)).clamp(0.0, 1.0);

/// 0 before [at], 1 once arrived.
double recapEnter(double time, double at,
        [double duration = RecapTimings.wordEnter]) =>
    RecapTimings.textEnter.transform(recapSpan(time, at, at + duration));

/// 0 in place, 1 gone. [since] is the time since the exit began.
double recapLeave(double? since) => since == null || since <= 0
    ? 0
    : RecapTimings.textExit
        .transform(recapSpan(since, 0, RecapTimings.textLeave));
