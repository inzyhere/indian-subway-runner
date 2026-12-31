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

### P3 real car and seeded stationary-route witness

The first real passenger car is Rail Island's Vande Bharat white/blue end car, not the original generic box. It is CC0 model geometry (source: https://factory.railisland.com/model/proc-vehicle-ir-vande-bharat/ ; public source archive https://github.com/rail-island/rail-island-factory ; [CC0 dedication](https://creativecommons.org/publicdomain/zero/1.0/)). The source white/blue GLB was serialized from the official public model build, SHA-256 `1c4726f6a7a570de481b5fd158b54af32347ed9d6ea55796d5722b4552422161`. Modified with Blender 4.3 at uniform 0.68 scale and longitudinal rotation, retaining 15,145 triangles and vertex colours with four PBR material groups, not 85 independent mesh objects. The exact repository derivative SHA-256 is `41587c221ee6987c96e1bb2ad56551240bb5be0099ea89e360440dd84e57de76`. Rebuild using `tools/art/optimize_rail_island_car.py` with the original GLB and a destination file. This is publicly reusable model geometry, not an official railway endorsement. The geometry test confirms actual import, centre and 2.233 × 2.897 × 15.64m bounds; the train is raised 0.34m to rail-top height. The four groups are not a measured draw-call claim.

The route generator is seeded, distance-based and independent of cosmetics/frame rate/boost, with an empty 100m opening and 58m centres. Each wave has one stationary solid, adjacent-or-same unpowered witness lane, safe coin/reward lane and an explicit post-clear transition. The second wave presents the Vande Bharat car. Runtime creates the exact descriptor and rewards at absolute distances. Car collision length/width/height follows the measured asset; luggage uses separate overhead and side-post profiles. Tests replay 24 seeds at each of 15, 28 and 34m/s over 18 waves (72 replays, 1,296 waves) using the real motor and swept-volume math. This is a certificate for stationary one-obstacle wave sequences only, not arbitrary speed changes/moving trains/player decisions. Track geometry alignment, station art, final rig/animation, moving gameplay capture, and physical performance are still outstanding.

### P4 station vertical-slice visual pass

The three gameplay lanes now have independent pairs of rail heads/feet at lane centre ±0.52m (the Vande Bharat source tread alignment after .68 scale), and 48 sleepers per lane, batched into three MultiMesh nodes per 36m segment. Existing authored rail/sleeper geometry and materials are reused, with accurate rail top and segment endpoints verified. The headless dummy renderer reports identity instance transforms, so the pure test validates the exact submitted transform list and the Xvfb rendered job reads actual renderer transforms.

The new chai stall is the publisher's CC0 [Mint Indian Tea Stall](https://mint.gg/free-3d-models/indian-tea-stall), original direct GLB SHA-256 `d1ef90858bdaefec75d5fa94e9d71a891bbe032b0add56dbe086f914e7c035eb`, modified in Blender to 7,606 triangles (from 19,016), three 512×512 textures, source proportions retained. Repository derivative SHA-256 `9530471e74322d589cf16c9e3133dfb7223e7fea46807ec97f5f54027946f023`; rebuild script `tools/art/optimize_mint_tea_stall.py`. It replaces the existing generic counter and sits on the platform, outside the collision corridor. The original and decimated render were visually compared before integration. No exact real station is represented by the layout. The station uses a procedural sky, daylight/warm lighting, later yard/bridge palettes, refreshed camera framing and existing authored platform/canopy architecture. This remains a work-in-progress visual slice with legacy character rigs, not final art approval.

The preview harness uses seed 421337 and applies the real route witness through the same motor without immunity, recording six timestamps plus a 30-second silent moving capture under the pinned renderer. A separate headless actual Main scene replay covers 1,800 physics ticks, verifying active chase, trains, coins and no loss of chase gap. Headless software checks do not verify Android performance or final rendered appearance. The dedicated capture workflow publishes **development preview only**, no APK.

