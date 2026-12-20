# Play on two phones

1. Install builds/android/RumalDaav-v1.1.0-debug.apk on both ARM64 phones with adb install -r. Keep the previous debug signature. Avoid uninstalling or clearing data.
2. Join the same trusted Wi-Fi, or enable a hotspot on one phone and connect the other. Internet service is optional. Choose Play → Local Multiplayer on each phone.
3. The host selects Create room, enters a name and optional PIN, cycles arena and rules, then creates the room. Tap the IP under the QR to cycle interfaces when multiple addresses appear.
4. The guest selects Join room, enters the PIN first if needed, then taps the room, enters the discovered code or local IP, or scans the QR. Camera access is optional. If broadcasts are blocked, use IP. Client isolation can block all three methods.
5. Both players tap Ready. The host starts. Use Grab near the centre, Fake to feint, or chase the carrier. After a completed match choose Rematch or Leave.

Build using Godot 4.8 with its matching Gradle Android template, SDK 36 and the existing debug keystore. The debug and AAB presets use Gradle. tools/lan/build_scanner.ps1 rebuilds the optional scanner AAR from Java against the bundled ZXing Core 3.5.3 JAR. The Apache license is in assets/LICENSE-ZXing.txt.
