import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/di/recap_di.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/sandbox/sandbox_chapter_page.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';
import 'package:koshiqa/sandbox/sandbox_index.dart';
import 'package:koshiqa/sandbox/sandbox_key_sound.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

/// SANDBOX ONLY: the chapter index, and the story behind it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GetIt.instance.registerLazySingleton<DioClient>(() => DioClient());
  RecapDI.setup();
  GetIt.instance.allowReassignment = true;
  final sound = SandboxKeySound();
  GetIt.instance.registerSingleton<RecapKeySound>(sound);
  unawaited(sound.load());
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
    navigatorObservers: [sandboxRoutes],
    onGenerateRoute: _route,
  ));
}

/// Each chapter has its own URL. The index sits underneath all of them, so
/// closing a chapter always lands on it.
Route<void> _route(RouteSettings settings) {
  SandboxChapter? chapter;
  for (final candidate in sandboxChapters) {
    if (candidate.route == settings.name &&
        sandboxSpan(candidate.number) != null) {
      chapter = candidate;
    }
  }
  final story = chapter != null || settings.name == sandboxPlayAll;
  return PageRouteBuilder<void>(
    settings: settings,
    // The index has already grown into the chapter, so it arrives in place.
    transitionDuration: Duration.zero,
    reverseTransitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, __, ___) => story
        ? SandboxChapterPage(chapter: chapter)
        : const SandboxIndex(),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
