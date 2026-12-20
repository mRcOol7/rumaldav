# Phase 7 limits

- Two phones, one room per host, private IPv4. No online directory, host migration or groups. A code only resolves a discovered room.
- Some hotspots and guest networks block direct traffic. IP cannot bypass isolation. Android camera preview and hotspot address selection still need physical verification.
- The host is trusted. Use a temporary PIN on trusted Wi-Fi. Closing the game during the final exchange can prevent the guest receiving a result. There is no persistent server to recover missing results.
- The scanner uses the legacy Android camera API and processes frames locally. No camera image files are written. Manual IP works without granting camera access.
- Target SDK 36 uses INTERNET for sockets. Check [Android local network guidance](https://developer.android.com/privacy-and-security/local-network-permission) before targeting 37. Android 17 enforcement for target 37 requires a runtime local-network permission flow.
- Production signing, release bundle and 16 KB verification for this revision remain pending. No additional artwork is required.
