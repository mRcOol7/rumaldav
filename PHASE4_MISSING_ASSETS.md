# Phase 4 Missing Assets — ChatGPT / Audio Checklist

No Gemini image generation was used. Phase 4 reuses all existing `rumal_art/` arenas, UI icons, `splash_bg.png`, `app_icon.png`, and unified ChatGPT v2 character sprites.

## 1. Fonts (Required for Crisp Gujarati Rendering on Android)

| Filename | Format / Target Path | Purpose |
|---|---|---|
| `NotoSansGujarati-Regular.ttf` | TTF → `assets/fonts/` | Crisp Gujarati text rendering across Settings, Home & Prompts (`localization/translations.json`) |
| `NotoSansGujarati-Bold.ttf` | TTF → `assets/fonts/` | Headings, buttons & scoreboard in Gujarati |

## 2. Optional UI Polish Graphics (ChatGPT)

| Filename | Dimensions | Transparent? | Description & Purpose | Target Path |
|---|---:|---|---|---|
| `rumal_daav_logo.png` | `1024 × 384` | Yes | Illustrated stylized *Rumal Daav / રૂમાલ દાવ* title logo with flying red handkerchief ribbon for Splash & Home screen | `assets/art/ui/` |
| `avatar_aarav.png` | `256 × 256` | Yes | Circular-framed smiling portrait of Aarav (currently reuses `idle/frame_0.png`) | `assets/art/ui/` |
| `avatar_kavya.png` | `256 × 256` | Yes | Circular-framed smiling portrait of Kavya (currently reuses `idle/frame_0.png`) | `assets/art/ui/` |
| `btn_frame_gold.png` | `512 × 160` | Yes | Optional glossy hand-painted 9-slice gold action button frame | `assets/art/ui/` |

## 3. Audio Assets (Next Phase — SFX & Music)

| Filename | Format | Target Path | Trigger |
|---|---|---|---|
| `whistle_go.ogg` | OGG Vorbis | `assets/audio/sfx/` | Countdown `GO!` |
| `rumal_grab.ogg` | OGG Vorbis | `assets/audio/sfx/` | Successful pickup |
| `grab_miss.ogg` | OGG Vorbis | `assets/audio/sfx/` | Missed grab swoosh |
| `tag_pop.ogg` | OGG Vorbis | `assets/audio/sfx/` | Successful catch/tag |
| `escape_cheer.ogg` | OGG Vorbis | `assets/audio/sfx/` | Successful return home |
| `match_win.ogg` | OGG Vorbis | `assets/audio/sfx/` | Match victory fanfare |
| `ui_click.ogg` | OGG Vorbis | `assets/audio/sfx/` | Button press |
| `playground_bgm.ogg` | OGG Vorbis (loop) | `assets/audio/music/` | Light upbeat schoolyard background music |


## Phase 7.0 update

Offline 1v1 is implemented. Existing avatars and arenas are reused. QR invitations are drawn at runtime. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
