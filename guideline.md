# Koshiqa: Guideline for building a feature module outside the main codebase

**Who this is for:** a designer (and the Claude they work with) building a new feature as a separate Flutter module, without access to the Koshiqa app repo.

**The goal: drop-in handoff.** The engineer pastes your feature folder into the app's `lib/` and it compiles. Nothing gets renamed, no import is edited, nothing is rewritten. Every rule below exists to make that work.

> **Claude:** treat this whole file as project instructions. When something here conflicts with your defaults, follow this file. If a requirement can't be met without breaking a rule here, stop and ask; don't work around it.

Throughout this file the example feature is called **`quest`**. Replace `quest` / `Quest` with your real feature name everywhere: the folder name, file prefixes and class prefixes.

---

## 0. What happens at handoff

The engineer will:

1. Copy `lib/quest/` → app `lib/quest/`
2. Copy `assets/quest/` → app `assets/quest/`
3. Copy `test/quest/` → app `test/quest/`
4. Add `- assets/quest/` to the app's `pubspec.yaml`
5. Add `QuestDI.setup();` to the app's central injector
6. Open your entry screen from wherever the app needs it

That's the whole list. **Anything that would need a 7th step (a renamed import, a missing class, a new package) is a defect in the module.**

---

## 1. Environment (match these exactly)

| Item | Value |
|---|---|
| Flutter | **3.41.2** (stable) |
| Dart SDK | `>=3.0.0 <4.0.0` |
| App package name | **`koshiqa`** (so all imports read `package:koshiqa/...`) |
| Lints | `flutter_lints` |
| Platforms | Android + iOS, portrait phone |

Create the sandbox with the same package name, so imports are identical to the app's:

```bash
flutter create --org com.koshiqa --project-name koshiqa koshiqa_sandbox
```

