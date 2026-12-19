# Android Build Report — Rumal Daav v1.0.0 (Debug)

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
