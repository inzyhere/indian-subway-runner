# Indian Subway Runner V22

The Godot project on main contains the public edition. It builds with the assets already in the repository. The expanded map, roster, voice material and art from the private edition stay outside this repository. Both editions use the same new rules and local reward transactions.

## Playing

| Entry | What to try |
| --- | --- |
| Tap to Run | Endless chase. Chain coins less than 0.8 seconds apart. Every fifth coin adds a score bonus, up to 100 per award. |
| Events | Try Daily express, Last local, Silent platform, Roof rally, Three stops, Parcel hunt, Night shift or Training. Home returns to the endless chase. |
| Events → Ticket race | Share a six-digit route number and compare 60-second scores. This is an asynchronous challenge. Local standings include completed races. |
| Events → Station tour | Travel 500 m in each of eight starting formations in order. |
| Rail pass | Check in, earn daily rewards, complete weekly distance, assemble a headstart, collect station stamps and unlock free season tiers. |
| Gear | Switch between balanced, flight-first and manual loadouts. In manual, double tap the track when fully charged or press B. |
| Profile | Change your local nickname, view runs, check the inbox or open the optional account flow. |
| Pause → Settings → Photo mode | Orbit, adjust zoom and save a frame. Home settings shows the last 12 local shots. |

The board can deflect a contact before capture. A genuine capture ends the attempt and the owner recovers the phone. A timed challenge also ends if its timer expires. There are no paid revives, real-money purchases, ads or ad rewards.

## Route and input checks

The course uses a deterministic selector. Eight candidate orders compete on intensity changes, adjacent moving traffic and repetition across set boundaries. Each set visits all nine original families. Starting with set two, three of those families can take two additional forms each. Layouts have an entry lane, an exit lane, obstacles and a sequence of inputs. The verifier checks that sequence against the predicted contact windows before the pool publishes a wave.

Daily and ticket courses use distance to select the route pacing. Both ignore gear level and pre-run booster advantages. Daily courses reset at midnight in India. In normal play the 25-second warm-up still precedes the score-dependent ramp. Acceleration blends from 0.02 to 0.135 m/s² over 30 seconds after second 26. The speed limit is 36 m/s. The endurance check independently integrates that curve.

A four-slot input queue services horizontal and vertical gestures independently. A blocked second swipe waits up to 150 ms without suppressing a pending jump or roll. Pause clears pending input. Death, expiry and retry reuse one run ID.

## Saves and integration

The new passport is an optional field on the existing version-three journal. A missing field loads defaults. Invalid fields reject a slot. A successful run commit updates its statistics, scores, coins, gifts, XP and station progress together. Repeat completion of the same run is idempotent. Claims are bounded by day, week, season or a permanent achievement bit. The offline clock and local score are trusted. Use these results for casual comparison.

The default Android preset has no Internet permission. [Optional account setup](../services/rail-social/README.md) documents the separate service. It remains disabled without configuration.

## Verification

Use the project's pinned Godot 4.7.2 with an imported project. Run the original test list and these focused checks.

```sh
godot --headless --path godot --editor --quit
for test in rail_pass_test route_rhythm_test route_late_run_test rail_hub_test procedural_generation_test procedural_runtime_test endurance_runtime_test
do
  godot --headless --max-fps 60 --path godot --script "tests/$test.gd"
done
node --test services/rail-social/server.test.mjs
```

The 10,000-seed test certifies 100,000 waves. The additional geometric sweep covers 2,160 combinations. The late-route test holds board and jet activation in reserve and traverses all 15 layouts at the two speed limits. The endurance test follows the dedicated showcase for 72,000 ticks and tests 50 restarts. These are headless checks. A phone is still required to judge frame pacing, collisions by feel, actual photo capture and visual quality.

## Scope still open

The service has no multiplayer simulation, regional matchmaking, authoritative competition, live tournaments or community battles. Server-driven seasonal content, event-specific terrain hazards, push messaging, full menu translation and real-money billing remain outside this build. The special modes use the original Indian setting and its existing train, track and character assets.
