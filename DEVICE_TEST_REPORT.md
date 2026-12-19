# Device Test Report — Rumal Daav v1.0.0 (Debug)

**Date:** 19 December 2026  
**Connected Device:** **`motorola one fusion+`** (`ZF62273TCG`)  
**Android Version:** `11`  
**Display Resolution:** `1080 × 2340` (`19.5:9` aspect ratio)  
**Install Method:** `adb -s ZF62273TCG install -r builds/android/RumalDaav-v1.0.0-debug.apk` (**Success**, preserved app data).

---

## 1. Automated & ADB-Verified Checks (PASS)

| Check | Result | Notes |
|---|---|---|
| Headless automated test suite (65+ tests) | **PASS** | `verify_pack` 14/14, `verify_phase5` 9/9, `verify_phase4` 7/7, `verify_chatgpt_v2` 25/25, `verify_practice` 8/8, `test_runner` 16/16 |
| APK signature & alignment verification | **PASS** | `apksigner` & `aapt dump badging` verified |
| Clean install on `motorola one fusion+` | **PASS** | `Success` (no uninstall/data wipe) |
| App launch via `LAUNCHER` intent | **PASS** | Running live (`PID 12634`) |
| Startup `godot:E` logcat error check | **PASS (0 errors)** | Caught & fixed `Image.load_from_file()` bug on exported `.pck` thumbnails (`menu_shell.gd::_get_cached_thumb`); rebuilt, reinstalled & confirmed **0 errors** in `logcat`! |

---

## 2. Manual On-Device Playtest Items (Awaiting Human Interaction on `ZF62273TCG`)

Please test directly on your **`motorola one fusion+`** (already open on screen!) and confirm:
- [ ] Splash → Home transition & visual framing (`1080 × 2340` / `19.5:9` cutouts & safe areas)
- [ ] All 6 arenas selectable & smooth (School, Village, Society, Beach, Monsoon, Stadium)
- [ ] Character selection (`Aarav` & `Kavya` with CPU swap) & difficulty levels
- [ ] Left-thumb joystick responsiveness & simultaneous `GRAB` / `FAKE` multitouch
- [ ] Left-handed controls layout mirror
- [ ] Gujarati text shaping (**રૂમાલ દાવ**) & clipping check
- [ ] Music loop (`playground_bgm.ogg`), 7 SFX cues & haptic vibration feel
- [ ] Settings & match history persistence across app close/reopen
- [ ] Android back navigation, background/foreground pause/resume, screen lock/unlock
- [ ] **RD-04** human gameplay fun & balance approval
