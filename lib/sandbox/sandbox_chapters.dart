import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// SANDBOX ONLY: the chapters, as the static index links to them.
class SandboxChapter {
  const SandboxChapter(this.number, this.route);

  final int number;
  final String route;
}

const String sandboxPlayAll = '/all';

/// The biggest day asked for in the link, as ?date=2026-12-01.
DateTime? sandboxDate;

const List<SandboxChapter> sandboxChapters = [
  SandboxChapter(1, '/total-stats'),
  SandboxChapter(2, '/contests'),
  SandboxChapter(3, '/your-pattern'),
  SandboxChapter(4, '/side-stuff'),
  SandboxChapter(5, '/community'),
  SandboxChapter(6, '/koshiqa'),
  SandboxChapter(7, '/share-card'),
];

/// The script for the typical user.
List<RecapScreenSpec> sandboxScript() => recapScript(
    RecapModel.fromJson(
            recapMockJson(recapTypicalStickers, bestDay: sandboxDate))
        .toEntity());

/// The scripted screens of chapter [number], as (first, one past the last), or
/// null while it has none.
(int, int)? sandboxSpan(int number) {
  final script = sandboxScript();
  bool own(RecapScreenSpec spec) => spec.chapter == number - 1;
  final first = script.indexWhere(own);
  return first < 0 ? null : (first, script.lastIndexWhere(own) + 1);
}
