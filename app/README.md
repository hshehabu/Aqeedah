# Aqeedah — mobile app

Seven kitabs of aqeedah taught by Sheikh Muhammed Zain (Amharic explanation), 107 lessons,
each opening its kitab at the page where the lesson starts. Android + iOS, Flutter.
Adapted from the Riyad us-Saliheen app; same design and structure.

## Run

```sh
flutter pub get
flutter run
flutter build apk --release --target-platform android-arm64,android-arm --obfuscate --split-debug-info=build/app/outputs/symbols
```

## Content

- `assets/data/lessons.json` and `assets/kitab/*.pdf` come from `node ../tools/build-app-data.js`.
  Edit `../data/start_pages.json` (PDF pages, from 1) and run it again.
- Audio is streamed from `AudioConfig.baseUrl` (folder `aqeedah/` of the R2 bucket, behind the
  same Worker as the Riyad app). `../tools/serve-audio.js` serves it locally for testing.
- A lesson's id is `kitab * 1000 + number`; downloads and progress are stored by id, so never
  renumber a kitab once the app is in use. Add new kitabs at the end.
- Kitabs stay right-to-left; page numbers shown are the printed ones (`pageOffset`).

## Signing

`android/key.properties` (not in git) points to the keystore outside the repo.
