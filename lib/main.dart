import 'dart:async';

import 'dart:convert';

import 'package:koshiqa/recap/presentation/scenes/recap_inventory.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/di/recap_di.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/sandbox/sandbox_audio_engine.dart';
import 'package:koshiqa/sandbox/sandbox_chapter_page.dart';
import 'package:koshiqa/sandbox/sandbox_prefs_stub.dart'
    if (dart.library.js_interop) 'package:koshiqa/sandbox/sandbox_prefs_web.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';
import 'package:koshiqa/sandbox/sandbox_download_stub.dart'
    if (dart.library.js_interop) 'package:koshiqa/sandbox/sandbox_download_web.dart';
import 'package:koshiqa/sandbox/sandbox_key_sound.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

/// SANDBOX ONLY: the story, served under /play/. The index is site/index.html.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GetIt.instance.registerLazySingleton<DioClient>(() => DioClient());
  RecapDI.setup();
  GetIt.instance.allowReassignment = true;
  final sound = SandboxKeySound();
  GetIt.instance.registerSingleton(sound);
  unawaited(sound.load());
  final recapSound = RecapSound(SandboxAudioEngine(),
      muted: sandboxRead('recap_sound_muted') == 'true',
      choices: _choices(),
      onMuted: (muted) => sandboxWrite('recap_sound_muted', '$muted'));
  GetIt.instance.registerSingleton(recapSound);
  // Read while the title shows, without holding it up.
  unawaited(recapSound.load());
  // The console is there from the first frame.
  await RecapConsoleArt.load();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: false),
    // In a wide browser window the story keeps a phone's shape.
    builder: (context, child) => ColoredBox(
      color: Colors.black,
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth / box.maxHeight <= 0.6
            ? child!
            : Center(
                child: AspectRatio(
                    aspectRatio: 390 / 844, child: ClipRect(child: child)),
              ),
      ),
    ),
    // Only the linked chapter, with nothing underneath.
    onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
    onGenerateRoute: _route,
  ));
}

/// What was picked on the Sounds page.
Map<String, String> _choices() {
  try {
    return Map<String, String>.from(
        json.decode(sandboxRead('recap_sound_choice') ?? '{}') as Map);
  } catch (_) {
    return const {};
  }
}

/// Each chapter has its own URL. Anything else goes to the index.
Route<void> _route(RouteSettings settings) {
  final link = Uri.parse(settings.name ?? '/');
  sandboxDate = DateTime.tryParse(link.queryParameters['date'] ?? '');
  recapItemLimit = int.tryParse(link.queryParameters['items'] ?? '');
  SandboxChapter? chapter;
  for (final candidate in sandboxChapters) {
    if (candidate.route == link.path &&
        sandboxSpan(candidate.number) != null) {
      chapter = candidate;
    }
  }
  final story = chapter != null || link.path == sandboxPlayAll;
  if (!story) sandboxGoHome();
  return PageRouteBuilder<void>(
    settings: settings,
    transitionDuration: Duration.zero,
    pageBuilder: (_, __, ___) => story
        ? SandboxChapterPage(chapter: chapter)
        : const ColoredBox(color: Colors.black),
  );
}
