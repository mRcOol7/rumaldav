# Android Build Report — Rumal Daav

## Phase 7.2 — v1.2.1 Debug APK (20 December 2026)

- **Output:** `builds/android/RumalDaav-v1.2.1-debug.apk` (**105,489,398 B** / **100.60 MB**)
- **Metadata:** `com.rumaldav.game`, `versionName="1.2.1"`, `versionCode=4`, `minSdk=24`, `targetSdk=36`, `arm64-v8a`
- **Alignment:** `zipalign -c -P 16 -v 4` → **Verification successful**
- **Install:** `adb -s ZF62273TCG install -r` → **Success** (in-place update, existing user data preserved)
- **Permissions:** `INTERNET` (local LAN), `VIBRATE`, `CAMERA` (QR scanner), `WRITE_EXTERNAL_STORAGE` / `READ_EXTERNAL_STORAGE` / `READ_PHONE_STATE` (Godot template defaults)

### APK Size Investigation (`v1.0.0` vs `v1.1.0` / `v1.2.0` / `v1.2.1`)
| APK | Total Size | `lib/arm64-v8a/libgodot_android.so` | `libc++_shared.so` | `assets/` (compressed) | `classes.dex` (compressed) |
|---|---:|---:|---:|---:|---:|
| `v1.0.0-debug` | **56.17 MB** (`58,896,381 B`) | **23.51 MB** (compressed) | 0.44 MB | 28.70 MB | 1.87 MB |
| `v1.1.0-debug` | **100.46 MB** (`105,339,241 B`) | **66.70 MB** (stored uncompressed) | 1.31 MB | 28.52 MB | 2.50 MB |
| `v1.2.0-debug` | **100.52 MB** (`105,402,265 B`) | **66.70 MB** (stored uncompressed) | 1.31 MB | 28.58 MB | 2.50 MB |
| `v1.2.1-debug` | **100.60 MB** (`105,489,398 B`) | **66.70 MB** (stored uncompressed) | 1.31 MB | ~28.66 MB | 2.50 MB |

**Root Cause:** **`+44.06 MB`** of the growth comes from switching to **`gradle_build/use_gradle_build=true`** in `v1.1.0+` (required for the Java ZXing `RoomScanner` plugin and Android 16 KB page-size alignment). Targeting SDK 36 stores `.so` libraries **uncompressed and 16 KB page-aligned** inside the APK (`extractNativeLibs="false"`), so the raw APK file is larger even though **game assets are unchanged (~28.6 MB)** and **no extra native libraries or duplicate packs were added**. The remaining **`+0.63 MB`** in `classes.dex` is from the ZXing QR scanner library.
*(Secondary cleanup note: `*_raw.jpg` sprite sheets (~2.4 MB) appear under `assets/.godot/imported/` and were preserved per instructions.)*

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
