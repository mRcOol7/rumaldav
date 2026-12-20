# Performance Report — Rumal Daav (Phase 6)

**Date:** 19 December 2026  
**Target:** Stable **60 FPS** on Android (`gl_compatibility` renderer, `ARM64-v8a`, `60 Hz` fixed physics tick).

---

## 1. Asset Footprint Audit (Measured On Disk)

| Directory | Files | Size (MB) | Runtime / Export Notes |
|---|---:|---:|---|
| `rumal_art/arenas/` | 12 | 14.52 MB | **Only 1 arena loaded in VRAM at a time**; Arena Select caches `240×135` thumbnails |
| `assets/art/characters/` | 272 | 10.47 MB | Active ChatGPT v2 frames resized to `320×320` (~48% VRAM savings vs `444×444`) |
| `rumal_art/sheets/` | 6 | 4.25 MB | 3 packed sprite sheets backing 27 `AtlasTexture` resources |
| `assets/art/ui/` | 16 | 3.04 MB | Logo, portraits, 9-patch gold frame, app icon, splash |
| `assets/art/environment/` | 12 | 2.80 MB | Legacy Phase 3 props (available for fallback; not drawn in `rumal_art` mode) |
| `assets/audio/` | 16 | 0.53 MB | OGG Vorbis (7 SFX + 1 looping BGM) |
| `assets/fonts/` | 5 | 0.40 MB | Noto Sans Gujarati Bold & Regular TTF |
| `references/` | 86 | **20.10 MB** | **Excluded from import & APK** via `references/.gdignore` + `exclude_filter` |

---

## 2. Optimisations Already Applied

- **Duplicate import & UID warning fixed:** Added `references/.gdignore`, keeping all reference files on disk while removing `20.10 MB` from scanning and APK packaging.
- **Compatibility Renderer (`gl_compatibility`):** Chosen for broad Android GPU support (budget & mid-range phones) with crisp 2D sprite rendering and zero Vulkan-driver crashes.
- **ARM64-v8a target:** Lean single-ABI debug APK (`export_presets.cfg`).
- **On-demand arena texture loading:** `ArenaRenderer.load_arena()` drops the previous texture reference before loading the next arena.
- **Audio pooling & duplicate suppression:** 6-player SFX pool in `AudioManager` prevents stream reload spikes during rapid taps.
- **HUD dirty-checking:** Score, round, and timer labels update only when values change.
- **Bounded dust/leaf pools:** Runner dust puffs capped at `14` entries; leaf particles fixed at `4`; rain streaks fixed at `22`.

---

## 3. Future Size Optimisation Opportunities (v1.1)

- Remove unused legacy `assets/art/environment/*.jpg` and `assets/art/characters/*/*.png` (outside `chatgpt_v2/`) from export filter to save another **~6–8 MB** after final release sign-off.
- Re-compress `rumal_art/arenas/*.png` with ETC2/ASTC VRAM compression on release export preset.


## Phase 7.0 update

Offline 1v1 is implemented. The desktop delay and loss simulation is separate from device acceptance. RD-04 remains pending human approval. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
