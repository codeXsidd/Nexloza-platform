# Android Emulator Launch Test

**Date:** 2026-12-28
**Run context:** Windows environment check recorded at `b7d04f8`; no emulator was attached.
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
- The Windows IoT kit was not present in the checkout during this check; it is now available at [LOCAL_DEVELOPMENT_SETUP.md](../LOCAL_DEVELOPMENT_SETUP.md).
- Docker Desktop daemon is not running (`//./pipe/dockerDesktopLinuxEngine` not found).

### Prior Local Artifacts (Historical, Not Re-Verified)

Pre-existing screenshots exist under untracked `test-results/android/screenshots/` (`01_app_launch.png` through `25_final_launch.png`) and `test-results/web/screenshots/`. They were **not** generated or re-verified in this session.

### Next Steps to Complete

1. Start `Pixel_8` manually from Android Studio Device Manager (or diagnose `emulator.exe -avd Pixel_8` output interactively).
2. Run the [Windows IoT kit](../LOCAL_DEVELOPMENT_SETUP.md), confirm `emulator-5554` appears as `device`, and use its `Install` action.
3. Record live launch, sign-in, project-list, and sanitized log evidence. The Windows execution remains unverified.
