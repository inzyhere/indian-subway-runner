# Phase 02 — grounded rolling stock and Indian district depth

Base 059989a0d694fd27664f813b9dec538c65a33b78. User's real-life reference used solely for visual style comparison. No reference frames, protected artwork or audio copied. Existing CC0 / explicitly licensed train, market and environment art retained with existing provenance.

## Real measured issue and fix

The current exported full and mobile-LOD Metro models use actual zero-based wheel treads, not the pre-normalization 0.049-unit elevated tread previously assumed by the runtime. The old root placement left the tread buried 0.049 virtual game units below the authored track. `TrainGrounding.align_metro` measures the actual imported visual AABB, aligns its minimum Y with the track, and adjusts only its vertical scale to preserve the old authored top/collision envelope (3.052). The old model and route profiles remain unchanged. No physical railway measurements or real-world stunt recommendations.

The real authored rail-head mesh is 0.14 virtual units wide and reaches Y=.34; the pre-existing rail transform uses ±.52. The headless verifier reads the actual imported meshes and their transforms, checks both wheel contact bands, clusters low vertices by axles, and reports 24 cases:
- Six full and six LOD rolling stock models (Vande Bharat, Metro, WAP7, WDM2, ICF, LHB).
- Both normalized coach variants, with/without fictional ramp.
- Two four-car consists, each with the engine and 3 coaches.
All checked minima are .3400000, all have contact vertices over both rail bands. 8 clusters on each coach, Vande, Metro; 12 on engine. Metro top remains 3.052. Geometry observations are in-game fictional dimensions only.

## Runtime art

`TrainGrounding.attach` creates one extra batched shader plane per pooled train object, containing one broad underbody ambient shadow per car plus smaller soft patches at the measured low wheel locations. It uses one cached shared procedural shader (no source texture), no shadow-casting pass, no GI, layer 1, a distance cull, and a plane beneath rail heads so they remain visible. All geometry and transforms are allocated once during existing pool prewarm. No scene-tree insertion or node measurement during a run. No colliders, gameplay changes, new textures, lights or physics queries. Source mesh points are cached by mesh resource ID.

The station cartridge now correctly rests on the existing elevated platform rather than clipping below its floor. Three themed storefronts (chai, snacks, flower stall) vary small shelves/counter silhouettes and repetitions of the existing actual imported flower, chair, crate and cylinder meshes. Roadside stalls retain ground-level placement, imported tea stand and scooter. Farmland receives an existing flower asset; forest gets a batch of modest trim-sheet edge stones; connectors vary worn masonry strips. Existing route, 20-unit anchors, 21-art-cartridge count, terrain, original source licenses and no-runtime-instantiation rule unchanged.

## Integration (root owns main.gd)
```gdscript
const TrainGrounding = preload("res://scripts/world/train_grounding.gd")
# coach early-return branch, AFTER material/reflective layer assignment:
TrainGrounding.attach(node,coach.get_node("NormalizedImport"),kind)
# other train creation, AFTER legacy visual placement and rotation:
if kind=="metro":
    TrainGrounding.align_metro(visual)
# after RailFinish.apply(visual) and its layer assignment:
TrainGrounding.attach(node,visual,kind)
```
The shadow must be a sibling of the imported art, not scanned by RailFinish. Do not include it in model bounds used for support or hazard profiles.

## Verification and limits
Godot 4.8 local headless: train_grounding_test, district_depth_test, mobile_art_pipeline_test (386 gameplay pool nodes, 21 art cartridges and 197 recycles), indian_territory_test (11 seeded variants), station_geometry_test, train_geometry_test and visual_detail_test passed. Include both new tests in pinned 4.7.2 CI. Actual shader frame verification requires available Mobile Vulkan display; local Xvfb/display unavailable. No visual witness or real Android FPS claim.