**First actual render finding:** the verified 30-second capture at commit 5622df8 revealed an unacceptable centre-lane occlusion and washed-out white railcar. The previous high camera at y=4.45 was too close to the existing contact wires (y=4.325–4.375) and the lighting/fog was excessive. This is not accepted visual quality. The correction lowers the camera below the wires, increases near clipping, refocuses on the character and reduces direct and ambient light and fog. A new actual render must demonstrate that the centre lane and blue livery are visible; these adjustments are hypotheses until checked. Replacement rig work is independent and still pending.

**Second actual render finding:** corrected capture e0958148 restored the complete middle track and central player. However, the train's initially optimized vertex-colour-only livery still rendered washed white and the outer-lane player was clipped. The CC0 car now uses an explicit 12-material semantic PBR palette (including distinct blue stripe, blue doors, dark glazing, pale body and charcoal undercarriage, instead of relying on a vertex-colour-only shader). It retains 15,145 triangles and identical world bounds, source unchanged. New derivative SHA-256 `cd0855894c8dc875a3458b36068cdae00e8fd3ad5d333fef708d151e3e95e263`; conversion script `tools/art/optimize_rail_island_car_palette.py`. It supersedes the four-bucket derivative's binary; the original conversion remains reproducible. The parked car's nose now faces the approach. Camera follows 65% of the runner's lateral motion and looks further into the occupied lane so both edge lanes remain in frame. These appearance fixes need another actual render. No claim of final art.

### P5 — genuine skinned character candidates

The legacy rigid primitives are no longer instantiated for the runner or pursuer. The new fictional clothed models use actual 62-bone skeletons (15,646 and 18,794 triangles). Source and derivatives are documented in `godot/assets/models/quaternius/README.md`. The owner's privately retained chosen models are unrigged; the youth source is seated and untextured, the detective source is extremely dense and likeness clearance is not established. These assets are original licensed alternatives for testing, not an assertion that the owner has approved the replacement look.

Measured Blender deformed runner poses at 39 uniform samples per clip: standing/locomotion maximum 1.85m in unscaled source; during slide frames 5–32 the max is 1.044m and min -0.007m. With the 0.93 visual scale and 0.11m foot reference, the low pose is below the 1.145m overhead; the conservative swept collision envelope uses 1.10m only when both endpoints are in that measured interval, otherwise 1.85m. This is a gameplay envelope, not per-triangle collision. Jump height derives from the motor, not imported root translation. Non-loop action pose time is driven by fixed physics ticks; idle/run/walk loop. Tests sample actual changing bone poses and fixed-time slide/jump transitions. The 30s witness capture now performs a jump and slide in the empty opening before exercising lane routing; those actions do not add immunity. Visual inspection of the actual renderer is still required prior to APK or final art approval.

### P6 — pause, settings, and crash-tolerant local progress

Godot's app-private `user://` now holds two versioned JSON progress slots via `scripts/save/progress_store.gd`. Each envelope includes schema version, monotonic generation, exact serialized payload and SHA-256 integrity hash. The inactive slot is written to a same-directory staging file, flushed, closed, verified, renamed and read back, without touching the active valid copy. Loader selects the newest valid generation, ignores incomplete staging, falls back to an older valid slot, and refuses overwrites when both copies are unreadable or a valid newer schema exists. This is corruption detection, not a fraud-proof wallet or a cross-device backup; filesystem power-loss guarantees depend on the platform. No per-frame writes. Only completed runs and explicitly changed settings persist; unfinished runs are not resumed across process death.

Pause button/Escape or Android focus loss/background pauses physics, world movement, pending gestures, active voice/music/effects and locomotion. Foreground never auto-resumes; user must choose Resume. Independent music/effects settings and best score/distance are visible; capture and test sessions cannot touch real progress. HUD margins respect valid display safe-area intersection. The pinned tests exercise actual Main pause, resume, duplicate finish, save/reopen, corruption recovery and newer-version protection. Device inset/touch behaviour and power-loss behaviour still require physical verification.

