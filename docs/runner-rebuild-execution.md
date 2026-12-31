# Indian Subway Runner: combined implementation register

Baseline: main at 7e6a35dfc5266f9706fdf5f6007c7c97a7d2720e.
Owner approved implementation on 2026-12-31. These are staged milestones, not release claims.

## Select the stronger evidence

The 91-page Codex report inspected the curated ZIP and current source; the 17-page Gemini report could not access the ZIP and is useful for device-oriented budgets and alternatives. Adopt Codex's 60 Hz step, real-position swept contact and conservative route witness model. Use Gemini's visual direction, 30/60 fps targets, LOD and atlas budgets, with physical profiling before choosing mobile rendering. Keep Godot 4.7.2 and Compatibility as the canonical build; local 4.8 headless checks do not replace pinned CI or phone measurements.

1. Story/voice event slots, run roles and retry ownership (this change).
2. Deterministic input/motor + collision and route spacing; use measured art bounds and test reachable joins. No gameplay rewards before terminal hazards.
3. Save/state contracts, safe-area UI and pause.
4. Art-first vertical slice: one fictional Maharashtra station. Existing GLBs are legacy placeholders, not approved final art. Selected boy is seated with no UV/rig; selected detective is 349k triangles unrigged and likeness rights unresolved. Do not redistribute raw restricted art. Build licensed/original rigged hero and detective, approved modular rails/trains and cohesive lighting, then show actual gameplay for owner review.
5. Multi-biome routes, animation transitions, pooling, audio ambience, replay/thermal tests, no paid cloud services.
6. APK only after visual review and actual source/Android verification; public distribution requires cleared rights.

## Story and voice intake

The youth runs ahead; the senior detective pursues. Game start, first station, chapter 2–5 transitions, visible train warning, pressure gain and caught events map to original, stable caption IDs in `scripts/audio/story_voice.gd`. A higher-priority warning interrupts lower speech, no replay queue; PA group spacing is 40 seconds; retry clears cues. Music ducking is 5 dB only while the optional voice clip plays.

Sony LIV identifies CID as its programme; Sony Pictures Networks operates a separate [licensing service](https://www.sonypicturesnetworks.com/networks-licensing). No actual programme meme MP3 has been cleared for this repository. Do not rip, upload or bundle a TV audio/score or actor imitation. An owner-supplied, properly cleared MP3 can be matched to the exact event ID after an audible and provenance review. The approved path is `res://assets/audio/story/<cue-id>.mp3`; absence deliberately leaves the original caption. Existing voice prototype files in the owner's private archive are not authorized public assets. Desktop debug preview only accepts five fixed PA IDs from `user://story-voice-preview/` with `--private-story-voice-preview`. It never exports those files or downloads anything; Android does not use this preview mode. These are synthetic original PA lines, not CID voices.

| Event | ID |
|---|---|
| Start chase | case_intro |
| First platform | platform_seven |
| Express clue | express_coach |
| Chai Chowk | next_station |
| Night yard | night_yard |
| Bridge | bridge_ahead |
| Oncoming train warning | incoming_train |
| Detective gains | gained_ground |
| Captured | caught |

Current story implementation is a transitional adapter, not complete narrative state/pause, biome-aware event routing or final audio mix. Models still use old rigid animation; correct roles are not the final rig. Tests check runtime wiring and private MP3 decoding when available. Private samples stay outside the checkout. Local sound intelligibility and handset performance remain unverified.

## Tests

Run the import then `godot --headless --max-fps 60 --path godot --script tests/story_voice_test.gd` and `godot --headless --max-fps 60 --path godot --script tests/story_integration_test.gd`. Integration disables presentation audio to avoid conflating headless dummy audio with gameplay. Test scripts are excluded from Android exports.

### P2 movement and contacts (initial runtime integration)

The runtime now advances movement, distance, effects and contact checks in a 60 Hz physics tick. Touch uses one primary pointer and DPI-normalized early drag recognition; later fingers do not enqueue actions. Releases and focus loss clear ownership. The motor uses damped lateral movement, ballistic jump, fixed-duration grounded slide and buffered fast fall. Contacts sweep actual previous/current feet positions versus moving hazard bounds; solids sort before rewards only at equal contact times, and a caught run stops subsequent rewards. Routes use conservative single-obstacle stationary waves with 2.2/1.9 s spacing; rewards no longer accelerate chapter difficulty. This is **not** a full multi-chunk reachability certificate: geometry profiles, complete deck/overhead side-post contacts, input edge guards, save/pause, moving trains, advanced powerups, safe prize routing, pooling, interpolation and visual validation remain to be implemented. No capture immunity remains. The physics test harness exercises the actual Main scene alongside independent motor/gesture/sweep tests.
