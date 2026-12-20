# Rumal Daav - Phase 6.1 Play audit

19 December 2026 - Checkpoint `phase-6.1-start-checkpoint` at `dbca02e` - **WARNING - release pending**. RD-04 requires explicit human approval. No Play upload or production key creation took place.

PASS means the named check succeeded within its stated scope. FAIL means a tested requirement failed. WARNING identifies incomplete readiness or limited coverage. UNVERIFIED means the evidence is insufficient.

| Requirement | Status | Evidence and scope |
|---|---|---|
| Target SDK | PASS | Final APK reports 36. [Google Play's phone policy](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) requires API 36 or higher for new apps and updates from 31 August 2026. |
| Compile SDK | PASS | APK metadata and Godot Gradle template both specify 36. The Play submission rule applies to target SDK. No SDK upgrade needed. |
| Minimum SDK | WARNING | 24, ARM64 and OpenGL ES 3 required. Android 11/API 30 ran successfully. API 24 hardware remains unverified. |
| [64-bit](https://developer.android.com/google/play/requirements/64-bit) | PASS | Only arm64-v8a shipped. No armv7 or x86 coverage claimed. |
| Package and version | PASS | com.rumaldav.game, code 1, name 1.0.0, game category. Play Console name availability and unused version code UNVERIFIED. Increment before a subsequent published update. |
| Manifest | PASS | AAPT shows landscape launcher alias, game activity, backup disabled, private providers and only VIBRATE. The exported AndroidX profile installer receiver requires privileged DUMP. Debug APK is intentionally debuggable. |
| Edge-to-edge and immersive | PASS | Android 11 Motorola captures at 2340x1080. Full-width scenery, expanded logical viewport, safe UI insets. |
| Android 15/16 behavior | UNVERIFIED | Recheck cutouts, gestures, predictive Back and [Android 16 edge-to-edge enforcement](https://developer.android.com/about/versions/16/behavior-changes-16) on those versions. |
| Back | PASS | Android Back returned from practice and settings to Home. Game handles Back explicitly before exiting at root. |
| [Adaptive launcher icon](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) | WARNING | AAPT parsed adaptive-icon foreground and background in res/mipmap-anydpi-v26/icon.xml. Custom masked artwork and themed icon appearance require visual sign-off. |
| Splash | WARNING | Boot now uses the logo on a warm field before the full-width illustrated splash. Android 12+ [system splash](https://developer.android.com/develop/ui/views/launch/splash-screen) remains unverified. |
| Native code | PASS | Static checks for the actual debug APK are in [the 16 KB report](ANDROID_16KB_COMPATIBILITY_REPORT.md). Runtime with 16 KB pages remains UNVERIFIED. |
| AAB and Gradle | PASS | Unsigned AAB and generated APKs validated. See [bundle report](AAB_READINESS_REPORT.md). |
| Release signing | FAIL | No production upload key or signed release verified. Debug v2/v3 signatures verified. Production signing deliberately deferred. |
| Privacy publication | WARNING | See [Data Safety recommendations](PRIVACY_AND_DATA_SAFETY_REPORT.md). No submission performed. |

## Package size and assets

**PASS** - The checkpoint APK measured 80,529,534 bytes, above the earlier build report. The final mobile debug APK measures 58,896,381 bytes. Removing generated captures, debug preview and unused environment sources saved a net 21,633,153 bytes (26.9%) after the UI changes. The baseline contained 147 paths under builds and three sprite preview entries. The final archive has zero matching entries and no tests, references or tools. A tracked builds/.gdignore prevents future captures entering Godot imports. Export exclusions are reproduced in export_presets.example.cfg.

**PASS** - SHA-256 grouping found no byte-identical imported textures or audio streams. The archive contains seven distinct effects and one music track. All six 1672x941 arena PNGs and the 1254x1254 atlas sheets retain original resolution. No art or sound was downsampled. The only live character animation loader uses ChatGPT v2.

**WARNING** - Legacy chatgpt_run imports, rumal_raw and SettingsStore remain candidates for separate dependency testing. No new code uses those animation frames. Exact hash comparisons cannot detect visually similar assets. Keep legacy test fixtures until dependency coverage is confirmed.

Recheck the final signed split APKs, test Android 16 and a 16 KB runtime, publish the privacy policy and obtain human acceptance before release.


## Phase 7.0 update

Offline 1v1 is implemented. INTERNET now supports LAN play. CAMERA is requested on Scan QR only. Discovery exposes room and host names on the LAN. Peers exchange names, gameplay and scores directly and save results locally. Camera frames stay on the scanning device. Review disclosures before publishing. Earlier no-network statements apply only to the older build. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