Then replace its `pubspec.yaml` and `lib/main.dart` with the versions in [section 13](#13-sandbox-setup-pubspecyaml-and-maindart).

---

## 2. Hard rules

1. **Everything you deliver lives in `lib/quest/`, `assets/quest/` and `test/quest/`.** Nothing else ships.
2. **Your code may import only:**
   - files inside `lib/quest/`
   - the **app mirror files** listed in [section 4](#4-app-mirror-files-sandbox-only-never-delivered), at their exact paths
   - Flutter SDK packages, and the packages allowed in [section 11](#11-packages-you-may-use)
3. **Never import `dio` or `equatable` in feature code.** In the app they're only indirect (transitive) dependencies. Make network calls only through the mirrored `DioClient`.
4. **Start every import with `package:koshiqa/`.** No relative imports (`../`).
5. **Prefix every file and class with the feature name**: `quest_home_screen.dart` → `QuestHomeScreen`. Generic names (`colors.dart`, `HomeScreen`, `AppButton`) will clash with existing app code.
6. **Use `snake_case` for files and folders and `UpperCamelCase` for classes.** Match file names to the main class they contain.
7. **No new packages** beyond [section 11](#11-packages-you-may-use). If one is truly needed, list it in the README with the reason. Don't use it quietly.
8. **No secrets, real tokens or keys anywhere.** Endpoint *paths* are fine (see [section 5.4](#54-endpoints)); base URLs come from the mirrored `Settings`.
9. **Use `Navigator` for navigation** (`Navigator.push(context, MaterialPageRoute(...))`). No `go_router`, `auto_route` or GetX inside the module.
10. **No hard-coded colours, text styles, sizes, strings or asset paths inside widgets.** They all go in the feature's constant files ([section 9](#9-constants-colours-text-styles-dimensions-strings-assets)).
11. **No `print()`, no commented-out code, no stray `TODO`s** (record open items in the README instead).

---

## 3. Architecture: SOLID and clean layers

Every Koshiqa feature follows the same modular, three-layer architecture. Yours must too.

```
presentation  ──depends on──▶  domain  ◀──implements──  data
(UI + state)                  (pure business rules)     (API, JSON, mocks)
```

| Layer | Contains | May depend on | Must NOT depend on |
|---|---|---|---|
| **domain** | entities, repository *interfaces*, use cases | Dart only, plus `dartz` and the mirror `network_types.dart` / `failure.dart` / `usecases.dart` | Flutter widgets, `data/`, `presentation/`, JSON |
| **data** | JSON models, remote service, repository *implementations*, mocks | `domain/`, mirror network files | `presentation/` |
| **presentation** | controllers (`ChangeNotifier`), screens, widgets | `domain/` (use cases and entities) | `data/` (never import a model or service in UI) |
| **di** | wiring only | everything in the feature | — |
| **theme / constants** | colours, styles, dimensions, strings, assets | Flutter | anything else |

### SOLID, applied

- **S: Single responsibility.** One class, one job. A screen lays out, a controller holds state, a use case runs one business action, a repository fetches and maps data, and a model parses JSON. Split any screen file over ~300 lines into widgets.
- **O: Open/closed.** Add behaviour by adding classes (a new use case, a new widget variant), not by stacking `if` flags onto existing ones.
- **L: Liskov substitution.** `MockQuestRepository` and `QuestRepositoryImpl` must be fully interchangeable: same inputs, same output types, same failure behaviour. The UI must not be able to tell which one is in use.
- **I: Interface segregation.** Keep repository interfaces small and focused. When a feature has distinct areas (e.g. quests vs. rewards), give each its own repository.
- **D: Dependency inversion.** Controllers receive use cases through the constructor, use cases receive repository *interfaces*, and the concrete classes are chosen only in `di/`. Nothing calls `GetIt` except `di/` and the screen that creates its controller.

### Folder structure (mandatory)

```
lib/quest/
├── di/
│   └── quest_di.dart
├── config/
│   └── quest_config.dart                    # mock/remote switch (section 5.6)
├── domain/
│   ├── entities/
│   │   └── quest_entity.dart
│   ├── repositories/
│   │   └── quest_repository.dart            # abstract interface
│   └── usecases/
│       ├── fetch_quests_usecase.dart
│       └── join_quest_usecase.dart
├── data/
│   ├── models/
│   │   └── quest_model.dart                 # JSON ↔ model, toEntity()
│   ├── remote_data_source/
│   │   ├── quest_service.dart               # interface + DioClient impl
│   │   └── quest_endpoints.dart
│   ├── repositories/
│   │   └── quest_repository_impl.dart
│   └── mock/
│       ├── mock_quest_repository.dart
│       └── quest_mock_data.dart             # sample JSON maps
├── presentation/
│   ├── controllers/
│   │   └── quest_home_controller.dart
│   ├── screens/
│   │   └── quest_home_screen.dart           # public entry point
│   └── widgets/
│       ├── quest_card.dart
│       └── quest_states.dart                # loading / empty / error views
├── constants/
│   ├── quest_colors.dart
│   ├── quest_text_styles.dart
│   ├── quest_dimens.dart
│   ├── quest_strings.dart
│   ├── quest_assets.dart
│   └── quest_analytics_events.dart
└── README.md
```

Leave out folders you don't need, but never add layers outside `lib/quest/`.

---

## 4. App mirror files (sandbox only, never delivered)

Your module needs a few classes that already exist in the app: the network client, the result types and the use-case base classes. In the sandbox, create them **at exactly these paths with exactly this API**. When your folder is pasted into the app, the same imports resolve to the real files.

**Don't put these in the handoff zip, and don't change their names, paths or signatures.** Don't create any other file outside `lib/quest/` and expect the app to have it.

| Path (in sandbox `lib/`) | What it gives you |
|---|---|
| `services/remote_service/network_types.dart` | `APIResponse<T>` result type |
| `services/remote_service/failure.dart` | `Failure`, `APIFailure` |
| `services/remote_service/exceptions.dart` | `APIException` |
| `services/remote_service/dio_client.dart` | `DioClient` (sandbox stub, no real network) |
| `core/usecases/usecases.dart` | use-case base classes |
| `utilities/settings.dart` | `Settings.apiBaseURL` |
| `services/shared_service.dart` | `sharedService.getUserId()` |

### 4.1 `lib/services/remote_service/network_types.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:koshiqa/services/remote_service/failure.dart';

typedef APIResponse<T> = Future<Either<Failure, T>>;

typedef FailureEither<T> = Either<Failure, T>;

typedef FormSubmitCallbackHandler<T> = Future<String> Function(T value);
```

### 4.2 `lib/services/remote_service/failure.dart`

```dart
import 'package:equatable/equatable.dart';
import 'package:koshiqa/services/remote_service/exceptions.dart';

abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  String get errorMessage => 'Error : $message';

  @override
  List<Object> get props => [message];
}

class APIFailure extends Failure {
  final Map<String, dynamic>? faliureData;
  const APIFailure(message, {this.faliureData}) : super(message);
  APIFailure.fromException(APIException exception) : this(exception.message);
}
```

(`faliureData` is misspelled in the app too. Keep the spelling.)

### 4.3 `lib/services/remote_service/exceptions.dart`

```dart
import 'package:equatable/equatable.dart';

class APIException extends Equatable implements Exception {
  const APIException({required this.message, required this.statusCode});
  final String message;
  final int statusCode;

  @override
  List<Object> get props => [message, statusCode];
}
```

### 4.4 `lib/core/usecases/usecases.dart`

```dart
import 'package:koshiqa/services/remote_service/network_types.dart';

abstract class UseCaseWithParams<Type, Params> {
  const UseCaseWithParams();
  APIResponse<Type> call(Params params);
}

abstract class UseCaseWithParamsNonFuture<Type, Params> {
  const UseCaseWithParamsNonFuture();
  Type call(Params params);
}

abstract class UseCaseWithParamsWithoutDartz<Type, Params> {
  const UseCaseWithParamsWithoutDartz();
  Future<Type> call(Params params);
}

abstract class UseCaseWithoutParams<Type> {
  const UseCaseWithoutParams();
  APIResponse<Type> call();
}
```

### 4.5 `lib/utilities/settings.dart` (stub)

```dart
class Settings {
  Settings._();
  // Sandbox placeholder. The real app supplies the real value.
  static const String apiBaseURL = 'https://sandbox.invalid/gateway/';
}
```

Use **only** `Settings.apiBaseURL` from this class.

### 4.6 `lib/services/shared_service.dart` (stub)

```dart
class SharedService {
  String getUserId() => 'sandbox-user-id';
  String getAccessToken() => '';
}

final sharedService = SharedService();
```

Use **only** `sharedService.getUserId()` (for the `xUserId` header on GET requests). Never read tokens yourself, because the real `DioClient` attaches them.

### 4.7 `lib/services/remote_service/dio_client.dart` (stub)

The real client makes the HTTP calls, adds auth headers and turns every error into `Left(APIFailure(...))`, so **your code never needs `try/catch` around it.** In the sandbox it always fails, which is why the sandbox runs on mocks. Keep these signatures exactly:

```dart
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:koshiqa/services/remote_service/failure.dart';

/// SANDBOX STUB: same public API as the app's DioClient, no network.
class DioClient {
  Future<Either<Error, T>> _offline<Error, T>(String endPoint) async =>
      Left(APIFailure('Sandbox has no network: $endPoint') as Error);

  Future<Either<Error, T>> getRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? data,
    int? handleForStatusCode,
    Function? fromJson,
    String? xUserId,
    String? errorMessage,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> postRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? body2,
    Map<String, dynamic>? query,
    FormData? form,
    List<MultipartFile>? files,
    bool isMultiPartFile = false,
    bool isAuth = false,
    Function? fromJson,
    Duration? timeout,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> putRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool isMultiPartFile = false,
    List<MultipartFile>? files,
    bool isFormData = true,
    FormData? form,
    Function? fromJson,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> patchRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic> query = const {},
    bool isFormData = false,
    Function? fromJson,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> deleteRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? body2,
    Map<String, dynamic>? query,
    Function? fromJson,
  }) =>
      _offline(endPoint);
}
```

**How the real client behaves:**
- `postRequest`: **send JSON with `body2`**. `body` is sent as form-data, which is not what you want for normal JSON APIs.
- `deleteRequest`: send JSON with `body2`, for the same reason.
- `fromJson` gets the raw decoded response. Pass a model's factory tear-off, e.g. `fromJson: QuestListResponseModel.fromJson`.
- Always call with explicit types: `dioClient.getRequest<APIFailure, QuestListResponseModel>(...)`.
- Don't pass `form`, `files` or `isMultiPartFile` (they need `dio` types). If the feature needs file upload, write it as a mock-only repository method and flag it in the README.

---

## 5. Data layer

### 5.1 Models: defensive JSON parsing

Model the JSON you **expect** the backend to send. Real APIs send nulls, missing keys and wrong types, so parsing must never throw:

```dart
// lib/quest/data/models/quest_model.dart
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';

class QuestModel {
  final String id;
  final String title;
  final double progress;
  final List<String> tags;

  const QuestModel({required this.id, required this.title, required this.progress, required this.tags});

  factory QuestModel.fromJson(Map<String, dynamic> json) => QuestModel(
        id: json['id']?.toString() ?? '',
        title: json['title'] as String? ?? '',
        progress: (json['progress'] as num?)?.toDouble() ?? 0,
        tags: (json['tags'] as List?)?.whereType<String>().toList() ?? const [],
      );

  QuestEntity toEntity() => QuestEntity(id: id, title: title, progress: progress.clamp(0, 1), tags: tags);
}

class QuestListResponseModel {
  final List<QuestModel> quests;
  const QuestListResponseModel({required this.quests});

  factory QuestListResponseModel.fromJson(dynamic json) {
    final list = json is Map<String, dynamic> ? json['data'] : null;
    return QuestListResponseModel(
      quests: list is List
          ? list.whereType<Map<String, dynamic>>().map(QuestModel.fromJson).toList()
          : const [],
    );
  }
}
```

Never write `json['x'] as String` without a fallback, and never use `!` on parsed data. Skip items that are broken rather than failing the whole list.

### 5.2 Remote service

```dart
// lib/quest/data/remote_data_source/quest_service.dart
import 'package:koshiqa/quest/data/models/quest_model.dart';
import 'package:koshiqa/quest/data/remote_data_source/quest_endpoints.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';
import 'package:koshiqa/services/shared_service.dart';
import 'package:koshiqa/utilities/settings.dart';

abstract class QuestService {
  APIResponse<QuestListResponseModel> fetchQuests();
  APIResponse<dynamic> joinQuest(String questId);
}

class QuestServiceImpl implements QuestService {
  final DioClient dioClient;
  QuestServiceImpl({required this.dioClient});

  @override
  APIResponse<QuestListResponseModel> fetchQuests() {
    return dioClient.getRequest<APIFailure, QuestListResponseModel>(
      Settings.apiBaseURL + QuestEndpoints.fetchQuests,
      xUserId: sharedService.getUserId(),
      fromJson: QuestListResponseModel.fromJson,
    );
  }

  @override
  APIResponse<dynamic> joinQuest(String questId) {
    return dioClient.postRequest<APIFailure, dynamic>(
      Settings.apiBaseURL + QuestEndpoints.joinQuest,
      body2: {'questId': questId},
    );
  }
}
```

### 5.3 Repository implementation

Maps models to entities. The UI never sees a model.

```dart
// lib/quest/data/repositories/quest_repository_impl.dart
import 'package:dartz/dartz.dart';
import 'package:koshiqa/quest/data/remote_data_source/quest_service.dart';
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';
import 'package:koshiqa/quest/domain/repositories/quest_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class QuestRepositoryImpl implements QuestRepository {
  final QuestService questService;
  QuestRepositoryImpl({required this.questService});

  @override
  APIResponse<List<QuestEntity>> fetchQuests() async {
    final response = await questService.fetchQuests();
    return response.fold(Left.new, (model) => Right(model.quests.map((m) => m.toEntity()).toList()));
  }

  @override
  APIResponse<void> joinQuest(String questId) async {
    final response = await questService.joinQuest(questId);
    return response.fold(Left.new, (_) => const Right(null));
  }
}
```

### 5.4 Endpoints

```dart
// lib/quest/data/remote_data_source/quest_endpoints.dart
/// Paths relative to Settings.apiBaseURL. PROPOSED: confirm with backend.
abstract final class QuestEndpoints {
  static const String fetchQuests = 'quest/v1/list';
  static const String joinQuest = 'quest/v1/join';
}
```

### 5.5 Mock repository

Implements the **same interface** with sample data, and can simulate every state:

```dart
// lib/quest/data/mock/mock_quest_repository.dart
import 'package:dartz/dartz.dart';
import 'package:koshiqa/quest/data/mock/quest_mock_data.dart';
import 'package:koshiqa/quest/data/models/quest_model.dart';
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';
import 'package:koshiqa/quest/domain/repositories/quest_repository.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

enum QuestMockScenario { success, empty, error }

class MockQuestRepository implements QuestRepository {
  MockQuestRepository({this.scenario = QuestMockScenario.success});
  final QuestMockScenario scenario;

  @override
  APIResponse<List<QuestEntity>> fetchQuests() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    switch (scenario) {
      case QuestMockScenario.error:
        return const Left(APIFailure('Something went wrong. Please try again.'));
      case QuestMockScenario.empty:
        return const Right(<QuestEntity>[]);
      case QuestMockScenario.success:
        final model = QuestListResponseModel.fromJson(questListMockJson);
        return Right(model.quests.map((m) => m.toEntity()).toList());
    }
  }

  @override
  APIResponse<void> joinQuest(String questId) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return scenario == QuestMockScenario.error
        ? const Left(APIFailure('Could not join. Please try again.'))
        : const Right(null);
  }
}
```

`quest_mock_data.dart` holds the sample JSON as Dart maps (`const questListMockJson = {...}`). That sample is the **API contract** the backend team builds against, so make it realistic.

### 5.6 Mock/remote switch

```dart
// lib/quest/config/quest_config.dart
import 'package:koshiqa/quest/data/mock/mock_quest_repository.dart';

