# Asset Requirements — Rumal Daav

> **Note:** Final artwork and audio are intentionally **deferred until after RD-04 gameplay validation**. The prototype currently uses procedural grey-box vector drawing only.

## 1. Environment & Court (`assets/art/environment/`)

- Slightly elevated 2.5D top-down school playground background (`1280×720` baseline, scalable for wide Android screens).
- Veranda, neem trees, benches, backpacks kept strictly **outside** the `1000×560` playfield rectangle.
- Light shadows only near chalk markings.
- Export court ground separately from background props so chalk lines always align with `GameConfig` coordinates.

## 2. Characters (`assets/art/characters/`)

Two original runners with a common ground pivot between the feet (equal transparent PNG canvas per frame, mirrorable horizontally):
- **Aarav (Blue / Player A):** Blue jersey, white headband.
- **Kavya (Gold / Player B):** Gold jersey, ponytail.

| Clip | Frames / direction | Trigger |
|---|---:|---|
| Idle | 4 | Standing still |
| Run | 8 | Moving without rumal |
| Grab | 6 | Valid pickup |
| Feint | 5 | Optional polish |
| Carry | 8 | Running with rumal |
| Tag | 5 | Eligible contact |
| Victory / Defeat | 8 / 6 | Match result |

Attach the carried rumal sprite to each runner's `HandAnchor` (`Marker2D` already wired in `scenes/match/runner.tscn`).

## 3. Rumal / Cloth (`assets/art/ui/`)

- Saturated scarlet red square handkerchief with white printed border and folded corner.
- Small separate ground shadow sprite.
- Keep red reserved for the rumal so it pops against the sandy ground.

## 4. Fonts & Localization (`assets/fonts/`)

- **English:** Clean rounded sans-serif readable on small Android screens.
- **Gujarati:** Noto Sans Gujarati (or equivalent open-licensed Gujarati font) for `localization/translations.json` prompts.

## 5. Audio (`assets/audio/sfx/`)

- Whistle (GO / countdown end)
- Cloth snatch (pickup)
- Miss swoosh (missed grab)
- Footstep / dust taps (subtle)
- Tag clap / pop
- Escape cheer / chime
- Timeout bell


## Phase 7.0 update

Offline 1v1 is implemented. Existing avatars and arenas are reused. QR invitations are drawn at runtime. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
