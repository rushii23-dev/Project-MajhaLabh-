# MajhaLabh — run it

You have the full app source. You just need Flutter installed and the native
(android/ios) folders generated once.

## What's here
```
Mini Project/
├─ pubspec.yaml            app config + assets
├─ analysis_options.yaml   lint rules
├─ content/               the "brain" — questions + schemes (bundled as assets)
│   ├─ questions.json
│   ├─ schemes.json
│   └─ README.md          matching logic + verification checklist
└─ lib/                   the app
    ├─ main.dart          entry + content loader
    ├─ app_state.dart     language, answers, eligibility engine
    ├─ theme.dart         colours + type roles
    ├─ models.dart        Question / Scheme
    ├─ widgets.dart       PillButton, language toggle
    └─ screens/
        ├─ language_screen.dart
        ├─ onboarding_screen.dart
        ├─ reveal_screen.dart
        ├─ schemes_screen.dart
        └─ detail_screen.dart
```

## 1. Install Flutter
https://docs.flutter.dev/get-started/install/windows — then run `flutter doctor`
until Android toolchain is green (Android Studio + an emulator or a USB phone).

## 2. Generate the native folders (one time)
From **inside this folder**:

```bash
flutter create . --project-name majhalabh --org in.majhalabh --platforms=android,ios
```

This adds the `android/` and `ios/` folders.
⚠️ If it overwrites `lib/main.dart` or `pubspec.yaml` with a starter counter app,
just restore those two files to the MajhaLabh versions (keep the ones described above).

## 3. Run it
```bash
flutter pub get
flutter run
```

Pick a language → answer the 7 questions → see your benefits reveal → tap a scheme.
Use the EN | मर toggle in the top bar to switch language live.

## 4. Polish later (not needed to run)
- **Fonts:** drop `Fraunces` (serif) + `Mukta` (Marathi) .ttf files into a `fonts/`
  folder, uncomment the fonts block in `pubspec.yaml`, and set `fontFamily`
  in `theme.dart`. That gives you the exact look of the design mockup.
- **Open official links:** add the `url_launcher` package and wire it into the
  `TODO` in `screens/detail_screen.dart`.
- **Share screen:** add a WhatsApp share button (the `share_plus` package).
- **Before public launch:** read `content/README.md` — verify each scheme, keep the
  app clearly independent of government, and collect answers with consent.

## Add more schemes
Append objects to `content/schemes.json` using the same shape. No code changes needed.