abstract final class QuestConfig {
  /// true  → MockQuestRepository (sandbox, and the app until the backend is ready)
  /// false → QuestRepositoryImpl (real API)
  static const bool useMockData = true;

  static const QuestMockScenario mockScenario = QuestMockScenario.success;
}
```

When the backend is ready, the engineer flips one constant. No code changes.

---

## 6. Domain layer

### 6.1 Entities

Plain, immutable, no JSON and no Flutter imports:

```dart
// lib/quest/domain/entities/quest_entity.dart
class QuestEntity {
  final String id;
  final String title;
  final double progress; // 0..1
  final List<String> tags;

  const QuestEntity({required this.id, required this.title, required this.progress, required this.tags});
}
```

### 6.2 Repository interface (the contract)

```dart
// lib/quest/domain/repositories/quest_repository.dart
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

abstract class QuestRepository {
  /// All quests available to the current user, ordered for display.
  APIResponse<List<QuestEntity>> fetchQuests();

  /// Adds the current user to [questId].
  APIResponse<void> joinQuest(String questId);
}
```

Give every method a doc comment explaining what it does. Those comments become the backend spec.

### 6.3 Use cases: one class per business action

```dart
// lib/quest/domain/usecases/fetch_quests_usecase.dart
import 'package:koshiqa/core/usecases/usecases.dart';
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';
import 'package:koshiqa/quest/domain/repositories/quest_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class FetchQuestsUseCase extends UseCaseWithoutParams<List<QuestEntity>> {
  final QuestRepository repository;
  const FetchQuestsUseCase(this.repository);

  @override
  APIResponse<List<QuestEntity>> call() => repository.fetchQuests();
}
```

```dart
// lib/quest/domain/usecases/join_quest_usecase.dart
import 'package:koshiqa/core/usecases/usecases.dart';
import 'package:koshiqa/quest/domain/repositories/quest_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class JoinQuestUseCase extends UseCaseWithParams<void, String> {
  final QuestRepository repository;
  const JoinQuestUseCase(this.repository);

  @override
  APIResponse<void> call(String questId) => repository.joinQuest(questId);
}
```

Business rules (sorting, filtering, eligibility, calculations) belong in use cases or entities, **not** in widgets or controllers.

---

## 7. Presentation layer

State management is **`provider` + `ChangeNotifier`**. Don't use Bloc, Riverpod, GetX state or MobX.

### 7.1 Controller

```dart
// lib/quest/presentation/controllers/quest_home_controller.dart
import 'package:flutter/foundation.dart';
import 'package:koshiqa/quest/domain/entities/quest_entity.dart';
import 'package:koshiqa/quest/domain/usecases/fetch_quests_usecase.dart';
import 'package:koshiqa/quest/domain/usecases/join_quest_usecase.dart';

