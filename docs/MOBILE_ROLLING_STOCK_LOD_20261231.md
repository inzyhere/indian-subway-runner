# Real mobile rolling-stock LODs

All six existing, attributed CC0-derived Indian rail models have new offline lower-triangle derivatives under `godot/assets/models/rail_island/lod_mobile/`. The original high-detail GLBs and their earlier UV-bake lineage remain unchanged. The baseline art is Rail Island Factory's CC0 generator geometry: https://github.com/rail-island/rail-island-factory at `000cb2c6d8b8cc2a6c90cf16e4f20e512b869167`; see [the CC0 dedication](https://creativecommons.org/publicdomain/zero/1.0/), `ARCADE_RAIL_TRAVERSAL_20261231.md`, and `runner-rebuild-execution.md` for the original lineage. All measurements here are fictional engine coordinates, not physical railway specifications.

| Actual imported variant | Source triangles | Mobile triangles | Reduction | Source bounds (X × Y × Z) |
|---|---:|---:|---:|---|
| ICF | 14,008 | 4,966 | 64.5% | 2.14 × 2.68 × 11.8 |
| LHB | 11,448 | 3,646 | 68.2% | 2.14 × 2.68 × 11.8 |
| Delhi Metro RS1 | 13,368 | 4,391 | 67.2% | 2.1909 × 2.7608 × 14.705 |
| Vande Bharat | 15,145 | 5,660 | 62.6% | 2.2331 × 2.8970 × 15.64 |
| WAP7 | 15,930 | 4,927 | 69.1% | 2.14 × 2.82 × 9.6 |
| WDM2 | 15,856 | 5,344 | 66.3% | 2.14 × 2.82 × 9.6 |

The desired ~4k triangles per train is a budget, not an excuse to destroy geometry. LHB is below 4k; the other five are 4.4–5.7k. Preserve recognizable silhouette, wheels and broad livery instead of claiming every model reached the target. Fine text, tiny bolted pieces, grilles and vent details can simplify at distance. Keep full-detail originals for prominent close views where appropriate; the compact ICF/LHB are available as actual multi-coach runtime wrappers, not stock boxes. The roof/ramp and collision/support authority must refer to the measured game profile independently of visual LOD.

## Offline production steps

1. Parse the existing triangle-soup GLBs, retain each original named semantic material and exact source constant vertex-color partition. Weld matching positions only within the same color group. Remove coplanar seams; never bridge color boundaries.
2. Preserve large roof/body shell components from destructive collapse. Retain wheels and ICF grille outlines; keep Vande Bharat cab glazing. Use bounded quadric collapse on other components. Omit selected tiny disconnected detail, and replace exact thin-box panels with their outward quad (the existing source materials are double-sided). Remove only triangles whose near outward hemisphere is blocked at every sampled point, with a conservative 8 cm fictional engine-space test.
3. Preserve scene node transforms, semantic material data and source paint palette. Refit tiny boundary drift to the exact source AABB; verify before and after. Recompute finite face normals and offline projected UV/tangent basis, and deduplicate vertices with *all* attributes equal, not position alone. No runtime mesh rebuild, texture loading, collider generation or material groups invented.
4. Scene wrappers can load the matching basename at `res://assets/models/rail_island/lod_mobile/<name>.glb`. All six retain the prior visual pivot/wheel plane and longitudinal orientation. Apply existing `RailFinish.apply` at setup and keep previously tested local transforms and source-fit collision dimensions. For distant cars, both LODs may be preloaded/prewarmed and switched by visibility or selected as a pool variant; never instantiate/import during a run.
5. Validate on physical Android with actual 3D camera, close-moving-train readability, frame budget and thermal/memory counters. Asset-space renders and triangle counts do not prove 60 FPS on Android.

## Reproduce and verify

From repository root with Blender 4.3.2, Python + NumPy, Godot 4:

```bash
blender -b -t 2 -P tools/art/build_mobile_train_lod.py -- godot/assets/models/rail_island
python tools/art/verify_mobile_train_lod.py godot/assets/models/rail_island
blender -b -t 4 -P tools/art/render_mobile_train_lod_review.py -- godot/assets/models/rail_island /tmp/rail-review
godot --headless --editor --path godot --import --quit
godot --headless --path godot --script res://tests/train_mobile_lod_test.gd
```

`LOD_PROVENANCE.json` records exact input + output SHA-256, original and emitted extents, triangle/material counts, and any small detail optimizations. The independent Python verifier checks byte hashes, actual indexed triangle counts, exact original node/material data and color palette subset, finite orthogonal normals/tangents, indices and precise AABBs. The Godot test loads actual imported PackedScenes, compares both variants' bounds, named surfaces and palette counts, validates real UV/normal/tangent arrays and calls the production `RailFinish.apply` to confirm each shaded surface is visible and receives a named PBR override. Independent verification passed, and Godot 4.8 local import test passed 356 checks with zero failures. The pinned project CI Godot 4.7.2 remains a separate gate. Two Blender/Cycles actual geometry comparison views were inspected. Binary alpha silhouette intersection-over-union across twelve original/LOD view pairs was 97.55%–99.82%; this verifies the outer framing at those angles only, not exact surface color similarity. Fine locomotive lettering and tiny roof vents intentionally simplify; these are not game render or device frame-rate claims.