### P7 — Delhi Metro and lived-in station surroundings

The Rail Island DMRC RS1 end car is the actual CC0 model from the curated pack, [source](https://factory.railisland.com/model/proc-vehicle-dmrc-rs1/). Original SHA-256 `0a7e54bd522d36ca39791aab6b4acb67e4792e3ba97a628637083a92c9697d99`; derivative `953d36f08d201712b5bb131a3c8109378bf0e1064c01885cbf58adf58fe9c3f5`. Blender script `tools/art/optimize_rail_island_metro.py` centers the longitudinal extent, scales uniformly .68, and consolidates 80 original mesh objects into eight explicit silver/red/black PBR groups, 13,368 triangles. Measured game bounds 2.191m wide × 14.705m long × 2.761m high; the .291m root offset places the source wheel tread at rail height .34m. It appears from wave four and uses its own extent and collision profile; replay witness still covers the same 24 seeds × 3 speeds × 18 waves. This is stationary route art, not a real railway simulation.

Three curated CC0 Mint buildings form a deterministic fictional neighbourhood, outside the track/platform corridor, with six recycled variants and range-limited drawing. They are lower-poly textured scenery, not photos or an exact real location.

| Original source | Original SHA-256 | Derivative SHA-256 | Triangles |
|---|---|---|---:|
| [Indian Market Shop Row](https://mint.gg/free-3d-models/indian-market-shop-row) | c97de1c9d96e3bbcd375232216d7a869cc4c47d97e02edc6d0f0992f284ef86f | 8abfffce8899a1fdf12e4dd924b635f5d104127bd0c529bcd6445bbe8a155a16 | 7815 |
| [Indian Apartment Building](https://mint.gg/free-3d-models/indian-apartment-building) | bba22fa80c28e250fd537472c1c9c2e807d81739810158bd3fd51ebf2a2d3001 | 5adf46061c738fa29a31be053e734096228fc67efbf63019c2f0312f2460d56a | 7559 |
| [Indian House](https://mint.gg/free-3d-models/indian-house) | fdcf697ffabd742d96613b3860b253da6c0b8fab33ff62fa4e81541482f6c5e8 | 8b0619da908ae59d17dbce3f8f259fb6a061157e403209c589d4136a1571c43f | 7672 |

Three 512px textures per building; script `tools/art/optimize_mint_neighbourhood.py`. Real asset renders inspected and actual imported bounds tested for clearance, ground contact and segment seam. Existing platform signs receive original bilingual fictional station text using the OFL-licensed Noto Sans Devanagari font stored with its license. Sleepers now use concrete grey. Updated compact HUD uses gold/dark hierarchy, hides inactive power status and removes the continuous instructions after initial four seconds. The actual rendered 30-second preview is required again; frame rate, thermal, and physical Android performance are still unverified.

### P8 — art review corrections

The P7 captured gameplay demonstrated both distinct rail cars, real animated runner and bilingual textured surroundings, but the bright flat surfaces and thick legacy overhead line were distracting. Rebuild 3 contact-wire runs per track segment with thinner measured source geometry, correct lane centering and seamless length. Tune the camera closer/lower and tighten FOV (outer-lane projection checks), strengthen warm directional shading instead of overexposed flat texture lighting, and use partially metallic/emissive golden coin materials with a vertical rotation. These are renderer-driven corrections; actual screenshot review and physical Android profiling remain mandatory.

### P9 — platform life, bounded crowd
Two actual CC0 skinned character derivatives add visible platform life, with a chai seller only beside the installed counter and a railway worker walking within a 2.88 m path on the opposite platform. Six permanent actors across three station chunks, at most four visible/ticking; manual animation only in nearby chunks, no collision bodies, no NPC obstacles or weapons, reuse across chunk recycling and reset. The regression tests verify actual skeletons, visible idle/walking actors, changing skinned poses, bounded paths and frozen pause; both headless and actual renderer capture are required. Asset lineage and exact hashes in the Quaternius asset README.
