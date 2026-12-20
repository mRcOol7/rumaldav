# Asset Generation Prompts — Rumal Daav

This document records the prompts, dimensions, background keys, and pivot rules for all **Phase 3** generated art assets and future full-frame animation expansions.

> **Style Lock:** Hand-painted 2.5D Indian childhood sports cartoon, warm golden morning sunlight from upper left, crisp dark cel-shaded outlines, saturated red reserved for the rumal.

## 1. Environment & Props (`assets/art/environment/` & `assets/art/ui/`)

| Asset | File | Canvas | Background / Key | Prompt Summary |
|---|---|---:|---|---|
| Sandy court ground | `assets/art/environment/ground_sand.jpg` | 16:9 | Opaque seamless | Flat top-down warm golden-ochre packed sandy soil, subtle pebbles, no chalk lines, no trees, no characters |
| School facade & veranda | `assets/art/environment/school_facade.jpg` | 16:9 strip | Opaque top backdrop | Traditional Indian primary school facade, cream plaster walls, terracotta dado, blue wooden doors/windows, concrete steps, potted plants |
| Neem tree | `assets/art/environment/neem_tree.png` | ≤512 px | Pure white (`#FFFFFF`) → flood-fill alpha | Lush neem tree with brown bark, red-white stone planter base, sunlit green canopy overhanging right |
| School bench & bags | `assets/art/environment/school_bench.png` | ≤512 px | Pure white (`#FFFFFF`) → flood-fill alpha | Concrete schoolyard bench with purple/green/blue backpacks and two water bottles |
| Scarlet rumal | `assets/art/ui/rumal.png` | ≤256 px | Pure white (`#FFFFFF`) → flood-fill alpha | Folded scarlet red cotton handkerchief in 2.5D diamond shape with white traditional paisley/dot border |

## 2. Characters (`assets/art/characters/aarav/` & `assets/art/characters/kavya/`)

**Common Rules:**
- Canvas: `256 × 256` RGBA PNG per frame.
- Ground pivot: **bottom-center between the feet** (`12 px` bottom margin).
- Background key: Flat solid magenta (`#FF00FF`) processed by `tools/process_assets.gd` (preserves white headband, white socks, white shoes, and crisp outlines).
- Facing: Author facing **RIGHT**; mirror horizontally via `AnimatedSprite2D.flip_h` when moving left.
- Separate rumal prop: Attached dynamically to `HandAnchor` (`Marker2D`).

### Aarav (Indian schoolboy — Blue team)
- Spiky black hair, crisp white cloth headband with short tails, bright blue jersey (`#1470EB`), dark navy shorts, blue wristband, white socks & shoes, warm brown skin, energetic expression.

### Kavya (Indian schoolgirl — Gold team)
- Dark brown-black hair in bouncy high ponytail, golden-yellow jersey (`#F5B814`), black sports shorts with thin yellow stripe, yellow wristband, white socks & shoes, warm brown skin, competitive expression.

### Required Animation Clips (Current Phase 3 vs Future Full-Frame Expansion)

| Clip | Current Phase 3 Frames | Future Expansion Target | Future Prompt Notes |
|---|---:|---:|---|
| `idle` | 1 (`idle.png`) | 4 frames | Subtle breathing bounce, ready stance, swinging headband/ponytail |
| `run` | 2 (`run_1.png`, `run_2.png`) | 8 frames | Full contact/down/pass/up sprint cycle, feet never sliding |
| `grab` | 1 (`grab.png`) | 6 frames | Anticipation dip → low reach → snatch → pull-in |
| `fake_grab` | 1 (`fake_grab.png`) | 5 frames | Quick feint lean → smirk → snap-back |
| `carry` | 2 (`carry.png`, `run_2.png`) | 8 frames | Sprint holding rumal hand forward/high, glancing slightly back |
| `tag` | 1 (`tag.png`) | 5 frames | Leaning forward outstretched arm tag lunge |
| `victory` | 1 (`victory.png`) | 8 frames | Jump cheer loop raising arms/fist |
| `defeat` | 1 (`defeat.png`) | 6 frames | Playful hands-on-hips/knees catch-breath slump |

## 4. Quota Status & Phase 3.1 Note (19 Dec 2026)

- **Nano Banana (`image-generator`) quota status:** Previously returned `HTTP 429 RESOURCE_EXHAUSTED` (reset window ~`4h58m` from `04:13 UTC`, i.e., ~`09:11 UTC` / `14:41 IST`). No further requests were submitted to avoid spam.
- **Active Phase 3.1 runtime solution:** `scripts/game/render/character_rig_2d.gd` drives an articulated 8-phase running cycle (`Left contact → Left absorb → Right pass → Flight → Right contact → Right absorb → Left pass → Flight`) with opposite arm/leg coordination, true directional views (`side`, `front`, `back`), `+30%` visual scale, and live hand-bone rumal attachment.
- **Future swap-in:** Once quota resets, author the 8 distinct hand-painted running frames per character matching the phases above and flip `RunnerView.use_articulated_rig = false` to compare side-by-side.

## 3. Re-Running the Asset Processor

After placing any new raw `.jpg` or `.png` sheets in `assets/art/`, run:
```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe" --headless --path "c:\Projects\rumaldav" --script tools/process_assets.gd
```


## Phase 7.0 update

Offline 1v1 is implemented. Existing avatars and arenas are reused. QR invitations are drawn at runtime. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
