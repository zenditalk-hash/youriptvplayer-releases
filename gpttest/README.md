# StreamForge

Windows-first IPTV desktop client with native libVLC playback. This project intentionally contains no browser video surface and no default FFmpeg pipeline: stream URLs are passed directly to VLC.

## Start on Windows

1. Install the Flutter Windows toolchain.
2. From this folder, run `flutter create . --platforms=windows` once to generate the standard Flutter runner files (this does not replace `lib/`).
3. Run `flutter pub get` and then `flutter run -d windows`.

`vlc_player` bundles the verified VLC Windows runtime at build time. Keep its third-party notices in your installer/release process. The first Windows build needs internet access so that runtime can be acquired.

## Build with GitHub

The included [Windows build workflow](.github/workflows/windows-build.yml) runs on Windows, generates the standard Flutter runner, resolves the native VLC runtime, runs tests, and uploads the complete release folder as `streamforge-windows-x64`. Push the project to GitHub and open the **Actions** tab to run it manually, or push to `main`.

## Architecture

```
lib/
  app/              application composition and desktop shell
  core/             theme, models, common utilities
  services/         Xtream API, M3U, encrypted profiles, logging
  player/           reusable libVLC engine + player page
  features/         authentication, live TV, movies, series, EPG, settings
```

All playback controls live behind `NativeVlcEngine`; feature UI never talks directly to VLC. This keeps a future Android/Android TV player implementation isolated.

## Release notes

- Direct source playback is the only primary path. No stream is remuxed or transcoded before VLC receives it.
- Hardware decode is passed to libVLC when enabled; users can turn it off in Playback settings.
- Playback diagnostics are stored locally, with source credentials redacted.
- The app has example content only until a profile is connected by Xtream login or M3U import.
