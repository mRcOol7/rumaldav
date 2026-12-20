# Rumal Daav (રૂમાલ દાવ)

Offline-first 1v1 playground handkerchief chase duel built with **Godot 4.8** (`gl_compatibility` renderer), **GDScript**, and local JSON persistence.  
Master specification: [Rumal_Daav_SDLC_Roadmap.md](Rumal_Daav_SDLC_Roadmap.md) (Draft 1.2).

**Current milestone:** **Phase 7.1 — Offline Group Multiplayer (2v2–5v5, default 3v3) implemented & headless-verified.**  
- **Android APK:** `builds/android/RumalDaav-v1.2.0-debug.apk` (`100.52 MB`, `versionCode=3`, `versionName="1.2.0"`) installed via `adb install -r` on `motorola one fusion+` (`ZF62273TCG`).  
- **PASS** for Phase 7.1 group multiplayer tests (**58/58**), network benchmark (**164 B frame, ~20.3 Hz, 100% score parity at 20–200 ms / 1–10% loss**), and core regressions (`test_runner.gd` 16/16, `verify_phase4.gd` 7/7, `verify_phase5.gd` 9/9, `verify_chatgpt_v2.gd` 25/25, `verify_practice.gd` 13/13).  
- **Pending:** Physical 4–10 phone Wi-Fi/hotspot playtest, **RD-04** human approval, and production signing/Play Console release checks.  
- **Group Docs:** [Architecture](GROUP_MULTIPLAYER_ARCHITECTURE.md) • [Protocol](GROUP_MULTIPLAYER_PROTOCOL.md) • [Test Report](GROUP_MULTIPLAYER_TEST_REPORT.md) • [User Guide](GROUP_MULTIPLAYER_USER_GUIDE.md) • [Network Benchmark](NETWORK_PERFORMANCE_REPORT.md) • [Missing Assets](PHASE7_1_MISSING_ASSETS.md).

## Features

- **Core 1v1 Duel (`phase2_tuned`):** Deterministic 60 Hz simulation (`RD-01`–`RD-03`, `RD-05`), adaptive `BotFSM` (Easy / Medium / Hard) with delayed opponent observations, and deterministic JSON replay verification.
- **Unified Character & Arena Art:** Single **ChatGPT v2** `AnimatedSprite2D` system (`96` frames across `10` clips for **Aarav** and **Kavya**, automatic CPU swap when selecting Kavya), **6 arenas** (`School Playground`, `Village Courtyard`, `Housing Society`, `Beach Shore`, `Monsoon Rain`, `Night Stadium`), and `27` `rumal_art` `AtlasTexture` props, effects, and UI icons.
- **Complete Navigation & Local Data (Phase 4):** Splash → Home → Mode Select → Character Select → Arena Select → Difficulty Select → Profile → Statistics & History (last 50 matches, Practice excluded) → Settings → Result screen. Versioned atomic JSON persistence (`profile.json`, `settings.json`, `statistics.json`, `match_history.json`) with `.bak` backup recovery and separate dev-only `PlaytestStats`.
- **Audio, Haptics & Gujarati (Phase 5):** `Master` / `Music` / `SFX` buses, persistent `AudioManager` (`playground_bgm.ogg` loop + 7 SFX cues + pause ducking), vibration feedback, and **English / Gujarati** localization with **Noto Sans Gujarati Bold & Regular**.
- **Practice Mode:** 5 exercises (`MOVE`, `GRAB`, `RETURN HOME`, `CATCH`, `FAKE GRAB`) with instant retry (`R`) and optional Practice-only auto-pickup (default **OFF**).
- **Privacy & Offline-First:** Zero accounts, zero ads, zero backend APIs, and **no Internet permission** (`android.permission.VIBRATE` only).

## Run on Windows

1. Open Godot 4.8 (installed via `winget` in `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*`).
2. Click **Import**, select `c:\Projects\rumaldav\project.godot`, then press **F5** (or **Play**).

Or launch directly from PowerShell:
```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe" --path "c:\Projects\rumaldav"
```

## Run Automated Tests

```powershell
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path "c:\Projects\rumaldav" --script tests/test_runner.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_phase4.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_phase5.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_chatgpt_v2.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_practice.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_assets.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_rumal_art.gd
& $godot --headless --path "c:\Projects\rumaldav" --script tests/verify_mobile.gd
& $godot --headless --path "c:\Projects\rumaldav" --script verify_pack.gd
```

Latest recorded Phase 6.1 results (see [TEST_CASES.md](TEST_CASES.md)):
- `test_runner`: `16` passed • `verify_assets`: `23` passed • `verify_chatgpt_v2`: `25` passed
- `verify_phase4`: `7` passed • `verify_phase5`: `9` passed • `verify_practice`: `13` passed
- `verify_rumal_art`: `37` passed • `verify_pack`: `14/14` loaded • `verify_mobile`: `14` passed
- Rendered desktop layout suite: `tests/verify_layout.gd` (7 resolutions, 6 arenas, both control layouts) — **PASS**.

## Controls

