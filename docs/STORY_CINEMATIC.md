# Platform Chase — compact v7 opening and live home

The v6 device feedback identified an awkward face-off on tracks, poor portrait framing, and an overlong setup. The new live title is an everyday fictional station platform composition: two separated, non-opposing poses, staggered idle cycles, a waiting owner gesture, an active commuter in the same platform background, existing ambience, and a stationary gameplay course. All gameplay trains and route coordinates stay intact until the run; no decorative train is made to overlap the running corridor.

The user's supplied 35-second video was inspected as a composition reference (reference only, not committed or copied): busy railway background, low eye-line establishing shots, a readable reaction and directional continuity. The revised sequence uses these cinematic principles without depicting or teaching the incident.

The first-time / explicit Replay Story is now **8.4 seconds** at fixed 60 Hz. Returning Run/Play Again keeps the previous 2.4-second length.

| Time (s) | Presentation |
|---|---|
| 0–1.4 | Exact live home platform composition, two independent idle cycles, active existing NPCs. |
| 1.4–2.5 | Subtle camera emphasis on waiting owner; portrait-safe two-shot. |
| 2.5–3.1 | Environmental cutaway; one abstract prop-ownership event at 2.8 under full obscuration. No action depicting the incident. |
| 3.1–4.2 | Readable owner reaction; optional existing nonverbal cue. |
| 4.2–5.2 | Generic character turn and brief expressive platform movement, background reaction. |
| 5.2–6.0 | Wide platform framing, intentional dark editorial transition. |
| 6.0–8.4 | Original bounded acceleration, camera settles behind runner; exact real gameplay-world rebase, gait and velocity handoff. |

On short return, the title pose is preserved at t=0, followed by a single obscured editorial cut at t=0.48 into the existing 2.4-second launch. In both lengths the cinematic does not show an interaction or a traversal from platform to running corridor. This is fictional narrative presentation, not a mechanic. The first valid gameplay impact and recovery still use the same receipt and prop state.

## Contracts

- All actors, crowd, overlay elements and the single phone are prewarmed. No runtime spawn/rebuild during active chase.
- Title idles independently; score/distance/gameplay train formation remain stationary, and ambient stage vendor events are consumed rather than deferred into gameplay.
- Full story transfer exactly once, even Skip (touch/keyboard) across every phase; no score, coins, or second receipt.
- First story seen persists only at completion or skip. Abandonment does not commit that preference.
- Pause and background freeze the same fixed story clock; loading, pause and menus do not move the home actors behind unrelated screens.
- Phone recovery at game over is unchanged. The first gameplay frame preserves original world relative transform, actor separation, entry speed, and sampled gait.
- Existing original scene audio only; no protected dialogue or AI-generated audio.

## Verification

- `home_stage.gd`, `story_timeline.gd`, `story_cinematic_overlay.gd`: explicit two-shot, fades and bounded movement, with deterministic pose time.
- `story_cinematic_test.gd`: all nine old lifecycle/receipt guarantees retained; new checks assert both actor heads projected inside central 80% on required two-shots at 9:16 and 720×1604, separated screen positions, fully obscured incident and editorial boundary, platform support and live crowd updates. The test is an analytical projection witness; physical model occlusion still needs actual rendered review.
- `mobile_visual_witness.gd` and the complete UI journey capture use the new shorter timing and preserve all existing gameplay, menus, gift, caught and skip witnesses.
- Local Godot 4.8 headless tests pass; actual rendered Mobile/Vulkan CI and physical handset profiling remain required. The local execution environment has no working X display or software Vulkan ICD; this is not a visual quality or 60 FPS result.
