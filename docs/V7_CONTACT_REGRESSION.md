# v7 contact and roof-transfer regression

## Evidence

The v6 runtime was reproduced locally on Godot 4.8 stable (headless, not a physical Android device) with the new actual-scene fixture. All 12 swipe-only crossings (18, 27, and 36 virtual m/s × left/right × stationary/moving receiving coach) fell below the 3.2 m roof plane and died at tick 7, feet 3.03. The train, Metro, and low barrier fixtures ended 0.48 m inside their expanded collision envelopes because the computed contact time was discarded.

## Changes

- A bounded six-tick roof-seam transfer is admitted only from a grounded matching-height coach on actual adjacent lane geometry. It certifies both longitudinal deck extents through the prospective crossing and checks live pool generation. Its synthetic support sample lasts only until the actual feet enter the receiving deck. Reversal, jump, departure and stale generation invalidate it. Every ordinary swept solid still participates in collision.
- The sweep retains normalized time, outward normal, exceptional initial overlap depth, obstacle identity, pool generation and metal material classification. Contact order is chronological; a solid wins exact-time ties.
- At first contact, both world obstacles and runner are sampled at the same fraction of the tick. The runner is separated by 0.01 virtual m from the expanded boundary; elapsed distance/score are rolled back to the contact fraction before persistence. Earlier pickup events remain, later events are discarded. Track and modular art placement are reconciled, and the caught state freezes gameplay.
- A short, collision-guarded visual recoil and a caught-camera sweep keep presentation separate from authoritative movement. Stance correction is disabled for the caught pose. The metal impact flag is passed to the audio manager, preserving a single caught event.
- The new roof_transfer_contact_test.gd enters the real main.tscn, exercises no-jump transfers and true impacts, and runs in the existing headless CI workflow.

## Limitations

The collision shell is analytic and conservative. A visual mesh's deformed surface is not the gameplay collider; device footage still needs inspection for each revised character's action pose. This is software validation only, not evidence of physical 60 FPS.

## Rendered QA capture

The standalone tools/test/v7_contact_capture.gd captures 11 labeled actual
scene stages through Godot Movie Maker. Labels are written only to the
log/file names, not on-screen. The normal UI/camera are retained during
gameplay; the first two QA-only closeups use a low camera to show the real
wheel/rail contact. The fixture starts on a real supported roof, drives
the actual controller through connected stock and swipe-only changes to
the right, left and onto an adjacent moving coach. It then runs into one
real metal barrier, verifies a 0.01-unit terminal separation and the
approved metal_impact recording on the actual FieldAudio player, and
shows recoil, freeze and results. Headless verification on the integrated
audio, train and physics snapshot passed all 11 stages; rendered CI is
the separate visual proof, not a device performance benchmark.
