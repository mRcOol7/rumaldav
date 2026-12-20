# Privacy and Data Safety - Phase 6.1

19 December 2026 - Static review of the game sources, exported APK metadata and local device files. These recommendations cover the offline build only.

| Check | Status | Evidence |
|---|---|---|
| Permissions | PASS | AAPT reports only android.permission.VIBRATE for gameplay haptics. No Internet, contacts, external storage, location, camera, microphone or advertising ID permission. |
| External services | PASS | No API client, ad or analytics integration found in game scripts or project configuration. The launcher has no Internet permission. No payments, accounts or backend added. |
| Player information | PASS | No app code found transmitting the profile, statistics, preferences or match history off device. APK backup disabled. External traffic capture UNVERIFIED. |
| Local storage | PASS | GameDataStore uses app-private Godot user storage with JSON data and recovery copies. ADB run-as on the debug install confirmed profile.json, settings.json, statistics.json, match_history.json and playtest_report.json. |
| Development metrics | PASS | PlaytestStats keeps local counts, timings, difficulty and timestamp. Logging the report is debug-only. No analytics endpoint. |
| Debug controls | PASS | Pause debug button creation and the F3 handler's effect require OS.is_debug_build(). Sprite preview excluded from export. Release runtime inspection remains UNVERIFIED. |
| Publication | WARNING | No privacy policy URL or final Play declaration verified. Recheck the final signed artifact and all SDK versions before submitting. |

## Recommended Play answers

Under the [Data Safety definitions](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en), recommend **no data collected and no data shared** for this build if the signed distribution retains the audited behavior. The optional local name, game history and preferences stay on the device. No user account is created. Declare no ads. Do not claim independent security certification or encrypted network transit for a game with no network transfer. Review these answers whenever dependencies or online features change.

Publish an accessible [privacy policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) in Play Console and link it in the app. Include the developer name and contact, categories of local files, purpose, retention, deletion options and effective date. Explain that the game retains the latest 50 completed matches, cumulative statistics, progress, preferences and a local playtest summary. Reset Stats resets match records and streaks. It does not erase every preference, backup or playtest file. Android Clear Storage removes app-local data. No clear or uninstall operation was performed on the player's package.

Limit diagnostic access to trusted development machines. Never distribute a debuggable APK as the public release or publish raw device logs and player files.


## Phase 7.0 update

Offline 1v1 is implemented. INTERNET now supports LAN play. CAMERA is requested on Scan QR only. Discovery exposes room and host names on the LAN. Peers exchange names, gameplay and scores directly and save results locally. Camera frames stay on the scanning device. Review disclosures before publishing. Earlier no-network statements apply only to the older build. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
