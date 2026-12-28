# NexIoza — Release Build Report

**Date:** 2026-12-28
**App Name:** `NexIoza`
**Package ID:** `com.nexloza.nexloza`
**Version (`app/pubspec.yaml`):** `0.2.0+2`
**Branch:** `main` (`b7d04f8`)
**Flutter / Dart:** `3.47.5` stable / `3.13.4` stable

## Build Summary

| Artifact | Command | Result | Notes |
| --- | --- | --- | --- |
| Web Release | `flutter build web --release` | **PASSED** (exit `0`, 76.3s) | Built `app/build/web` (Wasm dry-run warnings on `flutter_secure_storage_web` & `flutter_tts_web`) |
| Android Debug APK | `flutter build apk --debug` | **PASSED** (exit `0`, 214.5s) | `app/build/app/outputs/flutter-apk/app-debug.apk` — **174,107,575 bytes (166.04 MB)** — SHA-256 `E3520E764F44286F58A3E83BB55086C2281EFA228FFF007A724338ECB79C86EB` |
| Android Release APK | `flutter build apk --release` | **BLOCKED** (exit `1`, 1m 36s) | Blocked by Windows Application Control / Smart App Control policy preventing `gen_snapshot.EXE` execution |
| Android Release AAB | `flutter build appbundle --release` | **BLOCKED** (exit `1`, 97.2s) | Same Windows Application Control / Smart App Control block on `gen_snapshot.EXE` |

## Exact Release Build Blocker

Both `android_aot_release_android-arm` and `android_aot_release_android-arm64` failed during `:app:compileFlutterBuildRelease`:

```
ProcessException: An Application Control policy has blocked this file (at ../../runtime/bin/process_win.cc:579)
Command: C:\src\flutter\bin\cache\artifacts\engine\android-arm-release\windows-x64\gen_snapshot.EXE
Command: C:\src\flutter\bin\cache\artifacts\engine\android-arm64-release\windows-x64\gen_snapshot.EXE
```

## Signing Status

- `app/android/key.properties`: **Does not exist**
- Release keystore (`*.jks` / `*.keystore`): **None present**
- `.gitignore` rules verified for `*.jks`, `**/android/key.properties`, and `**/android/**/*.keystore`.
- Even once `gen_snapshot.EXE` is allowed, `build.gradle.kts` falls back to **debug signing** until a production keystore and `app/android/key.properties` are configured.

## Runtime & Environment Status

- **Emulator installation / release runtime test:** **BLOCKED** — `adb devices -l` is empty (`Pixel_8` did not attach).
- **Docker / live NanoMQ & Supabase E2E:** **BLOCKED** — Docker Desktop daemon not running.

## Action Required by User

1. Allow `C:\src\flutter\bin\cache\artifacts\engine\android-*-release\windows-x64\gen_snapshot.EXE` in Windows Security / Smart App Control (or build the release APK/AAB in GitHub Actions / Linux CI).
2. Generate a production upload keystore and configure `app/android/key.properties` (excluded from Git):
   ```powershell
   keytool -genkey -v -keystore $env:USERPROFILE\nexloza-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Re-run `flutter build apk --release` and `flutter build appbundle --release`, then verify signatures with `apksigner` / `jarsigner` and install on `emulator-5554`.