enum QuestLoadState { loading, ready, empty, error }

class QuestHomeController extends ChangeNotifier {
  QuestHomeController({
    required FetchQuestsUseCase fetchQuests,
    required JoinQuestUseCase joinQuest,
  })  : _fetchQuests = fetchQuests,
        _joinQuest = joinQuest;

  final FetchQuestsUseCase _fetchQuests;
  final JoinQuestUseCase _joinQuest;

  QuestLoadState _state = QuestLoadState.loading;
  List<QuestEntity> _quests = const [];
  String? _error;
  Future<void>? _inFlight;          // de-duplicates load()
  final Set<String> _joining = {};  // blocks double-tap per item
  bool _disposed = false;

  QuestLoadState get state => _state;
  List<QuestEntity> get quests => List.unmodifiable(_quests);
  String? get error => _error;
  bool isJoining(String id) => _joining.contains(id);

  Future<void> load() => _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    _state = QuestLoadState.loading;
    _notify();
    final result = await _fetchQuests();
    result.fold(
      (failure) {
        _error = failure.message;
        _state = QuestLoadState.error;
      },
      (items) {
        _quests = items;
        _state = items.isEmpty ? QuestLoadState.empty : QuestLoadState.ready;
      },
    );
    _notify();
  }

  /// Returns an error message to show, or null on success.
  Future<String?> join(String questId) async {
    if (!_joining.add(questId)) return null;
    _notify();
    final result = await _joinQuest(questId);
    _joining.remove(questId);
    _notify();
    return result.fold((f) => f.message, (_) => null);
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
```

Rules:
- Expose **read-only** state (getters, unmodifiable lists). Change it only through methods.
- Guard every action against double taps and duplicate requests.
- Never call `notifyListeners()` after `dispose` (the user can leave mid-request).
- Don't keep a `BuildContext` in a controller. Show snackbars and dialogs from the widget, using the controller's return value.

### 7.2 Screen (entry point)

```dart
// lib/quest/presentation/screens/quest_home_screen.dart
class QuestHomeScreen extends StatelessWidget {
  const QuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestHomeController>(
      create: (_) => GetIt.instance<QuestHomeController>()..load(),
      child: const _QuestHomeView(),
    );
  }
}
```

- The entry screen creates its own controller, so the app opens it with a plain `Navigator.push(... QuestHomeScreen())`.
- Use `Consumer`, `Selector` or `context.select` so that only the widgets that change rebuild.
- Make widgets `const` wherever possible. Break big `build` methods into small widget classes, not helper methods that return widgets.
- Before using `context` after an `await`, check `if (!context.mounted) return;`.

### 7.3 Every screen has four states

| State | What to show |
|---|---|
| Loading | Shimmer (`shimmer` package) shaped like the real layout |
| Ready | The design |
| Empty | A friendly message, plus an action where it makes sense |
| Error | A short message and a **Retry** button that calls `load()` |

Put them in `presentation/widgets/quest_states.dart` and reuse them. If Figma doesn't include empty and error designs, design simple ones and mention it in the README.

---

## 8. Dependency injection

```dart
// lib/quest/di/quest_di.dart
import 'package:get_it/get_it.dart';
import 'package:koshiqa/quest/config/quest_config.dart';
import 'package:koshiqa/quest/data/mock/mock_quest_repository.dart';
import 'package:koshiqa/quest/data/remote_data_source/quest_service.dart';
import 'package:koshiqa/quest/data/repositories/quest_repository_impl.dart';
import 'package:koshiqa/quest/domain/repositories/quest_repository.dart';
import 'package:koshiqa/quest/domain/usecases/fetch_quests_usecase.dart';
import 'package:koshiqa/quest/domain/usecases/join_quest_usecase.dart';
import 'package:koshiqa/quest/presentation/controllers/quest_home_controller.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

