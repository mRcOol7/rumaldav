# Android Testing Checklist — RD-06 Preparation

**Target:** Offline landscape Android debug APK (`com.rumaldav.game`, `version 0.2.0-phase2`).  
**Permissions:** Offline-first — **no Internet permission** (`permissions/internet=false`), vibration optional.

## Environment Check (19 Dec 2026)

| Component | Status | Notes |
|---|---|---|
| Godot Engine `4.8-stable` | Ready | Installed via `winget` |
| JDK 17 (`JAVA_HOME`) | Ready | Eclipse Adoptium `jdk-17.0.21` |
| Android SDK (`ANDROID_HOME`) | Ready | `C:\Users\viral\AppData\Local\Android\Sdk` (`adb`, `sdkmanager`, `platforms\android-37.0`, `build-tools\36.0.0`, `37.0.0`) |
| `export_presets.cfg` | Ready | Debug-only preset created (ignored by `.gitignore`) |
| Godot `4.8-stable` Export Templates | **Not installed** | `1,288.5 MB` download on GitHub Releases (`Godot_v4.8-stable_export_templates.tpz`) |
| Debug APK (`builds/rumal_daav_debug.apk`) | Pending templates | Build once templates are installed |

## Steps to Build & Install Debug APK

1. Open Godot 4.8 → **Editor → Manage Export Templates → Download and Install** (select `4.8-stable`).
2. Verify orientation in `project.godot`: `window/handheld/orientation=0` (**Landscape**).
3. Build the debug APK:
   ```powershell
   New-Item -ItemType Directory -Force -Path "c:\Projects\rumaldav\builds"
   & "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path "c:\Projects\rumaldav" --export-debug "Android Debug" "builds/rumal_daav_debug.apk"
   ```
4. Connect your Android phone with **USB Debugging** enabled, then install:
   ```powershell
   adb devices
   adb install -r "c:\Projects\rumaldav\builds\rumal_daav_debug.apk"
   ```

## On-Device Verification (T08 & T12)

- [ ] App launches in **landscape** in Airplane Mode (offline).
- [ ] Left thumb steers continuously with the translucent white joystick while right thumb taps the blue `GRAB` button (**multitouch — no dropped or stolen touches**).
- [ ] Thumbs do not obscure either the blue or gold home line.
- [ ] Pressing Home / switching apps / receiving a call pauses the match immediately and clears held inputs.
- [ ] Returning resumes behind a `2`-second countdown with no stuck movement.
- [ ] Scoreboard pill (`YOU | 0:15 | CPU`), pause button (`II`), and red bandana rumal stay crisp on both standard and notch/cutout screens.


## Phase 7.0 update

Offline 1v1 is implemented. Version 1.1.0 (2) uses Gradle, target/compile 36, min 24, ARM64, INTERNET and optional camera hardware. Prior device and alignment findings cover their original builds only. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
