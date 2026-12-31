# Phase 04 — responsive arcade UI
Base 059989a0. Actual Godot Control scenes, existing icon license, real roster models/portraits. No new remote assets or invented progression.

## Changes
- Gold/navy/teal/ivory/terracotta palette retained, primary actions and real score values receive a single shared FontVariation of Godot's built-in fallback. Static button depth, pressed state, contrasting focus, and clear disabled states. Existing Kenney icon resources remain authoritative; no unverified replacement font family.
- Home offers two-column Characters, Shop, Missions and Records navigation alongside dominant RUN. Existing live railway scene remains visible; Replay Story and Settings routed by their owning controller/root.
- HUD keeps center clear and exact numeric values; long counts reduce font size instead of cutting digits. Gameplay pause remains pointer-interactive without keyboard capture.
- Catalogue uses actual portrait textures, gives each skin a readable name/description, real paid/free/owned/equipped status and responsive actions. Featured real model has dynamic bounds-fit camera, warm key with cool rim, pedestal, idle, previous/next arrows and separate swipe navigation strip (dragging model continues to rotate it). Equipped selection and unlocks are delegated to authoritative save methods. Only visible model processes and viewport is parked on other pages.
- Shop shows actual coin, token, headstart, price and shortage state. Coin, token and magnet spends ask explicit confirmation before emitting ONE existing signal. Cancel or Android Back changes no balance. Root revalidates and commits; UI only displays returned progress. Free owned actor selection remains direct and unchanged. Real unlock acknowledgement fades in from returned notice.
- Permanent missions and records report actual save values including completed runs, pending unopened boxes and headstarts. No fabricated mission rewards.

## Safe-area and touch
Canvas_items / expand remains 720×1280 reference. apply_safe_area converts physical DisplayServer.get_display_safe_area and get_display_cutouts into logical margins, using nearest edge on a punchhole intersecting the available rectangle and never applying already excluded cutouts twice. Buttons and sliders have 72 logical reference minimum; on mobile reported display DPI and root window scale enlarge the hitbox toward 48dp. Exact physical density, OS insets and touch experience still require Android device validation. No assumption of physical testing.

## Automated verification
- godot --headless --path godot --script res://tests/arcade_layout_test.gd
- godot --headless --path godot --script res://tests/arcade_shell_test.gd
- godot --headless --path godot --script res://tests/arcade_menu_test.gd

Isolated Godot 4.8 stable execution with the real base roster assets, actual scripts and Store: 464 checks passed at 720×1280, 720×1440, 720×1560 and 720×1600. Included synthetic punchhole, gesture inset, reported 480dpi target, nav geometry, visible button minimums, safe column bounds, scroll content, preview render disable/enable, real actor selection, arrows/swipe, exactly-once purchase request and canceled dialog, unchanged UI wallet. Existing shell and menu tests also passed. Root should rerun integrated pinned Godot 4.7.2 CI with new roster and settings/intro changes. No local Xvfb display; actual scene rendering/screenshot reviews and physical Android cutouts/FPS remain pending.

References: [Godot DisplayServer 4.6](https://docs.godotengine.org/en/4.6/classes/class_displayserver.html), [Godot SubViewportContainer](https://docs.godotengine.org/en/stable/classes/class_subviewportcontainer.html). Existing icon credits: godot/assets/ui/kenney/README.md.

## Actual render follow-up
The rendered 37-stage journey exposed a layout issue missed by button-only
bounds checks: ownership/price labels were word-wrapped while set to shrink
to a minimum glyph width, creating a vertical letter column. Use the full
details column width and keep the portrait at its intended size. Fresh
screen navigation starts at top unless deliberately deep-linking to a skin.
Expanded settings/credits scroll viewport and explicit percentage labels
remain responsive across the four supported aspect ratios. The new layout
regression checks every skin status width and line count, plus initial scroll
position; 672 checks pass on local 4.8. Final pinned render is required.
