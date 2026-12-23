// Sandbox only: renders key frames of both scenes into one image.
// OUT=/path.png SIZE=390x844 flutter test tool/recap_contact_sheet_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/usecases/build_recap_story_usecase.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';

/// (scene, seconds into it)
const _frames = [
  (0, 0.0),
  (0, 1.45),
  (0, 3.0),
  (0, 5.3),
  (0, 6.5),
  (1, 9.5),
];
const _columns = 6;

void main() {
  testWidgets('contact sheet', (tester) async {
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync().path);
      final art = await RecapArt.load();
      final data =
          (await MockRecapRepository(delay: Duration.zero).fetchRecap())
              .getOrElse(() => throw StateError('mock'));
      final story = const BuildRecapStoryUseCase()(BuildRecapStoryParams(
          data: data, builtFamilies: RecapSceneRegistry.builtFamilies));
      final scenes = RecapSceneRegistry.build(story, art);

      final size = (Platform.environment['SIZE'] ?? '390x844').split('x');
      final width = double.parse(size[0]);
      final scale = width / 390;
      final height = double.parse(size[1]) / scale;
      const safeTop = 47.0;
      final textScale = double.parse(Platform.environment['TEXT_SCALE'] ?? '1');

      const cell = 300.0;
      final cellHeight = cell * height / 390;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final chrome = Paint()..color = Colors.white;
      for (var i = 0; i < _frames.length; i++) {
        final (index, time) = _frames[i];
        var before = 0.0;
        for (var s = 0; s < index; s++) {
          before += scenes[s].timeline.total;
        }
        canvas.save();
        canvas.translate(
            (i % _columns) * (cell + 8), (i ~/ _columns) * (cellHeight + 8));
        canvas.clipRect(Rect.fromLTWH(0, 0, cell, cellHeight));
        canvas.scale(cell / 390);
        scenes[index].paint(
            canvas,
            RecapFrame(
              height: height,
              safeTop: safeTop / scale,
              textScale: textScale,
              time: time,
              worldTime: before + time,
            ));
        // Where the progress bar and close button sit.
        final top = safeTop / scale;
        canvas.drawRect(Rect.fromLTWH(12, top + 6, 366, 4), chrome);
        canvas.drawCircle(Offset(354, top + 34), 9, chrome);
        canvas.restore();
      }
      final image = await recorder.endRecording().toImage(
          (_columns * (cell + 8)).round(),
          (_frames.length ~/ _columns * (cellHeight + 8)).round());
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(Platform.environment['OUT'] ?? 'build/recap_contact_sheet.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