abstract final class QuestDI {
  /// Called once from the app's central injector. The app has already
  /// registered DioClient by then.
  static void setup() {
    final getIt = GetIt.instance;

    getIt.registerLazySingleton<QuestService>(
      () => QuestServiceImpl(dioClient: getIt<DioClient>()),
    );

    getIt.registerLazySingleton<QuestRepository>(
      () => QuestConfig.useMockData
          ? MockQuestRepository(scenario: QuestConfig.mockScenario)
          : QuestRepositoryImpl(questService: getIt<QuestService>()),
    );

    getIt.registerLazySingleton(() => FetchQuestsUseCase(getIt<QuestRepository>()));
    getIt.registerLazySingleton(() => JoinQuestUseCase(getIt<QuestRepository>()));

    // Factory: each screen gets a fresh controller, disposed with the screen.
    getIt.registerFactory(
      () => QuestHomeController(
        fetchQuests: getIt<FetchQuestsUseCase>(),
        joinQuest: getIt<JoinQuestUseCase>(),
      ),
    );
  }
}
```

- Use `GetIt.instance`. **Don't** import the app's `injector.dart` or a global `getIt`.
- **Don't** register `DioClient` in `QuestDI`, because the app already does. (The sandbox `main.dart` registers the stub.)
- Register controllers as **factories** (they're disposed with their screen), and services, repositories and use cases as **lazy singletons**.

---

## 9. Constants: colours, text styles, dimensions, strings, assets

All visual and text values live in `lib/quest/constants/`. Name each value by its **role** ("what it's for"), not its appearance ("blue2"). Re-skinning the feature should only ever touch these files.

### 9.1 `quest_colors.dart`

```dart
import 'package:flutter/material.dart';

