# Rumal Daav • Godot 4 art integration

Copy rumal_art into the folder containing project.godot. Keep the folder name. Let Godot import the PNGs. No image API needed.

1. Preserve the existing arena as a fallback. Add a visual-only arena selector. Load one texture at a time from res://rumal_art/arenas/ (school, village, society, beach, monsoon, stadium). Default to school. Reuse a dimmed school scene behind menus.
2. Keep the original court transform. Align the bottom of the scenery strip with the top of the playable area by positioning the backdrop independently. Crop excess scenery if needed. Keep characters in bounds. Disable the old facade and ground for these scenes. Draw all markings from the live field coordinates.
3. Load individual .tres resources into Sprite2D or TextureRect. Example: $Rumal.texture = preload("res://rumal_art/effects/rumal_ground.tres"). Use rumal_held at the moving hand and rumal_wave for victory. Show only one at once. Use per-frame hand anchors. Preserve reach and all collision geometry.
4. Place props along the perimeter only, scaled consistently with the runners. Keep the bench and backpacks grouped. Add subtle contact shadows in Godot. Use dust on sand, splash on wet ground and occasional leaves by the neem. Keep glows brief. Check soft edges for seams.
5. Keep the existing joystick, Grab, live HUD and localized labels. Use the nine icons as button textures with separate accessible hit areas. Use modulate for pressed states.
6. Check both home lines, upper corners, legibility and hand attachment at 16:9 and 20:9. Preview all atlas resources in Godot. Run regression tests. Do not change balance or close RD-04.


## Phase 7.0 update

Offline 1v1 is implemented. The desktop delay and loss simulation is separate from device acceptance. RD-04 remains pending human approval. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
