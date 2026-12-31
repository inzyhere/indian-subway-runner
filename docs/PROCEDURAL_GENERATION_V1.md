# Procedural generation v1 — ordinary run variety

Device testing of v6 showed that its seeded decoration shuffles did not change the opening station or train formation, and the macro pattern type was always `index % 9`. This is not a reimplementation of any proprietary game's generator. It is a versioned, inspectable, original selector built on the existing licensed game art and certified virtual gameplay patterns.

## Run descriptor and continuity

`godot/scripts/world/run_generation.gd` defines generation version 1 and stable 31-bit seed streams for the opening station, train formation, pattern bag and pattern-specific lane decisions. Normal preview selection draws a new seed that does not repeat any of the last three committed station or formation IDs. Explicit seeded QA resets bypass history, reproducing a descriptor with the seed alone. The history list is optional additive v3 save metadata; its validation and normalization handle old saves without a new save format. The exact preview descriptor is stored inside the existing run receipt transaction, not at preview time or by a second save.

The eight fictional station identities prewarm structural/palette decisions from the existing platform, canopy, facade and neighbourhood art:

| Station | Canopy | District | Preferred exit |
| --- | --- | --- | --- |
| Chai Chowk | both | market, homes, apartments | road |
| Metro Nagar | both | commercial/urban | connector |
| Gulmohar | west | homes/apartments | connector |
| Anajpur | east | rural homes | farmland |
| Karkhana | both | sparse commercial | road |
| Sahya Ghat | open | sparse homes | connector |
| Nadi Road | west | market/homes | farmland |
| Lal Bagh | east | mixed district | road |

Canopy meshes and corresponding gutter batches are selected together; platforms and story staging keep fixed surfaces. Bilingual boards update to the fictional identity. Existing material textures are shared, and tint objects are prepared during world creation. No new external content, licensing or paid resource is introduced.

The eight initial formations in `intro_course.gd` combine the existing express/Metro/engine meshes, different side-lane distances, and moving-stock ratios. They keep the center training skill checks and alternate lanes usable. A formation is reserved as a whole before any item is published; there are no allocations during a run.

## Endless generation

```
version + seed -> station / formation -> exact preview / receipt
              -> seeded nonrepeating nine-pattern bag -> certified macro
                                                      -> pool reservation
                                                      -> publish / clear connector
              -> independent scenery transition stream -> ordered prewarmed segments
              -> independent population stream -> contextual far scenery
```

Every bag includes all original macro types once, with immediate repetition prevented across bag boundaries. The previous A gift frequency (one per two bags) and H gifts, magnet, coins, speed curve and certified pattern geometry are preserved. The existing conservative standing-lane witness determines the next entry/exit lane. `RoutePlanner.commit_ready` advances the authoritative cursor only after the runtime publishes the entire requested wave. If the pool cannot reserve all items, the runtime publishes no partial wave, commits the empty connector distance, retains the entry lane and generates the next macro from that lane. Such fallbacks are diagnostic failures for tests, not a reason to freeze the game or instantiate more nodes.

The 13 terrain chunks still use one authoritative track grid and one bounded set of prewarmed scenery. The new transition graph constrains stations, cultivated areas, woodland, gorge/bridge and road modules, with a neutral connector bridging otherwise incompatible terrain. A bounded weighted backtracking search selects the next compatible ordering, validates the entire cyclic seam sequence before moving nodes, and only touches eligible off-camera positions. Unchanged valid ordering is the fallback. Scenery selection has its own seeded RNG, separate from the contextual decoration/animal traffic placement RNG. Per-node deferral bounds protect geographic variety over time. Existing wildlife, worship buildings and vehicle context constraints remain intact.

### Debugging

Use explicit `game._reset_run(false, seed)` or `game._begin_chase(seed)` with the capture witness disabled to reproduce an ordinary seeded run. `game._generation` includes version, seed, station, formation, and showcase flag; a seed with matching motor inputs/speed trace makes route decisions reproducible. This change does not record every player input or promise a serialized video playback mechanism. The existing deliberate showcase mode remains fixed to the original intro and macro ordering for repeatable traversal video tests; it is not the normal route generator.

## Verification and limitations

Local Godot 4.8 headless:
- 10,000 seeds, 100,000 macro certificates, 411,728 checks passed; 9,865 distinct nine-pattern bags.
- Eight actual station layouts and all eight actual opening formations inspected by runtime assertions.
- 100 actual successive run resets verify durable history receipt and no repetition of the last three variants, reusing the same 386 gameplay pool.
- Actual normal mode physics: eight seeded 1,800-tick runs (14,400 total) using the production motor and conservative witness, no premature terminal state, zero reservation fallback or exhaustion; peak 105/386.
- Original legacy deterministic showcase still traverses train roofs and a bridge and gathers expected coins. Existing territory test passes 13 distinct connected seeded arrangements and long-run scenery reuse. Existing progression, district, station, pool and mobile art tests pass.

The new tests are `godot/tests/procedural_generation_test.gd` and `godot/tests/procedural_runtime_test.gd`. Run via the repository's standard headless Godot test commands. The 4.7.2 pinned CI and physical Android quality/frame-time review remain required. No physical device 60 FPS claim is made. Station variation deliberately reuses the existing modular environments; it is eight themed fictional platform compositions, not eight newly modeled real-world Indian stations. Full additional metropolitan/industrial/mountain mesh packs and full player input recording are separate expansion opportunities, not implied by the seed certificate.
