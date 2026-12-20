# Antigravity · Phase 7.2 — Local multiplayer reliability and UI polish

Implement this in the current Rumal Daav project. Inspect Git status and the current group and LAN code, export preset and reports. Preserve uncommitted work and create a phase-7.2-start-checkpoint at the current committed state. Phase 7.1 was reported at a2dc96d. Never reset newer changes.

## 1. Resolve outstanding checks

Find the result of verify_lan.gd. If unavailable or stalled, run it with a bounded timeout, capture logs, identify the failing step and fix reproducible issues. Keep old and new pass counts separate. Preserve solo, Practice, LAN 1v1, all group sizes, tuned physics, fullscreen, single v2 character system, EN/GU and existing user data.

## 2. Install supplied art and audio

Merge only the supplied assets folder into the project root. Check for collisions first. Keep the ZIP and staging directory outside exported content.

- Use assets/ui/team_badge_blue.png and team_badge_gold.png in the roster, number announcement and spectator strip. Draw jersey numbers as centred live Labels using white on blue and dark navy on gold. Keep labels legible at the actual display size. Use the player ID to bind each badge. Test both languages, duplicate names, team switches and ten slots.
- Use assets/ui/award_trophy_mvp.png in Team Results. Include all tied eligible human winners. Handle no eligible scorer without giving a false award.
- Register assets/audio/sfx_number_call.ogg on the existing SFX bus. Play once per new number announcement on each phone. Deduplicate by match, phase and unique round ID, including sudden death. Ignore repeated snapshots and reconnect replays. Respect mute and SFX volume. Do not replace the GO whistle.
- Retain existing input areas. Check that decorative elements do not intercept touches or obscure the court.

## 3. Network reliability

Test host plus at least one independent client with bots filling vacant seats. Also run 4, 6, 8 and 10 independent processes if supported. Distinguish bot seats from real network peers. Verify matching roster, active pair, possession and final score across devices. Reject waiting-player actions and stale actions after a new turn. Verify equal regulation turns, three-timeout sudden death and rematch reset.

Test active and waiting disconnects separately. Check the 15-second grace period, reconnection into the original seat, expired tickets, bot substitution, bot-disabled lobbies, host loss, Android background/resume and repeated reconnects. No duplicate control of a seat or duplicate history writes. Verify the host does not accept moves after a seat is reassigned. Keep PINs and tickets out of logs.

Recheck latency and packet loss using the existing harness. Record actual measurements separately from theoretical snapshot payload. Explain whether delay affects both directions. Record score divergence, disconnects, jitter and recovery time. Measure memory after warmup across repeated lobby/match/leave cycles before diagnosing a leak.

## 4. Investigate package growth

Compare the available APKs by ABI, native libraries, game data, plugins and media. The reported 1.0.0 build was 63,141,378 bytes and 1.2.0 was 105,402,265 bytes. Use equivalent build types where possible. Check for duplicate packs, old APKs, staging assets, reference files, tests and accidental multi-ABI exports. Quantify causes before changing anything. Preserve QR scanning, supported architectures, all production assets and the user's original files. If the earlier artifact is missing, state that exact attribution is unavailable.

## 5. Verify and deliver

Run existing suites, check for new warnings and build a debug APK with the same application ID and signing identity. Use version 1.2.1 and code 4 only if still the next valid version. Check permissions, ABI and 16 KB alignment. Install in place only on authorised devices. Never uninstall or clear data. Capture lobby, announcement, spectator and results screens where possible. Test router Wi-Fi and phone hotspot with mobile data off. Report exact physical device count and missing coverage. No online services, monetisation, new animation modes, release signing or publishing.

Update the existing multiplayer test, network performance, build and progress reports. Summarise changed files, test results, APK path and size, known gaps and a short real-device checklist. Keep RD-04 pending explicit human approval. Start implementation now.
