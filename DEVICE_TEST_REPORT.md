# Device Test Report — Rumal Daav v1.0.0 (Debug)

## Phase 6.1 - 19 December 2026

Physical Motorola One Fusion+ on Android 11. These checks supersede earlier pending rows only where explicitly tested. [Performance and methods](DEVICE_PERFORMANCE_REPORT.md).

| Check | Status | Evidence |
|---|---|---|
| Cold and hot startup | PASS | Cold 1262 ms on final installation. Hot 171 and 198 ms on earlier Phase 6.1 build. |
| Warm startup | UNVERIFIED | Forced task recreation ended the process and did not return a WARM measurement. Normal cold launch succeeded afterwards. |
| Crash and ANR | WARNING | No matching fatal exception, script error or ANR in sampled final logcat. Exit history included SIGNALED and USER REQUESTED during lifecycle testing. No claim of crash-free extended use. |
| Display and touch | PASS | Inspected actual 2340x1080 launch, splash, profile, navigation and Settings controls. Joystick swipe moved player. Android instrumentation injected two simultaneous pointers and completed Grab with Auto off. |
| Left-handed and Gujarati | PASS | Switched language and controls, inspected Gujarati title and Play, joystick on right and Grab/Fake on left. Restored previous selection. |
| Android navigation | PASS | Back returned from practice and Settings. Background and foreground tested with Home and relaunch. |
| Lock and resume | PASS | Dozing, keyguard shown, then keyguard cleared and game focused in same process 29715. Confirmed Home screenshot and restarted audio stream. |
| Interruptions | WARNING | Notification shade expanded and collapsed, game regained focus. Real incoming call UNVERIFIED. |
| Sound | PASS | Master icon showed OFF, channel switches changed saved values, automated bus checks passed. OpenSL ES stream started in foreground. Subjective loudness and real call audio focus UNVERIFIED. Restored pre-switch-test state with both channels enabled and master muted. |
| Local data | PASS | Profile, settings, history and statistics matched before and after in-place final update. Kept the player's package installed. |
| Rematches | PASS | Separate test package completed 20 accelerated matches on device. Normal-speed test was interrupted. Both temporary test packages removed. |

Local screenshots under builds/audit include final/boot2.png, final/boot6.png, finalhome.png, muted.png, settingsfinal.png, phone/gu.png, phone/left.png, rd61both.png and rd61after.png. RD-04 is pending explicit human approval.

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


## Phase 7.0 update

Offline 1v1 is implemented. Version 1.1.0 (2) uses Gradle, target/compile 36, min 24, ARM64, INTERNET and optional camera hardware. Prior device and alignment findings cover their original builds only. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
