import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/di/recap_di.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/screens/recap_screen.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

/// SANDBOX ONLY: the story plus a debug panel.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GetIt.instance.registerLazySingleton<DioClient>(() => DioClient());
  RecapDI.setup();
  GetIt.instance.allowReassignment = true;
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
    home: const _Sandbox(),
  ));
}

class _Sandbox extends StatefulWidget {
  const _Sandbox();

  @override
  State<_Sandbox> createState() => _SandboxState();
}

class _SandboxState extends State<_Sandbox> {
  RecapPlaybackController _playback = RecapPlaybackController();
  RecapMockScenario _user = RecapMockScenario.typical;
  bool _open = false;

  void _pick(RecapMockScenario user) {
    GetIt.instance.registerSingleton<RecapRepository>(
        MockRecapRepository(scenario: user));
    setState(() {
      _user = user;
      _playback = RecapPlaybackController();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      RecapScreen(
        key: ValueKey(_playback),
        playback: _playback,
        onShare: (bytes) => debugPrint('share: ${bytes.length} bytes'),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Material(
          color: _open ? Colors.black87 : Colors.transparent,
          child: SafeArea(
            top: false,
            child: _open ? _panel() : _toggle(Icons.bug_report),
          ),
        ),
      ),
    ]);
  }

  Widget _toggle(IconData icon) => Align(
        alignment: Alignment.bottomRight,
        child: IconButton(
          icon: Icon(icon, color: Colors.white54),
          onPressed: () => setState(() => _open = !_open),
        ),
      );

  Widget _panel() => ListenableBuilder(
        listenable: _playback,
        builder: (context, _) => DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _toggle(Icons.expand_more),
            Wrap(spacing: 4, children: [
              for (final user in RecapMockScenario.values)
                _chip(user.name, user == _user, () => _pick(user)),
            ]),
            Wrap(spacing: 4, children: [
              for (var i = 0; i < _playback.length; i++)
                _chip('scene ${i + 1}', i == _playback.index,
                    () => _playback.jumpTo(i)),
              _chip('replay', false, _playback.replay),
              _chip('0.25x', _playback.speed < 1,
                  () => _playback.speed = _playback.speed < 1 ? 1 : 0.25),
              _chip(_playback.paused ? 'play' : 'pause', false,
                  _playback.paused ? _playback.resume : _playback.pause),
            ]),
            Slider(value: _playback.progress, onChanged: _playback.scrub),
          ]),
        ),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      );
}
