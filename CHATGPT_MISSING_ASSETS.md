# Missing Graphical Assets — ChatGPT Generation Checklist

All **6 arena backgrounds**, **27 `rumal_art` AtlasTexture resources** (9 props, 9 effects, 9 UI icons), and **both 8-cell right-facing running sheets** (`aarav_run.png`, `kavya_run.png`) are integrated and verified (`37/37` passing).

Below are the remaining assets needed to replace the single-pose fallbacks and fix the repeated lead-leg stride frames noted during inspection.

## 1. Fixes for Existing Running Sheets (`references/sprites/`)

| Issue Found | Affected Frames | Requested Fix |
|---|---|---|
| Repeated lead leg & arm side (no true opposite stride) | `aarav_run.png` & `kavya_run.png` Row 2 (`col 0, 2, 3`) | Re-generate Row 2 as the true **opposite-leg / opposite-arm mirror phase** (far leg forward, near leg back, near arm swinging forward) |
| Missing yellow wristband | `kavya_run.png` `col 1` (both rows) | Keep the yellow wristband consistently visible on Kavya's right wrist in every frame |

## 2. Additional Character Animation Sheets (Both Aarav & Kavya)

**Shared Requirements:**
- Format: **Transparent PNG**, clean crisp dark cel-shaded cartoon outlines, no shadows/ground lines/grid lines/text/labels.
- Match the exact style of `aarav_run.png` and `kavya_run.png`.
- Facing: **Right** in side-3/4 view (mirror left via `flip_h`).
- Equal square cells (e.g. `444 × 444` per cell, `1776 × 444` for 1×4 or `1776 × 888` for 2×4).
- No handkerchief prop baked into the hand (attached dynamically via `rumal_held.tres` / `rumal_wave.tres`).

| Filename | Grid & Dimensions | Poses Required (Left → Right) |
|---|---|---|
| `references/sprites/aarav_idle.png` | 1×4 (`1776 × 444`) | 4 subtle breathing/bouncing athletic ready-stance frames |
| `references/sprites/kavya_idle.png` | 1×4 (`1776 × 444`) | 4 subtle breathing/bouncing ready-stance frames |
| `references/sprites/aarav_grab.png` | 1×4 (`1776 × 444`) | Anticipation dip → low forward reach → snatch → pull-back |
| `references/sprites/kavya_grab.png` | 1×4 (`1776 × 444`) | Anticipation dip → low forward reach → snatch → pull-back |
| `references/sprites/aarav_fake_grab.png` | 1×4 (`1776 × 444`) | Quick lean-in feint → outstretched tease → smirk pull-back → ready |
| `references/sprites/kavya_fake_grab.png` | 1×4 (`1776 × 444`) | Quick lean-in feint → outstretched tease → smirk pull-back → ready |
| `references/sprites/aarav_carry.png` | 2×4 (`1776 × 888`) | 8-phase full sprint with front hand slightly raised/extended gripping (empty hand — `rumal_held.tres` attaches dynamically!) |
| `references/sprites/kavya_carry.png` | 2×4 (`1776 × 888`) | 8-phase full sprint with front hand slightly raised/extended gripping |
| `references/sprites/aarav_tag.png` | 1×4 (`1776 × 444`) | Sprint lunge → extended tagging arm → contact lean → follow-through |
| `references/sprites/kavya_tag.png` | 1×4 (`1776 × 444`) | Sprint lunge → extended tagging arm → contact lean → follow-through |
| `references/sprites/aarav_victory.png` | 1×4 (`1776 × 444`) | 4-frame joyful jump/fist-pump cheer loop |
| `references/sprites/kavya_victory.png` | 1×4 (`1776 × 444`) | 4-frame joyful jump/fist-pump cheer loop |
| `references/sprites/aarav_defeat.png` | 1×4 (`1776 × 444`) | 4-frame playful hands-on-hips catch-breath loop |
| `references/sprites/kavya_defeat.png` | 1×4 (`1776 × 444`) | 4-frame playful hands-on-knees pout/catch-breath loop |

## 3. Optional Directional Sheets (For Vertical Up/Down Running)

| Filename | Grid & Dimensions | Poses Required |
|---|---|---|
| `references/sprites/aarav_run_up.png` | 1×4 (`1776 × 444`) | Back-view running upward (headband knot & back of blue jersey) |
| `references/sprites/aarav_run_down.png` | 1×4 (`1776 × 444`) | Front-view running downward |
| `references/sprites/kavya_run_up.png` | 1×4 (`1776 × 444`) | Back-view running upward (bouncy ponytail & back of yellow jersey) |
| `references/sprites/kavya_run_down.png` | 1×4 (`1776 × 444`) | Front-view running downward |

## 4. Optional UI Extras

| Filename | Dimensions | Purpose |
|---|---|---|
| `assets/art/ui/app_icon.png` | `512 × 512` | Android launcher icon featuring the scarlet rumal + blue/gold framing |
| `assets/art/ui/splash_bg.png` | `1280 × 720` | Dedicated title/splash backdrop |


## Phase 7.0 update

Offline 1v1 is implemented. Existing avatars and arenas are reused. QR invitations are drawn at runtime. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