| Action | Desktop | Mobile (Landscape) |
|---|---|---|
| Move | `WASD` or Arrow Keys | Virtual thumb joystick (mirrored in Left-Handed mode) |
| Grab Rumal | `Space`, `E`, or `Enter` | Blue `GRAB` button (held touch requests one grab at pickup range) |
| Fake Grab (visual only) | `F` or `Shift` | Purple `FAKE` button above-left of `GRAB` |
| Retry Exercise (Practice) | `R` | `RETRY (R)` button |
| Pause / Back | `P` or `Esc` | Top-right `II` button / Android system back |
| Debug Overlay (debug builds) | `F3` | Toggle inside Pause menu |

## Core Gameplay Rules (`phase2_tuned` Active; `baseline_v1` Preserved)

- **Field:** `100 × 56` world units (`1000 × 560` canvas pixels at `10 px/unit`).
- **Home lines:** Left `x = 10`, Right `x = 90`. Sides alternate each round; team identity follows the selected character (**Aarav = Blue**, **Kavya = Gold**).
- **Physics:** Free speed `22.0 u/s`, carrier speed `18.8 u/s` (`baseline_v1`: `22.0 / 19.0`), smooth accel (`190`), decel (`260`), turn snap (`280`), zero stop drift.
- **Radii & timing:** Grab radius `4.0 u` (inclusive), tag radius `3.2 u` (inclusive; `baseline_v1`: `3.0 u`), pickup grace `14` ticks (`0.23 s`; `baseline_v1`: `18` ticks / `0.30 s`), miss cooldown `21` ticks (`0.35 s`).
- **Rounds & match:** Round 1 countdown `3.0 s`, subsequent rounds `1.5 s`, round result display `1.0 s`, `15 s` (`900` active ticks) per round. First to `3` points, max `7` rounds (equal score at cap = Draw).

## Android Build & Environment

- **Installed toolchain:** Godot `4.8-stable` + official `4.8.stable` export templates, JDK 17 (`JAVA_HOME`), Android SDK (`ANDROID_HOME`, `build-tools/36.1.0`, `platforms/android-36`, `adb`).
- **Preset & template:** Use `export_presets.cfg` locally (gitignored) or copy [export_presets.example.cfg](export_presets.example.cfg).
- **Debug APK:** `builds/android/RumalDaav-v1.0.0-debug.apk` (`com.rumaldav.game`, version `1.0.0` / code `1`, `arm64-v8a`, Min SDK `24`, Target SDK `36`, landscape immersive, `android.permission.VIBRATE` only).
- **Export command:**
  ```powershell
  & "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path "c:\Projects\rumaldav" --export-debug "Android Debug" "builds/android/RumalDaav-v1.0.0-debug.apk"
  ```
- **Install via ADB:**
  ```powershell
  adb install -r "c:\Projects\rumaldav\builds\android\RumalDaav-v1.0.0-debug.apk"
  ```

## Git Status & Checkpoints

- Branch: `master` (clean working tree, up to date with `origin/master`).
- Latest checkpoint tag: **`phase-7-start-checkpoint`** (`94da6f6`).
- Previous checkpoints: `phase-2-checkpoint`, `phase-3-checkpoint`, `pre-chatgpt-v2-checkpoint`, `phase-3.2-start-checkpoint`, `pre-unified-chatgpt-v2-checkpoint`, `phase-3.3-start-checkpoint`, `phase-4-start-checkpoint`, `phase-5-start-checkpoint`, `phase-6-start-checkpoint`, `phase-6.1-start-checkpoint`.

## Documentation & Reports

- **Core docs:** [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) • [CHANGELOG.md](CHANGELOG.md) • [TEST_CASES.md](TEST_CASES.md) • [ASSET_REQUIREMENTS.md](ASSET_REQUIREMENTS.md)
- **Balance & AI:** [GAMEPLAY_BALANCE_REPORT.md](GAMEPLAY_BALANCE_REPORT.md) • [STRATEGY_BENCHMARK_REPORT.md](STRATEGY_BENCHMARK_REPORT.md)
- **Android & release readiness:** [ANDROID_BUILD_REPORT.md](ANDROID_BUILD_REPORT.md) • [DEVICE_TEST_REPORT.md](DEVICE_TEST_REPORT.md) • [DEVICE_PERFORMANCE_REPORT.md](DEVICE_PERFORMANCE_REPORT.md) • [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md) • [AAB_READINESS_REPORT.md](AAB_READINESS_REPORT.md) • [ANDROID_16KB_COMPATIBILITY_REPORT.md](ANDROID_16KB_COMPATIBILITY_REPORT.md) • [GOOGLE_PLAY_COMPLIANCE_REPORT.md](GOOGLE_PLAY_COMPLIANCE_REPORT.md) • [PRIVACY_AND_DATA_SAFETY_REPORT.md](PRIVACY_AND_DATA_SAFETY_REPORT.md)
- **Asset notes:** [CHATGPT_MISSING_ASSETS.md](CHATGPT_MISSING_ASSETS.md) • [PHASE4_MISSING_ASSETS.md](PHASE4_MISSING_ASSETS.md) • [ASSET_GENERATION_PROMPTS.md](ASSET_GENERATION_PROMPTS.md)


## Phase 7.0 update

Offline 1v1 is implemented. Local Multiplayer now opens Wi-Fi and hotspot rooms with optional PIN, QR, ready lobby, host scoring, reconnection and separate match records. Group and online play remain out of scope. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
