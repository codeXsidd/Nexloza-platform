# Android Emulator Launch Test

**Date:** 2026-12-28
**Branch:** `main` (`b7d04f8`)
**Expected Package ID:** `com.nexloza.nexloza` (confirmed in [app/android/app/build.gradle.kts](../../app/android/app/build.gradle.kts))

## Status: BLOCKED / NOT LAUNCHED THIS SESSION

### Checks Executed

| Check | Result |
| --- | --- |
| `adb devices -l` on PATH | Failed — `adb` is not on system `PATH` |
| `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe devices -l` | Exit 0 — `List of devices attached` (empty) |
| `flutter doctor -v` | No issues found (Android SDK 37.0.0, build-tools 37.0.0, Java 25 bundled) |
| `flutter emulators` | 1 AVD available: `Pixel_8` (Google Pixel 8, Android) |
| `flutter emulators --launch Pixel_8` | Exit 0, no output |
| Post-launch `adb.exe devices -l` | Empty — no device attached |
| Running emulator processes (`qemu*`, `emulator*`) | None running (only `adb.exe` PID 22892) |
| Prebuilt APK in `app/build/app/outputs/` | None present |

### Blocker

- `Pixel_8` did not stay running / attach to `adb` when invoked non-interactively via `flutter emulators --launch Pixel_8`.
- `scripts/iot/Test-Iot.ps1` is not present on local `main` (it exists on `origin/main` and `origin/codex/continuation-baseline`).
- Docker Desktop daemon is not running (`//./pipe/dockerDesktopLinuxEngine` not found).

### Prior Local Artifacts (Historical, Not Re-Verified)

Pre-existing screenshots exist under untracked `test-results/android/screenshots/` (`01_app_launch.png` through `25_final_launch.png`) and `test-results/web/screenshots/`. They were **not** generated or re-verified in this session.

### Next Steps to Complete

1. Start `Pixel_8` manually from Android Studio Device Manager (or diagnose `emulator.exe -avd Pixel_8` output interactively).
2. Confirm `emulator-5554` appears in `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe devices -l`.
3. Build and install debug APK (`flutter build apk --debug`, verify `com.nexloza.nexloza`).
4. Capture live launch, auth, project, device, dashboard, telemetry, automation, analytics, settings, and logcat evidence.
