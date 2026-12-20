import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_visual_direction.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/di/recap_di.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/screens/recap_story_screen.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

/// SANDBOX ONLY. Never delivered.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GetIt.instance.registerLazySingleton<DioClient>(() => DioClient());
  RecapDI.setup();
  runApp(const _SandboxApp());
}

class _SandboxApp extends StatelessWidget {
  const _SandboxApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Recap prototype',
        theme: ThemeData(
          useMaterial3: false,
          scaffoldBackgroundColor: Colors.white,
        ),
        // Keeps a phone-width column on desktop browsers.
        builder: (context, child) => ColoredBox(
          color: Colors.black,
          child: Center(
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width.clamp(0, 402),
              child: child,
            ),
          ),
        ),
        home: const _SandboxHome(),
      );
}

class _SandboxHome extends StatefulWidget {
  const _SandboxHome();

  @override
  State<_SandboxHome> createState() => _SandboxHomeState();
}

class _SandboxHomeState extends State<_SandboxHome> {
  static const _labels = ['A: World', 'B: Arcade', 'C: Handheld'];

  RecapBodyFont _font = RecapBodyFont.generalSans;
  RecapMockScenario _scenario = RecapMockScenario.success;

  void _open(RecapVisualDirection direction) {
    final getIt = GetIt.instance;
    getIt.unregister<FetchRecapUseCase>();
    getIt.registerSingleton(
      FetchRecapUseCase(MockRecapRepository(scenario: _scenario)),
    );
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RecapStoryScreen(
          firstName: 'Sehaz',
          direction: direction,
          bodyFont: _font,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final direction in RecapVisualDirection.values)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: ElevatedButton(
                    onPressed: () => _open(direction),
                    child: Text(_labels[direction.index]),
                  ),
                ),
              const SizedBox(height: 24),
              DropdownButton<RecapBodyFont>(
                value: _font,
                onChanged: (font) => setState(() => _font = font!),
                items: [
                  for (final font in RecapBodyFont.values)
                    DropdownMenuItem(value: font, child: Text(font.name)),
                ],
              ),
              DropdownButton<RecapMockScenario>(
                value: _scenario,
                onChanged: (value) => setState(() => _scenario = value!),
                items: [
                  for (final value in RecapMockScenario.values)
                    DropdownMenuItem(value: value, child: Text(value.name)),
                ],
              ),
            ],
          ),
        ),
      );
}
