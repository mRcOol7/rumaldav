# Rumal Daav (રૂમાલ દાવ)

Offline-first 1v1 playground handkerchief chase duel built with **Godot 4** and **GDScript**.  
Master specification: [Rumal_Daav_SDLC_Roadmap.md](Rumal_Daav_SDLC_Roadmap.md) (Draft 1.2).

Current milestone: **Phase 1 — Grey-Box Playable Prototype (RD-01 to RD-03 implemented; stopped at RD-04 for human playtesting).**

## Run on Windows

1. Open Godot 4.8 (installed via `winget` in `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*`).
2. Click **Import**, select `c:\Projects\rumaldav\project.godot`, then press **F5** (or **Play**).

Or run directly from PowerShell:
```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe" --path "c:\Projects\rumaldav"
```

## Run Headless Automated Tests

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path "c:\Projects\rumaldav" --script tests/test_runner.gd
```

Latest verified result: **65+ passed, 0 failed** (`verify_pack`: 14/14, `verify_phase5`: 9, `verify_phase4`: 7, `verify_chatgpt_v2`: 25, `verify_practice`: 8, `test_runner`: 16).

## Controls

| Action | Desktop | Mobile (Landscape) |
|---|---|---|
| Move | `WASD` or Arrow Keys | Bottom-left virtual thumb joystick |
| Grab Rumal | `Space`, `E`, or `Enter` | Bottom-right blue `GRAB` button |
| Fake Grab (visual) | `F` or `Shift` | — |
| Pause / Resume | `P` or `Esc` | Top-right `II` button |
| Debug Overlay | `F3` | Toggle inside Pause menu |

## Core Gameplay Rules (v1 Prototype)

- Field: `100 × 56` world units (`1000 × 560` canvas pixels at `10 px/unit`).
- Home lines: Left `x = 10`, Right `x = 90`. Sides alternate each round; participant colours stay fixed (**Aarav / Blue = Human**, **Kavya / Gold = Bot**).
- Free speed `22 u/s`, carrier speed `19 u/s`, grab radius `4.0 u` (inclusive), tag radius `3.0 u` (inclusive).
- Pickup grace: `0.30 s` (`18` ticks at 60 Hz). Miss cooldown: `0.35 s` (`21` ticks).
- Round duration: `15 s` (`900` active ticks) after a `3 s` countdown.
- Match: First to `3` points, max `7` rounds (equal score at cap = Draw).

## Android Testing Prerequisites

- JDK 17 (`JAVA_HOME`) — detected.
- Android SDK (`ANDROID_HOME`) with `adb` and `platform-tools` — detected.
- Godot 4.8 **Export Templates** (not yet installed) — install inside Godot via **Editor → Manage Export Templates**.
- Configure Android export preset (**Project → Export → Add → Android**), enable USB Debugging on your phone, and deploy with one-click deploy or `adb install`.

## Documentation

- [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) — Ticket-by-ticket tracker (`RD-01` to `RD-10`).
- [CHANGELOG.md](CHANGELOG.md) — Prototype change log.
- [TEST_CASES.md](TEST_CASES.md) — Verification matrix (`T01`–`T14`).
- [ASSET_REQUIREMENTS.md](ASSET_REQUIREMENTS.md) — Future illustrated 2.5D art & audio spec (deferred until after RD-04).
