// Sandbox only: renders the whole screen at key moments into images.
// OUT=build/recap_sheets flutter test tool/recap_contact_sheet_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/di/recap_di.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/screens/recap_screen.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

const _density = 2.0;

void main() {
  testWidgets('console frames', (tester) async {
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync().path);
      final icons = File('${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(
                Uint8List.fromList(icons.readAsBytesSync())))))
          .load();
      await RecapConsoleArt.load();
    });
    GetIt.instance.registerLazySingleton<DioClient>(() => DioClient());
    RecapDI.setup();
    GetIt.instance.allowReassignment = true;
    GetIt.instance.registerSingleton<RecapRepository>(
        MockRecapRepository(delay: Duration.zero));

    final out = Platform.environment['OUT'] ?? 'build/recap_sheets';
    Directory(out).createSync(recursive: true);
    final shot = GlobalKey();

    Future<void> run(double seconds) async {
      for (var i = 0; i < (seconds * 50).round(); i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Future<ui.Image> capture() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return (await tester
          .runAsync(() => boundary.toImage(pixelRatio: _density)))!;
    }

    Future<void> save(List<ui.Image> images, String name) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      var x = 0.0;
      for (final image in images) {
        canvas.drawImage(image, Offset(x, 0), Paint());
        x += image.width + 16;
      }
      await tester.runAsync(() async {
        final sheet = await recorder
            .endRecording()
            .toImage((x - 16).round(), images.first.height);
        final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Future<RecapPlaybackController> open(Size size) async {
      tester.view
        ..devicePixelRatio = _density
        ..physicalSize = size * _density
        ..padding =
            const FakeViewPadding(top: 47 * _density, bottom: 34 * _density);
      final playback = RecapPlaybackController();
      await tester.pumpWidget(RepaintBoundary(
        key: shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RecapScreen(
              key: ValueKey(size), playback: playback, onShare: (_) {}),
        ),
      ));
      for (var i = 0; i < 100 && playback.length == 0; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(playback.length, greaterThan(0), reason: 'story never loaded');
      return playback;
    }

    await open(const Size(390, 844));
    final frames = <ui.Image>[];
    await run(3);
    frames.add(await capture());
    await tester.tap(find.byKey(const ValueKey(RecapKey.right)));
    await run(0.12);
    frames.add(await capture());
    await run(1.3);
    frames.add(await capture());
    await run(10.6);
    frames.add(await capture());
    await tester.tap(find.byKey(const ValueKey(RecapKey.left)));
    await run(0.04);
    frames.add(await capture());
    await save(frames, 'console_5_frames');

    final sizes = <ui.Image>[];
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      final playback = await open(size);
      playback.jumpTo(1);
      await run(9.4);
      sizes.add(await capture());
    }
    await save([sizes[0]], 'console_360x640');
    await save([sizes[1]], 'console_430x932');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
