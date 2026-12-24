/// The clicks a console button makes. The host app plays them; the O button's
/// are a little deeper.
enum RecapButtonSound { press, release, pressO, releaseO, tick }

typedef RecapButtonSoundCallback = void Function(RecapButtonSound sound);
