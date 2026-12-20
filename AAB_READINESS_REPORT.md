# Android App Bundle readiness - Phase 6.1

19 December 2026 - **PASS** for local unsigned export and bundletool validation. **FAIL** for production signing readiness. No production key, Play Console change or upload.

| Check | Status | Evidence |
|---|---|---|
| Matching templates | PASS | Initially only debug and release APK templates were installed. Verified the cached Godot 4.8 stable TPZ against the [official release](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable) and installed its android_source.zip. |
| Gradle | PASS | The wrapper used 8.14.5, AGP 8.13.2 and JDK 17.0.21.1. This satisfies the [AGP 8.13 compatibility table](https://developer.android.com/build/releases/agp-8-13-0-release-notes). The first download timed out. The recovered Gradle ZIP matched the official SHA-256 6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854. |
| SDK | PASS | Compile and target 36, min 24. Main template specifies Build Tools 36.1.0. Gradle also installed 35.0.0 side by side for the build. No target, engine or game library upgrade. |
| Export preset | PASS | Android Bundle uses Gradle and format 1, ARM64 only, package/signed=false. Local export_presets.cfg is ignored. The reproducible export_presets.example.cfg contains both presets without keys. |
| Bundle | PASS | builds/android/RumalDaav-v1.0.0-release.aab, 57,025,543 bytes. SHA-256 feb01001814d43d3c0391174f0ede6e4eabb3e05c9d7b998e60f26d7261e52fa. Google bundletool 1.18.3 validate returned 0. Base module, classes.dex and assetPackInstallTime present. |
| Manifest | PASS | com.rumaldav.game, version 1 / 1.0.0, VIBRATE only, allowBackup=false, extractNativeLibs=false, no debuggable=true. |
| Generated APKs | PASS | Universal APK and 87 default APKs including asset slices and split variants passed ZIP checks. Every extracted library passed the [ELF checks](ANDROID_16KB_COMPATIBILITY_REPORT.md). |
| Release signing | FAIL | jarsigner reported "jar is unsigned." The test APKs from bundletool used the existing debug key only. Configure an authorized upload key and [Play App Signing](https://developer.android.com/studio/publish/app-signing) separately when approved. |
| Play delivery | UNVERIFIED | No internal track, store processing or signed delivery tests. Device testing used the normal debug APK. |

## Reproduction

Use the matching [Godot Android Gradle template](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). On a fresh checkout, copy the example preset file to export_presets.cfg if one does not already exist. Install the Android build template once and ensure builds/android exists. Godot's --install-android-build-template flag can be added on the first export. Keep local credentials outside version control.

```powershell
godot --headless --export-release "Android Bundle"
$aab = "builds/android/RumalDaav-v1.0.0-release.aab"
java -jar bundletool.jar validate --bundle=$aab
java -jar bundletool.jar dump config --bundle=$aab
java -jar bundletool.jar dump manifest --bundle=$aab --module=base
jarsigner -verify $aab
```

Generate local test APKs with [bundletool build-apks](https://developer.android.com/tools/bundletool) using the test keystore, once with --mode=universal and once with default splits. Never substitute that key for production signing.

**WARNING** - The initial Gradle log reported SDK XML version skew, manifest replacement warnings and inability to strip the two supplied binaries. Godot logged an EditorSettings shutdown_adb_on_exit error after reporting Build complete. Both validation and APK generation succeeded independently. Keep the warnings in the release checklist. No new NDK is needed merely to inspect these prebuilt libraries.


## Phase 7.0 update

Offline 1v1 is implemented. Version 1.1.0 (2) uses Gradle, target/compile 36, min 24, ARM64, INTERNET and optional camera hardware. Prior device and alignment findings cover their original builds only. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
