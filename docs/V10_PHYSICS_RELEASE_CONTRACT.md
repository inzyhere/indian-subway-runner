# V10 arcade collision, pacing and restart contract

This is an implementation note for the actual Godot module, not a video comparison. The two requested clips were absent from the delivered message; the reported defects and repository behavior guide this pass. The pacing below is an original game design target, **not** a claim to have extracted the proprietary Subway Surfers progression curve.

## Authoritative virtual simulation

The world scrolls around an origin-fixed runner. The 60 Hz motor, continuous swept expanded-box contacts and absolute support solver already handle moving obstacles and exact collision time. Replacing them with a competing CharacterBody3D path would introduce two sources of position, collision and score. Preserve this tested single-authority architecture; visual armature and camera offsets never change the sweep.

- Three virtual lanes: `[-2.6, 0, 2.6]`; low roll envelope 1.10, standing envelope 1.85. The latest valid vertical input buffers 0.15s, the gesture router has one pending slot, and the 0.15s coyote window allows a single edge jump. The low envelope remains active until the standing envelope is clear.
- Down input in air applies 3× gravity and automatically starts the existing 0.65s roll on landing. The bounded roof seam permits a lateral transfer only where both pooled, generation-checked actual deck surfaces remain available through the crossing.
- Train side collision now uses the actual inward lateral contact normal, time and longitudinal location inside the specific body shape, not the much larger broadphase or a requested lane. Train corners, front/rear, initial overlaps and distinct bridge solids remain terminal. A ramp guard calculates a true contact fraction in relative coordinates rather than artificially reporting time zero. Tied solid contacts win over an exemption.
- First clean side contact: return to safe lane, brief red-edge/camera/metal/haptic feedback and close pursuit. Second clean side contact before seven simulated seconds runs out is terminal; after seven seconds, a later scrape is again a first contact. Paused time does not age recovery. Existing gear's explicitly earned deflection takes precedence. Run termination freezes at the computed earliest contact and banks the same run receipt once before the result screen.
- The edge warning Control and shader are allocated during HUD construction (before interactive play) instead of first collision.

## Pacing

Normal cinematic handoff preserves its authored velocity of 3.8 virtual units/s. It increases continuously by `(18.0 - 3.8) / 25.0 = 0.568` units/s² until 18.0 at 25s. Post-warmup the original linear score target is `min(36.0, 18.0 + score/1100.0)`; actual upward acceleration is capped at 0.020 units/s² (0.60 every 30s). A headstart or boost remains an explicit faster temporary mode. Direct QA entry still starts at the established cruise fixture speed.

| Time in uninterrupted normal launch | Speed target |
|---|---:|
| Handoff | 3.80 |
| 5s | 6.64 |
| 10s | 9.48 |
| 20s | 15.16 |
| 25s | 18.00 |
| 55s, enough score | 18.60 |

The existing FOV stays 60° at normal cruise and smoothly widens only over the upper speed interval 22–36, ending at 86°. A human playtest is required to establish that the target pace feels enjoyable; a code test cannot measure a subjective “flow state.”

## Instant replay

Home keeps its first/full narrative and optional short repeat introduction, and Settings' Replay Story keeps its complete skippable cinematic. Results' Play Again and pause's Restart now use the same short cinematic receipt followed by the existing fast-forward handoff, before the call returns. The skip path preserves actor and origin state without a second receipt, scenery instantiation, or a repeated opening delay. Duplicate clicks see a running state and cannot allocate a second run. A previous failed save is still a blocker, not a reason to silently lose coins.

## Sources and verification

- [Godot 4.7 fixed physics timestep and interpolation](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/physics_interpolation_introduction.html): supports a fixed simulation rate independent of rendering; numerical interpolation does not replace collision admission.
- [Godot input controller and Android haptics](https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html): handheld vibration requires the Android VIBRATE permission, already enabled in export_presets.cfg.

Existing fixtures exercise actual main.tscn, pool generation, 12 roof transfers across speed/direction/moving combinations, five bridge traversal speeds, real terminal sweep and metal recoil, idempotent run banking, and 60 Hz motor/gesture contracts. Expanded tests cover the real launch warming for 25 seconds, clean side contact for seven train variants and course consists, expired recovery, front/corner classification, actual ramp contact fractions, and result/pause replay. These are host-side simulation checks; Android rendering cadence and haptic sensation require a handset QA run.
