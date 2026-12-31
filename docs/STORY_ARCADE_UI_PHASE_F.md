# Story arcade UI — Phase F integration

Base f6732241783e4d0d054058ed70960ae2d4a862ef. This patch owns the visible Control layers, not authoritative story, actor selection or persistence. No changes to main.gd, audio or world model.

## Actual screen design

| Interface | Layout |
|---|---|
| Home | gold title with navy outline; live 3D scene untouched; gold wallet, navy records, teal settings; gold 68dp RUN, earned inventory, distinct colored navigation |
| Gameplay | compact navy score with teal multiplier, gold coin, navy distance, active magnet only; no TC gap or shield meter; pause focus does not steal movement keys |
| Missions | navy card progression with teal status, gold actual progress; no invented rewards |
| Records | distinct score, distance, lifetime coin and run count surfaces in the identity colors |
| Characters | real warmed 3D models on navy preview; swipe rotation, clear earned/locked states; reuse shared library only for same verified rig profile |
| Shop | actual wallet/token counts and magnet upgrade; use catalogue cost and token cost, never a separate UI economy |
| Pause | Resume, explicit Settings route, End Run & Home |
| Settings | independent BGM and SFX CheckButtons, Credits, explicit Back or Back to Pause |
| Credits | separate scrollable text page, creator/license labels and repository provenance |
| Caught | hide HUD/shell during cinematic; no unverified outcome text |
| Results | navy PHONE RECOVERED header, teal best-status ribbon, genuine committed score/coin/distance |
| Gift reveal | earned gift only; same box animation and transaction state; acknowledge durable reward to unlock navigation |

Shared palette: gold #FFBF36, navy #10283D, teal #18B8A6, ivory #FFF3D8, terracotta #C65335. Logical design retains 720×1280 canvas, 48dp reference touch targets, clipped mobile safe-area conversion, visible keyboard focus outlines, transparent passive gameplay controls. Production Android contrast/touch/cutout checks remain necessary.

## Root/bridge contract (required)

- Preserve one instance of existing shell/HUD/catalogue. No new main scene loads.
- Connect RUN, Replay and Headstart to root story opening, Replay to _replay_story() rather than test-only _begin_chase(). Headstart still transacts through _start_headstart(). During caught animation hide HUD and shell. Show results only after true phone recovery and authoritative receipt.
- Existing signal settings_requested now also originates from Pause. Root _open_home_settings() must allow paused opening/running/caught state, save the suspended exact state, keep simulation and audio pause semantics unchanged. Bridge show_settings(music,effects,notice,from_pause) sets explicit Back to Pause label. _close_menu() returns to paused state if settings came from Pause, otherwise title. Only Resume resumes suspended state.
- Shell handles Credits internally; credits → settings does not emit resume or toggle data. Invoke shell.handle_back() first on Escape / Android Back; a blocked save/reveal always consumes Back without leaving. Otherwise settings/pause emit resume_requested, results emit home_requested, and home returns false for root-level handling. Catalogue exposes handle_back() to request its existing close route. Do not invoke resume twice for same key.
- Existing audio_setting_changed("music",bool) and ("effects",bool) signal is the only mutation path. Shell retains controls passively, settings projection does not emit changes; root uses verified persisted values and applies independent BGM/SFX routing.
- update_context(distance,gap,shield,boost_remaining) signature retained for compatibility; obsolete gap/shield inputs ignored and no corresponding widgets exist. Root can still pass legacy values without exposing them. Bridge must hide HUD during opening, caught, pause and settings.
- Results state retains set_save_failed(), retry_save_requested, reward_acknowledged and show_reward() transaction contract. Phone recovered is a narrative outcome, not an economy reward. show_gifts() shows MYSTERY BOXES rather than fake completed-run values.
- Roster catalogue defaults rows() to runner role; cost and token_cost are resource-backed, actual ownership still from progress store. No UI mutation or implicit unlock. Each runner actor prewarmed; profile groups explicitly preserve distinct-rig animation libraries. Owner-only Rohan remains outside runner shop/selector. The independent owner is selected by root per seed rather than a duplicate UI preference.

## Testing
Run Godot headless with res://tests/arcade_shell_test.gd and res://tests/arcade_menu_test.gd. New assertions cover actual RUN CTA focus, no TC/shield widget, independent audio toggles, Pause settings route, Credits back to Settings, nested Back without unintended resume, failed save and claimed reward Back lock, recovered title, actual preview library groups and repeat view prewarm. Whole-scene integration and physical Android visuals/performance are separate acceptance gates. Baseline UI's previous warm actor instances remain unchanged.
