# Koshiqa Recap 2026

Flutter prototype of the year-end recap story: scenes 1 and 2 so far.

- Feature module: `lib/recap`, `assets/recap`, `test/recap`.
- Sandbox with a debug panel (bug icon): `flutter run`.
- Every push to `main` builds the web version on Vercel (`vercel.json`).
- **Request to engineering:** an audio package (the sandbox uses `audioplayers`,
  see `lib/sandbox/sandbox_key_sound.dart`) passed as `onButtonSound`, so
  the console buttons click (`assets/recap/recap_press*.wav`, `recap_release*.wav`).
  Without it the module is silent.
- **Needs the team's approval:** `flutter_soloud`, for weather, footsteps and
  effects (`lib/sandbox/sandbox_audio_engine.dart`, passed as `sound`). It is
  the only file that imports it; web also needs the two scripts in
  `web/index.html`. Sources and licences: `SOUND_CREDITS.md`. Without it the
  module is silent.
- Fonts Jersey 10 and Space Grotesk (google_fonts) need engineering approval.
