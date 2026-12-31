# Route reachability and long-run mobile QA

**Source baseline:** 059989a0d694fd27664f813b9dec538c65a33b78. All distances and physics values are fictional arcade-game coordinates. This is not a physical-device or real rail traversal test.

## Phase 07 — concrete gameplay defects found

- The planner formerly placed the bridge consist on the guaranteed witness lane. The first bridge preview explicitly jumped onto the overhead slab, but subsequent identical macros did not. Running the actual main scene past the prior 30-second coverage reproduced a terminal swept collision at tick 2,123, distance 876.76 m, speed 33.35 m/s. The witness was grounded on the second coach deck at Y=3.36 and struck the bridge underside.
- Every generated bridge macro now leaves its prior ground witness lane clear. The ramp/consist is in an adjacent lane, the third lane has the low obstacle, and the overhead slab underside is certified above the standing collider. Optional ground and elevated coin paths both remain. Capture still performs the real ascent, jump onto the first bridge, returns to the coach, then switches back to the ground witness. Repeated bridge macros use the always-reachable ground route. No collision volume was weakened.
- Ramp entry occupies another 5.54 virtual metres before a 14 m coach body; the old mathematical encounter proof only considered the body. The certificate now includes the full asymmetric ramp approach. Pattern A shifts its first coach 4 m forward to preserve conservative lateral reaction distance. Connected roofs, adjacent path, reward arc and all eight authored patterns remain.
- Existing 18–36 m/s bounded progression and 28–22 m obstacle beat spacing remain. Long linked coach and bridge macro spans are deliberately longer than one beat; arbitrary single-row placement cannot guarantee these routes. This is deterministic authored variety, not statistically tested player onboarding or fun.

## Phase 08 — bounded CPU work and pooling

Changes preserve the exact narrow-phase contact law and event ordering:

1. Startup caches all thirteen contact-wire nodes; no recursive find_child in the running tick. Geometry visibility policy is unchanged.
2. Persistent foreground cartridges cache GridOrigin references. Normal scroll reuses assignments and active ordering. Reassignment/sort only occurs when a recycled or shuffled grid anchor changes by more than 15 virtual metres; the previous deterministic sorted reassignment and RNG order stay intact.
3. Longitudinal broadphase rejects only hazards or pickup sweeps entirely outside the conservative Z envelope. Both actual endpoints, oncoming movement, ramp toe and bridge extents remain included. Far-behind pass scoring remains explicit, and the same swept shape and ranked-event functions determine contacts. Event sorting is skipped only for zero or one event.
4. Far roof rows are rejected before lateral support interval computation. The absolute support solver and authored seam links are unchanged.

The scene retains its existing prewarmed 386-slot gameplay pool and 21 pooled foreground art cartridges. No new asset/node is allocated to replace a missed reservation. Tests check actual node IDs and pool accounting.

## Phase 11 — actual main-scene endurance run

Run:

~~~sh
godot --headless --path godot --script tests/route_witness_test.gd
godot --headless --max-fps 60 --path godot --script tests/endurance_runtime_test.gd
~~~

Godot 4.8 stable development environment, headless fixed-tick execution of the actual main scene, deterministic witness seed 421337:

| Measurement | Verified result |
|---|---:|
| Completed gameplay physics ticks | 72,000 |
| Simulated gameplay duration | 1,200 s (20 minutes) |
| Actual CPU wall time for those ticks | 54.157 s |
| Distance | 42,794.300636 virtual m |
| Unexpected hits / terminal states | 0 |
| Whole-scene node count | 8,451 throughout |
| Gameplay pool capacity / peak simultaneous active | 386 / 99 |
| Rejected waves or exhausted pool reservations | 0 |
| Static memory after warm sample / measured peak | 273,178,099 / 273,247,279 bytes |
| Post-warm measured static growth | 69,180 bytes |
| Sampled headless CPU tick p95 | 1.148 ms |
| Mathematical route tests | 3,240 certificates, 960 cross-macro seeded descriptors |

The first ~2,100-tick sampled CPU p95 was 1.009 ms after this work, versus a 2.108 ms sampled p95 in the old shorter probe that failed at tick 2,123. These are **observational CPU measurements only**, not a controlled benchmark or proof of frame rate. The wall clock does not represent realtime Android playback, and static memory does not include full process resident memory or GPU driver memory.

The test then executes **50 real Results Play Again signal cycles**, attempting a duplicate tap on each, driving the normal story opening and run handoff, collecting a pooled coin and mystery gift through actual contact, invoking an actual swept moving-coach impact, and allowing the owner-recovery sequence to complete. It uses an isolated on-disk two-generation fixture, never the user's real save. Every completion reloads from disk and retries the same receipt ID with different metrics to prove no duplicate grants.

Results: 50/50 replays, 51 total durable runs (one endurance + 50 replays), 102 generations, zero duplicate receipt credits, zero failures, same player, UI shell and gameplay-slot instances. Replay test CPU wall time: 3.663 s. Fixture files cleaned afterward.

Additionally, route_runtime_preview_test, gameplay_pool_bridge_test, arcade_coach_runtime_test, cross_bridge_speed_test, roof_course_test, mobile_art_pipeline_test, runtime_contact_test, progression_v3_test and decorative_overpass_visibility_test all exited zero without script or assertion errors. The first preview still traversed the bridge and adjacent coach, collected three bridge coins and 25 roof coins; the actual moving-roof, five-speed bridge and 3-seed pooling tests retained coverage.

## Release conditions not established here

- 20 minutes of wall-clock play on Oppo A3 Pro 5G and a second actual Adreno Android handset.
- Sustained 60 FPS and frame-time p95 ≤16.67 ms on physical GPU, thermal/driver behavior, real GPU resource memory.
- Actual touch feel and visibility on physical display, audio focus, haptic feedback and manual accessibility.
- The final integrated build's exact pinned Godot 4.7.2 CI and Mobile Vulkan capture.

The headless result establishes real deterministic game logic, reachability, recycling, bounded observed memory and durable replay semantics. It must not be represented as a device FPS benchmark.
