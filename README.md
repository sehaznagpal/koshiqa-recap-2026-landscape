# Koshiqa Recap 2026

Flutter prototype of the year-end recap story: scenes 1 and 2 so far.

- Feature module: `lib/recap`, `assets/recap`, `test/recap`.
- Sandbox with a debug panel (bug icon): `flutter run`.
- Every push to `main` builds the web version on Vercel (`vercel.json`).
- **Request to engineering:** an audio package (the sandbox uses `audioplayers`,
  see `lib/sandbox/sandbox_key_sound.dart`) registered as `RecapKeySound`, so
  the console keys play `assets/recap/recap_key_click.wav`. Without it the
  feature uses the system click, which is silent on iOS and has one volume.
- Fonts Jersey 10 and Space Grotesk (google_fonts) need engineering approval.
