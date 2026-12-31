# The Platform Chase — expanded opening cinematic

The live game uses the already prewarmed actors, station art, passing crowd, sound beds, gameplay pool and one StoryPhone. No new mesh, scene or prop is created during a run. A fixed 60 Hz story clock drives the 27-second cutscene, independent of rendering speed. The last 2.4 seconds reuse OpeningMotion.sample from the approved short story, including its exact velocity and world-rebase handoff.

| Time (s) | Staging and camera | Audio / narrative |
|---|---|---|
| 0–7 | Dolly from live title into a wide, station-facing pan; look toward the fictional bilingual station board and platform. | Existing authorized station ambience and calm background mix. |
| 7–12 | Medium character shot of selected runner and distinct eligible owner; small eased steps with actual walk/idle rigs. | Ambient field audio, no invented voice recording. |
| 12–16 | Environmental cutaway; exactly one abstract phone holder change at 14.0; camera returns to the owner's expressive reaction. | Optional original reaction caption and existing nonverbal foley; brief audio duck. The incident mechanism is deliberately not depicted. |
| 16–21 | Runner glance, expressive staging, existing stationary crowd actors turn subtly toward the scene. | Pursuit music mix begins; optional original chase caption. |
| 21–24.6 | Anticipation and controlled camera alignment back to the exact original scene start. | Existing music and ambience; no gameplay input or rewards yet. |
| 24.6–27 | Unchanged original movement trajectory and relative camera/separation. Fixed-step gait clock and handoff at the authored velocity. | No second phone transfer; HUD fades in over 0.25 s of actual running time. |

### State contract

- A new installation (or existing save without story_seen) plays the full 27 seconds on the first normal Run. Completing or explicitly skipping it saves story_seen=true using the same protected progress store. An older valid save lacking the optional preference is not invalidated.
- Returning normal Run, Play Again and earned Headstart use the existing 2.4-second story, unless the full first-run story is still unseen. Home **Replay Story** explicitly requests the full cinematic. It is not tied to returning-run retry.
- Touch **Skip**, or **Enter/Space/S** on a keyboard, fast-forwards the same active receipt to its deterministically sampled final pose and rebases the world once. It does not mint coins, gifts, a second run or a second Headstart. The already purchased Headstart becomes active once at the handoff. Skipped optional story cues are discarded.
- Pause is a visible control in both story lengths; Escape or Android Back retain the existing pause semantics. Android background/focus loss freezes the same simulation and audio until explicit Resume. Skip is disabled while paused or backgrounded. Going Home during an unfinished opening abandons that unbanked run under the existing receipt contract: no reward and no story-completion preference. Process interruption similarly leaves an unbanked prior receipt for the next new run; an already committed Headstart is not duplicated or refunded.
- Story captions are original optional text through the existing StoryVoice/context subtitle settings. Only existing documented recordings are used. No impersonated voice, copyrighted dialogue or new generated music is included by this module.

### Source and verification

- godot/scripts/player/story_timeline.gd: phase boundaries, continuous camera paths, deterministic prewarmed motion clocks. The prelaunch seam matches the short launch's exact initial actor positions and zero velocity.
- godot/scripts/ui/story_cinematic_overlay.gd: safe-area transparent Pause/Skip controls; no full-screen dark panel, no gesture leakage. Existing shell/bridge route Replay independently of Play Again.
- godot/scripts/main.gd: expanded/short story admission, one holder event and cue, synchronized pose, exact-once rebase, protected preference commit, skip and HUD fade.
- godot/scripts/player/phone_story.gd: transfer guard and count for one prewarmed prop.
- godot/tests/story_cinematic_test.gd: real main-scene natural opening, per-phase skips including both sides of the transfer, keyboard/touch signal, pause/background, exact same final actor pose and camera, receipt/headstart identity, abandonment and return behavior. Returning-player regression tests explicitly use the seen preference.
- Actual Mobile Vulkan witness captures the six cinematic phases plus abstract holder change and then the existing deterministic gameplay route. Its 40-second continuous gameplay capture intentionally requests the short intro to keep the original route recording meaningful; it is not labelled a full 27-second cinematic video.

Successful local Godot headless and runtime checks validate scene state and timing, not actual Android frame pacing. Real renderer visuals and sustained handset 60 FPS still require verification.
