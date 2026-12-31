# Real mobile rolling-stock LODs

All six existing, attributed CC0-derived Indian rail models have new offline lower-triangle derivatives under `godot/assets/models/rail_island/lod_mobile/`. The original high-detail GLBs and their earlier UV-bake lineage remain unchanged. The baseline art is Rail Island Factory's CC0 generator geometry: https://github.com/rail-island/rail-island-factory at `000cb2c6d8b8cc2a6c90cf16e4f20e512b869167`; see [the CC0 dedication](https://creativecommons.org/publicdomain/zero/1.0/), `ARCADE_RAIL_TRAVERSAL_20261231.md`, and `runner-rebuild-execution.md` for the original lineage. All measurements here are fictional engine coordinates, not physical railway specifications.

| Actual imported variant | Source triangles | Mobile triangles | Reduction | Source bounds (X × Y × Z) |
|---|---:|---:|---:|---|
| ICF | 14,008 | 5,590 | 60.1% | 2.14 × 2.68 × 11.8 |
| LHB | 11,448 | 4,266 | 62.7% | 2.14 × 2.68 × 11.8 |
| Delhi Metro RS1 | 13,368 | 5,015 | 62.5% | 2.1909 × 2.7608 × 14.705 |
| Vande Bharat | 15,145 | 6,143 | 59.4% | 2.2331 × 2.8970 × 15.64 |
| WAP7 | 15,930 | 5,287 | 66.8% | 2.14 × 2.82 × 9.6 |
| WDM2 | 15,856 | 6,278 | 60.4% | 2.14 × 2.82 × 9.6 |

## v7 device-test correction

The v6 ground check used a car-wide minimum and masked individual lifted wheels. The independent source review measured up to 16.4 mm of authored Vande Bharat tread gap, up to 11.8 mm in Metro, and roughly 38.4 mm in generated Vande Bharat geometry. Some generated LOD levels removed lower contact geometry entirely. Those are graphics-space measurements, not physical railway dimensions.

The new offline optimizer protects **complete measured wheel components** from quadric collapse and occlusion pruning while still pruning unrelated geometry. All six originals are byte-for-byte unchanged. The rebuilt authored mobile variants preserve every source tread at zero height (56 measured per-side contacts across the six vehicles); the actual indexed geometry, not unused vertices or car-wide bounds, is tested. The six compact models reduce source geometry by 59.4–66.8%. The desired ~4k triangles is a budget, not reached by every vehicle; retaining visible wheel surfaces is preferable to a falsely grounded silhouette. In v6 the standalone train, metro and locomotive pool used full-detail GLBs; v7 uses the verified authored mobile variants, including consistent coach and multi-coach formations.

The 12 tracked GLB import settings explicitly disable engine-generated LOD decimation on this small set of measured wheels/cars only. The original source models remain suitable for offline comparison. Other environment/character LOD configuration is unchanged.

`rail_datum.gd` is the shared 0.34 rail-head height, ±0.52 rail offset, and source axle-coordinate table. `train_grounding.gd` measures the minimum **referenced** vertex separately in each axle/side rail window after transforms, using exact shadow positions and a ±0.003 tolerance. It aligns the complete rolling-stock root to this datum while preserving the Metro collision-profile top. This is a graphics-only convention: support, roof, hazard and collision geometry remain independent. Pool clones cache only immutable startup reports; the runtime test recomputes actual geometry after each reuse. Spawn resets height, orientation and scale.

## Offline production steps

1. Parse the existing triangle-soup GLBs, retain each original named semantic material and exact source constant vertex-color partition. Weld matching positions only within the same color group. Remove coplanar seams; never bridge color boundaries.
2. Preserve large roof/body shell components from destructive collapse. Protect complete measured wheels from all collapse/prune and retain ICF grille outlines; keep Vande Bharat cab glazing. Use bounded quadric collapse on other components. Omit selected tiny disconnected detail, and replace exact thin-box panels with their outward quad (the existing source materials are double-sided). Remove only triangles whose near outward hemisphere is blocked at every sampled point, with a conservative 8 cm fictional engine-space test.
3. Preserve scene node transforms, semantic material data and source paint palette. Refit tiny boundary drift to the exact source AABB; verify before and after. Recompute finite face normals and offline projected UV/tangent basis, and deduplicate vertices with *all* attributes equal, not position alone. No runtime mesh rebuild, texture loading, collider generation or material groups invented.
4. Scene wrappers can load the matching basename at `res://assets/models/rail_island/lod_mobile/<name>.glb`. All six retain the prior visual pivot/wheel plane and longitudinal orientation. Apply existing `RailFinish.apply` at setup and keep previously tested local transforms and source-fit collision dimensions. The prewarmed pool uses the vetted authored mobile variants, with no engine-generated decimation on these rail assets. No runtime reimport/instantiation during play.
5. Validate on physical Android with actual 3D camera, close-moving-train readability, frame budget and thermal/memory counters. Asset-space renders and triangle counts do not prove 60 FPS on Android.

## Reproduce and verify

From repository root with Blender 4.3.2, Python + NumPy, Godot 4:

```bash
blender -b -t 2 -P tools/art/build_mobile_train_lod.py -- godot/assets/models/rail_island
python tools/art/verify_mobile_train_lod.py godot/assets/models/rail_island
blender -b -t 4 -P tools/art/render_mobile_train_lod_review.py -- godot/assets/models/rail_island /tmp/rail-review
godot --headless --editor --path godot --import --quit
godot --headless --path godot --script res://tests/train_mobile_lod_test.gd
godot --headless --path godot --script res://tests/train_grounding_test.gd
```

`LOD_PROVENANCE.json` records exact input + output SHA-256, original and emitted extents, triangle/material counts, and any small detail optimizations. The independent Python verifier checks byte hashes, actual indexed triangle counts, exact original node/material data and color palette subset, finite orthogonal normals/tangents, indices and precise AABBs. The Godot test loads actual imported PackedScenes, compares both variants' bounds, named surfaces and palette counts, validates real UV/normal/tangent arrays and calls the production `RailFinish.apply` to confirm each shaded surface is visible and receives a named PBR override. The new independent verification checked exact baked source axle positions and all 56 contacts in indexed geometry with zero measured gap. The local Godot 4.8 import and material validation passed 358 checks. The ground regression measured 2,936 individual transformed contacts, max vertical error <4×10⁻⁹ units, across original/mobile assets, both directions, normalized coaches, consists, and 100 actual game-pool reuses. It also verifies actual imported mesh LOD data is empty and deliberately raises a single wheel while leaving the legacy AABB minimum valid; the new check correctly rejects it. The pinned Godot 4.7.2 full CI and physical Android performance are separate gates. Historical v6 Blender/Cycles silhouette measurements are not claimed for the new geometry.
