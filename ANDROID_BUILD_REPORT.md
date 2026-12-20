# Android Build Report — Rumal Daav v1.0.0 (Debug)

## Phase 6.1 - 19 December 2026

**PASS** - This section supersedes older artifact sizes. Debug APK builds/android/RumalDaav-v1.0.0-debug.apk is 58,896,381 bytes. SHA-256 e191f37186f744d47c07680cac6e785d2ea1fe39ee3ab59ed3f97fa6b837ccf2. Signature v2/v3 verified. Target and compile SDK 36, minimum 24, ARM64, VIBRATE only. adb install -r returned Success. The four player JSON hashes matched across installation.

**PASS** - [Unsigned AAB](AAB_READINESS_REPORT.md) 57,025,543 bytes. [Static alignment](ANDROID_16KB_COMPATIBILITY_REPORT.md) passed for debug, release libraries, universal APK and 87 default APKs. **FAIL** for production signing readiness, intentionally deferred. **UNVERIFIED** for 16 KB execution. No store upload.

**Date:** 19 December 2026  
**Output APK:** `builds/android/RumalDaav-v1.0.0-debug.apk`  
**Status:** **BUILT, SIGNED, ALIGNED, VERIFIED & INSTALLED** on physical device `ZF62273TCG`.

---

## 1. APK Metadata (Verified via `aapt dump badging`)

| Field | Value |
|---|---|
| Package Name | `com.rumaldav.game` |
| Application Label | `Rumal Daav` |
| Version Name / Code | `1.0.0` / `1` |
| APK Size | **60.22 MB** (`63,141,378` bytes) |
| Min Android SDK | `24` (Android 7.0 Nougat+) |
| Target / Compile SDK | `36` (Android 16) |
| Orientation | **Landscape** (`window/handheld/orientation=0`, immersive mode) |
| Architecture | **`arm64-v8a`** |
| Renderer | **`gl_compatibility`** (broad Android GPU compatibility) |
| Texture Compression | `import_etc2_astc=true` |
| Requested Permissions | **`android.permission.VIBRATE`** *(no Internet permission)* |
| Signing | Debug keystore (`apksigner` verified; no production signing key created) |

---

## 2. Environment Configured

- **Godot Engine:** `4.8-stable` + official `4.8.stable` export templates (`android_debug.apk`, `android_release.apk`).
- **JDK:** Eclipse Adoptium `jdk-17.0.21.1` (`JAVA_HOME`).
- **Android SDK:** `C:\Users\viral\AppData\Local\Android\Sdk` (`build-tools/36.1.0`, `platforms/android-36`, `platform-tools/adb`).
- **Duplicate UID warning fixed:** Added `references/.gdignore` so `references/` (`20.10 MB`) is ignored during import and excluded from APK export.


## Phase 7.0 update

Offline 1v1 is implemented. Version 1.1.0 (2) uses Gradle, target/compile 36, min 24, ARM64, INTERNET and optional camera hardware. Prior device and alignment findings cover their original builds only. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