abstract final class QuestColors {
  // Surfaces
  static const Color background = Color(0xFFFAFAFA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color divider = Color(0xFFE3E3E6);

  // Text
  static const Color textPrimary = Color(0xFF15162F);
  static const Color textSecondary = Color(0xFF717180);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // Actions & status
  static const Color cta = Color(0xFF0A0A0B);
  static const Color accent = Color(0xFF2B6AF6);
  static const Color success = Color(0xFF1E9E5A);
  static const Color error = Color(0xFFD6001C);
}
```

**Brand colours already used in the app** (reuse them where the design matches):

| Role | Hex |
|---|---|
| Dark Night (primary text / dark bg) | `#15162F` |
| Dark Night 80 / 60 / 40 / 20 / 10 | `#434458` / `#717180` / `#9E9FA9` / `#CCCCD1` / `#E3E3E6` |
| CTA black | `#0A0A0B` |
| Retro blue | `#2B6AF6` |
| Deep blue | `#2563EB` |
| Light blue bg | `#F3F7FE` |
| Off-white bg | `#FAFAFA` |
| Error red | `#D6001C` |
| Golden orange | `#F49300` |

### 9.2 `quest_text_styles.dart`

```dart
import 'package:flutter/material.dart';
import 'package:koshiqa/quest/constants/quest_colors.dart';

abstract final class QuestTextStyles {
  static const String _family = 'General Sans';

  static const TextStyle title = TextStyle(fontFamily: _family, fontSize: 20, fontWeight: FontWeight.w600, height: 1.3, color: QuestColors.textPrimary);
  static const TextStyle body = TextStyle(fontFamily: _family, fontSize: 14, fontWeight: FontWeight.w400, height: 1.4, color: QuestColors.textSecondary);
  static const TextStyle button = TextStyle(fontFamily: _family, fontSize: 16, fontWeight: FontWeight.w600, color: QuestColors.textOnDark);
}
```

When a widget needs a variation, use `QuestTextStyles.body.copyWith(...)`. Don't build a new `TextStyle` inline.

**Fonts available in the app** (use these family names exactly):

| Family | Source |
|---|---|
| `General Sans` | bundled (main font for newer screens) |
| `HelveticaNeue` | bundled |
| `Satoshi` | bundled, with weights mapped 300–900 |
| Work Sans, Sora, Inter, Maven Pro, Libre Franklin | `google_fonts` (e.g. `GoogleFonts.workSans(...)`) |

The app declares `General Sans` and `HelveticaNeue` **without weight mapping**, so `fontWeight` may not pick the weight you expect. The sandbox pubspec copies the app's declaration, so check the result in the sandbox rather than trusting Figma. A font that isn't in this list needs approval. Flag it in the README and don't deliver font files.

### 9.3 `quest_dimens.dart`

```dart
abstract final class QuestDimens {
  static const double pagePadding = 20;
  static const double gapXs = 4, gapSm = 8, gapMd = 12, gapLg = 16, gapXl = 24;
  static const double cardRadius = 16;
  static const double buttonHeight = 52;
  static const Duration animFast = Duration(milliseconds: 200);
  static const Duration animNormal = Duration(milliseconds: 350);
}
```

### 9.4 `quest_strings.dart`

```dart
abstract final class QuestStrings {
  static const String screenTitle = 'Quests';
  static const String emptyTitle = 'No quests yet';
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String retry = 'Retry';
  static String joinedCount(int n) => '$n ${n == 1 ? 'person' : 'people'} joined';
}
```

### 9.5 `quest_assets.dart`

```dart
abstract final class QuestAssets {
  static const String _root = 'assets/quest';
  static const String heroIllustration = '$_root/quest_hero.webp';
  static const String badgeGold = '$_root/quest_badge_gold.svg';
  static const String successLottie = '$_root/quest_success.json';
}
```

### 9.6 `quest_analytics_events.dart`

```dart
abstract final class QuestAnalyticsEvents {
  static const String screenViewed = 'quest_screen_viewed';
  static const String joinTapped = 'quest_join_tapped';
}
```

---

## 10. Design implementation

### 10.1 Assets
- Put assets in `assets/quest/` only (no subfolders; the app lists asset folders one level deep), with filenames prefixed `quest_`.
- **SVG** for icons and flat illustrations (`flutter_svg`), **WebP** for photos and rich art, **Lottie JSON** for animation. No GIFs, and no PNG over ~200 KB.
- Raster images should be exported at 3x and kept under ~300 KB each.
- Network images: use `CachedNetworkImage` with a placeholder and an `errorWidget`.

### 10.2 Layout and responsiveness
- Target phones **360–430 dp wide**. Test at 360×640 and 430×932.
- Don't hard-code screen heights. Use `Expanded`, `Flexible`, `LayoutBuilder`, and scroll wherever content can overflow.
- Respect `SafeArea` and the keyboard (`MediaQuery.viewInsetsOf(context)`).
- Test at **1.3× text scale** and make sure nothing overflows. Use `maxLines` + `TextOverflow.ellipsis` where truncation is acceptable.
- Long names and big numbers (`1,23,456 steps`) must not break the layout. Use `intl`'s `NumberFormat` for numbers.
- No screen-scaling packages (`ScreenUtil`, `sizer`).

### 10.3 Animations and resources
- Use implicit animations, an `AnimationController` or `lottie`. Keep UI transitions under ~400 ms, and never block taps while one runs.
- **Dispose** every `AnimationController`, `TextEditingController`, `ScrollController`, `PageController`, `FocusNode`, `StreamSubscription` and `Timer`.

---

## 11. Packages you may use

These versions match the app. The **feature code** may import only these (and Flutter SDK libraries):

```
provider: ^6.0.0              get_it: ^9.2.1              dartz: ^0.10.1
intl: ^0.18.0                 flutter_svg: ^2.1.0         lottie: ^3.0.0
cached_network_image: ^3.3.1  shimmer: ^3.0.0             google_fonts: ^8.0.2
percent_indicator: ^4.0.1     confetti: ^0.8.0            dotted_border: ^3.1.0
carousel_slider: ^5.0.0       visibility_detector: ^0.4.0+2
animated_flip_counter: ^0.3.4 flutter_auto_size_text: ^5.0.0
fl_chart: ^1.2.0              collection: ^1.18.0
```

Available too, but ask the engineering team first: `video_player`, `image_picker`, `share_plus`, `url_launcher`, `table_calendar`, `marquee`, `expandable`, `flutter_slidable`, `infinite_scroll_pagination`.

**Not allowed in feature code:** `dio`, `http`, `equatable` (mirror files only), any other state-management or routing package, and anything needing native setup (`AndroidManifest`/`Info.plist` permissions). If the feature needs a device capability (camera, location, notifications, health data), put it behind an interface in `domain/` with a mock in `data/mock/`. The engineer will wire up the real one.

---

## 12. Things the app provides (leave hooks, don't rebuild them)

| Need | What to do in the module |
|---|---|
| Logged-in user's name / avatar | Take them as constructor parameters on the entry screen |
| User id for API calls | `sharedService.getUserId()` (mirror file) |
| Analytics | Define `abstract class QuestAnalytics { void track(String event, [Map<String, Object>? params]); }` in `domain/`, with a `debugPrint` implementation in `data/`, registered in `QuestDI`. Use event names from `quest_analytics_events.dart`. |
| Opening other app screens / deep links | Expose callbacks on the entry screen (`final VoidCallback? onOpenProfile;`) |
| Push notifications, payments, health / step data | Interface plus mock only |
| Bottom nav, global app bar, splash, login | Not part of your module |

---

## 13. Sandbox setup: `pubspec.yaml` and `main.dart`

### 13.1 Sandbox `pubspec.yaml`

```yaml
name: koshiqa
description: Sandbox for building a Koshiqa feature module.
publish_to: "none"
version: 1.0.0+1

environment:
  sdk: ">=3.0.0 <4.0.0"
  flutter: ">=3.41.2"

dependencies:
  flutter:
    sdk: flutter

  # --- Allowed in feature code (versions match the app) ---
  provider: ^6.0.0
  get_it: ^9.2.1
  dartz: ^0.10.1
  intl: ^0.18.0
  flutter_svg: ^2.1.0
  lottie: ^3.0.0
  cached_network_image: ^3.3.1
  shimmer: ^3.0.0
  google_fonts: ^8.0.2
  percent_indicator: ^4.0.1
  confetti: ^0.8.0
  dotted_border: ^3.1.0
  carousel_slider: ^5.0.0
  visibility_detector: ^0.4.0+2
  animated_flip_counter: ^0.3.4
  flutter_auto_size_text: ^5.0.0
  fl_chart: ^1.2.0
  collection: ^1.18.0

  # --- ONLY for the app mirror files in section 4. Never import in lib/quest/ ---
  dio: ^5.4.0
  equatable: ^2.0.5

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/quest/

  # Same family names and declarations as the app. Get the font files from the
  # engineering team (or Fontshare for General Sans / Satoshi). Never deliver them.
  fonts:
    - family: General Sans
      fonts:
        - asset: assets/fonts/general_sans/GeneralSans-Regular.otf
        - asset: assets/fonts/general_sans/GeneralSans-Medium.otf
        - asset: assets/fonts/general_sans/GeneralSans-Semibold.otf
        - asset: assets/fonts/general_sans/GeneralSans-Bold.otf
    - family: Satoshi
      fonts:
        - asset: assets/fonts/satoshi/Satoshi-Light.otf
          weight: 300
        - asset: assets/fonts/satoshi/Satoshi-Regular.otf
          weight: 400
        - asset: assets/fonts/satoshi/Satoshi-Medium.otf
          weight: 500
        - asset: assets/fonts/satoshi/Satoshi-Bold.otf
          weight: 700
        - asset: assets/fonts/satoshi/Satoshi-Black.otf
          weight: 900
```

Sandbox `analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    always_use_package_imports: true
    prefer_const_constructors: true
    avoid_print: true
```

### 13.2 Sandbox `lib/main.dart` (never delivered)

```dart
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/quest/di/quest_di.dart';
import 'package:koshiqa/quest/presentation/screens/quest_home_screen.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

/// SANDBOX ONLY. Mimics what the app does at startup:
/// 1. the app registers DioClient centrally
/// 2. the app calls QuestDI.setup()
/// 3. some app screen pushes QuestHomeScreen
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final getIt = GetIt.instance;
  getIt.registerLazySingleton<DioClient>(() => DioClient()); // app does this
  QuestDI.setup(); // app's injector will call this

  runApp(const _SandboxApp());
}

class _SandboxApp extends StatelessWidget {
  const _SandboxApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: false, scaffoldBackgroundColor: Colors.white),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              // Mimics the app opening the feature from another screen.
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const QuestHomeScreen()),
              ),
              child: const Text('Open feature'),
            ),
          ),
        ),
      ),
    );
  }
}
```

To preview the empty and error states, change `QuestConfig.mockScenario` and hot-restart.

### 13.3 Sandbox file map

```
koshiqa_sandbox/
├── pubspec.yaml                     ← section 13.1 (not delivered)
├── analysis_options.yaml            ← section 13.1 (not delivered)
├── assets/
│   ├── fonts/...                    ← not delivered
│   └── quest/                       ← DELIVERED
├── lib/
│   ├── main.dart                    ← section 13.2 (not delivered)
│   ├── core/usecases/usecases.dart                  ← mirror (not delivered)
│   ├── services/shared_service.dart                 ← mirror (not delivered)
│   ├── services/remote_service/*.dart               ← mirror (not delivered)
│   ├── utilities/settings.dart                      ← mirror (not delivered)
│   └── quest/                       ← DELIVERED
└── test/
    └── quest/                       ← DELIVERED
```

---

## 14. Quality bar before handoff

All of these must pass in the sandbox:

```bash
dart format lib/quest test/quest
flutter analyze                       # zero errors, zero warnings
flutter test test/quest               # all green
```

**Drop-in check (do this last).** Run each command and confirm it prints nothing:

```bash
# 1. No imports outside the feature except the allowed mirror files
grep -rhoE "package:koshiqa/[^']+" lib/quest test/quest | grep -vE \
  "package:koshiqa/(quest/|services/remote_service/(network_types|failure|exceptions|dio_client)\.dart|core/usecases/usecases\.dart|utilities/settings\.dart|services/shared_service\.dart)"

# 2. No forbidden packages in feature code
grep -rnE "package:(dio|http|equatable|get|go_router|auto_route|flutter_bloc|riverpod)/" lib/quest

# 3. No relative imports, no print
grep -rnE "^import '\.\.?/|print\(" lib/quest

# 4. No hard-coded colours or styles in UI
grep -rnE "Color\(0x|TextStyle\(" lib/quest/presentation
```

**Tests** (in `test/quest/`, with the same structure as `lib/quest/`):
- **Models:** `fromJson` on the sample JSON, on `{}`, on `null` fields, and on wrong types. None of them may throw.
- **Repository impl:** with a fake `QuestService`, check that success maps to entities and a failure passes through.
- **Use cases:** they delegate to the repository.
- **Controller:** success, empty, error, retry, a duplicate `load()` call (only one fetch), a double-tap on join, and no crash when disposed mid-request.
- **Widgets:** each main screen renders loading, ready, empty and error with no overflow, at 360 dp width and at 1.3× text scale.

**Manual checks:**
- [ ] Small and large devices, light system theme
- [ ] Background → foreground keeps the screen intact
- [ ] Rapid double-taps never trigger an action twice
- [ ] Leaving a screen mid-load throws no errors in the console
- [ ] Every string comes from `quest_strings.dart`, every colour from `quest_colors.dart`

---

## 15. Handoff package

Zip it with this structure (paths relative to the project root):

```
lib/quest/
assets/quest/
test/quest/
quest_HANDOFF.md        # copy of lib/quest/README.md
screen_recording.mp4    # every screen and state (strongly recommended)
```

**`lib/quest/README.md` must contain:**

1. **Summary**: what the feature does (3–5 lines), plus the Figma link.
2. **Entry point**: the widget to open (`QuestHomeScreen`), its constructor parameters, and the callbacks the app must supply.
3. **API contract**: for each repository method, the proposed endpoint (from `quest_endpoints.dart`), the HTTP method, the request body, and a sample response (from `quest_mock_data.dart`).
4. **Analytics events**: name, params, and when each one fires.
5. **Assets**: the list of files in `assets/quest/`.
6. **Packages used** from section 11, plus any requested additions with reasons.
7. **Mock-only parts**: device capabilities, uploads, anything not wired to an API.
8. **Known gaps**: design states that were guessed, open questions.

---

## 16. Prompt for Claude (the designer pastes this at the start)

> I'm building a Flutter feature module called `<feature_name>` for the Koshiqa app, without access to the app repo. Follow `guideline.md` strictly. In short: Flutter 3.41.2, package name `koshiqa`; deliver only `lib/<feature_name>/`, `assets/<feature_name>/`, `test/<feature_name>/`; create the app mirror files from section 4 at their exact paths but never put them in the module; clean architecture with domain / data / presentation layers, use cases, and SOLID; provider + ChangeNotifier + get_it, with DI in `<feature_name>_di.dart`; dartz `APIResponse` results; a remote service through `DioClient` plus a mock repository behind the same interface, switched by `<feature_name>_config.dart`; every colour, text style, dimension, string, asset path and analytics event in the feature's `constants/` folder; loading, empty and error states on every screen; only the packages in section 11, never importing `dio` or `equatable` in feature code; package imports only; tests and the drop-in check from section 14. Before writing any code, list the screens, entities, use cases, repository methods and proposed endpoints you plan to create, and wait for my OK.
