# V10 mobile graphics: projection, real rail contact and clarity

## Diagnosis (source inspection; no missing-video frame claims)

The V9 source already had mobile Vulkan, ACES, 8x anisotropic sampling for track PBR, physical sky, fixed reflection probe, 2048 shadow atlas, per-axle contact datums and prewarmed rolling-stock pools. Merely repeating those settings would not solve the residual reported appearance. The remaining concrete render faults/risks were:

- The old translucent player shadow plane could extend beyond a roof edge, creating a visible detached slab. Train shadow quads could also read as flat hovering dark strips even when actual wheel tread is grounded.
- The mixed import policy used ETC2 for prominent ballast/concrete/rail/coach albedo; normal maps were already ASTC. Downscaling to 0.75 before reducing far-shadow distance could unnecessarily blur geometry and textural silhouettes under GPU pressure.
- Haze, bright ambient surfaces and muted horizontal gradients could weaken grounding. Atmosphere is now restrained; no bloom, post-process blur, temporal accumulation, or new realtime light.

## Code and scene hierarchy

- `godot/scripts/world/projected_contact.gd`: shared original 64px soft masks, thin Decal AABBs, projection cull layer 4 (bit 8), 4-train global budget with 2 actor decals (<= 6 total). No nodes or textures allocated during a run. Compatibility uses the prior quads instead.
- `contact_shadow.gd`: existing runner/pursuer MeshInstance3D binding kept; on Mobile child `ProjectedSupport : Decal` projects onto ground, coach roof, ramps and deck. Root follows support Y and shrinks/fades by jump height; no new gameplay colliders. Deck and actual support share layer 4; actors do not.
- `train_grounding.gd`: every pooled train root owns the already-existing `TrainGroundContact : MultiMeshInstance3D` and, Mobile only, child `ProjectedUnderbody : Decal`. Existing per-wheel fallback remains effective for nonselected trains; the four selected closest train roots have reduced quad opacity to prevent duplicate over-darkening. The selection is fixed-capacity; nearest train *extent*, not origin, determines membership. Renderer-visible AABB intersects ballast/sleeper receiver volume instead of balancing a flat quad at wheel height.
- `railway_surfaces.gd` and `aligned_track.gd` tag actual ground, sleepers and platform receiver geometry. Vehicle, fictional ramp and bridge mesh layers are added during pool build without altering original reflection layer. Main physics uses the existing support/swept-contact solver; visual decal code never decides whether a player can jump or collide.
- `rail_datum.gd` retains a **fictional game-art** per-wheel contact plane at 0.34 units. `train_grounding.gd` validates every axle/side using actual referenced mesh vertices, not a car AABB alone. Invalid imported geometry emits an error; no silent floating fallback. This is a videogame design datum, not real railway dimensions.

## Inspector / Project Settings

| Control | Value |
|---|---|
| Rendering > Renderer > Rendering Method | Mobile |
| Rendering > Rendering Device > Driver (Android) | Vulkan |
| Rendering > Textures > VRAM Compression > Import ETC2 ASTC | On |
| Rendering > Textures > Default Filters > Anisotropic Filtering Level | 3 = 8x |
| Rendering > Textures > Default Filters > Use Nearest Mipmap Filter | Off (trilinear) |
| Rendering > Textures > Default Filters > Texture Mipmap Bias | 0 (FXAA/scaling engine bias retained) |
| Rendering > Anti Aliasing > Quality > Screen Space AA | FXAA |
| Rendering > Anti Aliasing > Quality > MSAA 3D / TAA | Off |
| Rendering > Lights and Shadows > Directional Shadow > Size / Soft Shadow Filter Quality | 2048 / value 2 |
| DirectionalLight3D > Light Energy / Color | 1.35 / warm (1,.90,.78) |
| DirectionalLight3D > Directional Shadow > Mode / Split 1 / Max Distance / Blend Splits | 2 splits / .22 / 40 / false |
| DirectionalLight3D > Shadow > Bias / Normal Bias | .03 / 1.0 |
| DirectionalLight3D > Directional Shadow > Fade Start | .82 |
| Environment > Tonemap > Mode / Exposure / White | ACES / .94 / 1.8 |
| Environment > Ambient Light > Source / Energy / Color | Color / .52 / (.78,.82,.89) |
| PhysicalSkyMaterial > Turbidity / Radiance Size | 2.25 / 128 sky |
| Environment > Fog > Density / Sun Scatter / Aerial Perspective / Sky Affect | .00075 / .02 / .06 / 0 |
| Environment > Adjustments > Contrast / Saturation | 1.09 / 1.04 |
| ReflectionProbe > Update / Size / Max Distance / Shadows | Once / (18,10,35) / 35 / Off |
| Player Decal > Size / Normal Fade / Cull Mask | (1.4,.38,1.16), jump-spread varies X/Z / .55 / layer 4 |
| Train Decal > Size Y / Upper Fade / Lower Fade | .32 / 0 / 0 |
| Decal > Distance Fade | On, from 25 units across 8 units |

These are code-assigned inspector equivalents; edit the owning scripts rather than duplicate inspector-created lights or materials.

## Texture / mobile memory policy

- Existing Poly Haven CC0 maps reused; authored albedo maps 1K for repeating materials, trim-sheet bases 2K, normal and packed ORM 512–1024, with original 16–32 px atlas dilation. Ground and rail materials use anisotropic mipmap filtering; all prominent base maps have explicit mipmap generation.
- Ballast, concrete, rail steel and coach paint albedo now use importer Compress > Mode = VRAM Compressed, High Quality = true, which generates ASTC on mobile and BPTC on desktop. Other base/ORM maps remain ETC2 to contain cost; normal maps already selected high quality. No 4K unique textures or unverified sharpening filters.
- Godot does **not** promise an automatic alternate ETC2 variant for every ASTC import. For a problematic device make a separate tested ETC2 export without touching the canonical source, using the staging helper:
  ```sh
  python tools/art/prepare_etc2_fallback.py godot /tmp/runner-etc2-project
  godot --headless --path /tmp/runner-etc2-project --editor --quit
  godot --headless --path /tmp/runner-etc2-project --export-debug Android /tmp/Runner-ETC2.apk
  ```
  Use the same normal signing workflow and verify the specific APK/device. No alternate APK is represented as built by this instruction alone.
- Quality pressure fallback now first lowers the expensive distant shadow range to 35 before dropping sampling below 0.85. Downscale steps 0.90,0.85,0.80,0.75,0.67; recovery restores resolution in small increments before distant shadows. All tiers are visual only. Actual 60 FPS/thermal limits require phone profiling.

## New real downloadable asset

| Asset | License/source | Project location | Mobile result |
|---|---|---|---|
| Indian Auto Rickshaw, Mint catalog | [CC0 1.0, source page](https://mint.gg/free-3d-models/indian-auto-rickshaw) | `godot/assets/models/mint/indian-auto-rickshaw-mobile.glb` | 3,600 triangles from 19,616, one material, three 512px-max PBR textures, original UVs/normals/tangents, normalized wheel-foot plane; 822,532 bytes |

License/hash/offline Blender recipe: [provenance](../godot/assets/models/mint/INDIAN_AUTO_RICKSHAW_PROVENANCE.md). Godot import retains compressed embedded textures (Basis Universal) and disables automatic mesh LOD generation for this already-decimated car; the existing fixed-pool actor uses anisotropic mipmaps. Source is the existing released model, not newly generated content; catalog identifies its origin and CC0 grant. One model replaces a generic pickup in each existing road-overpass traffic group, plus one parked roadside anchor. No railway-station traffic, no extra moving nodes, no collision geometry.

## Verification

Use Godot headless tests: `mobile_renderer_config_test`, `train_grounding_test`, `train_geometry_test`, `train_mobile_lod_test`, `mobile_art_pipeline_test`, `visual_detail_test`, `indian_territory_test`.
- Grounding measured **2,936 axle checks**, maximum delta 0.00000000357628 virtual units, 100 real pool reuses; deliberate lifted wheel must fail. Tests include Mobile projected-contact cap and actual receiver AABB intersection.
- Actual LOD assets: 358 checks passed; no authored rolling-stock livery or tread geometry replaced by white boxes.
- 21 foreground cartridges prewarmed, 191 recycles in art pipeline regression; no mid-run instantiation added.
- Runtime capabilities in headless do not establish real rendered decal fidelity. The required Mobile Vulkan capture still must inspect shadow seams, roof transfer, bright vs shaded coach texture clarity, and city prop placement. Instrument 15+ min run on the user's Android at native refresh; target median/p95 frame times near 16.67ms, no sustained >33ms cluster, thermals stable, no visible decal flicker, no missing albedo/normal maps. Do not claim 60 FPS from headless or software Vulkan.

Primary references: [Godot 4.4 Decal properties/limits](https://docs.godotengine.org/en/4.4/classes/class_decal.html), [Using decals](https://docs.godotengine.org/en/stable/tutorials/3d/using_decals.html), [Godot texture import guide](https://docs.godotengine.org/en/latest/tutorials/assets_pipeline/importing_images.html), [Godot 4.5 ProjectSettings](https://docs.godotengine.org/en/4.5/classes/class_projectsettings.html), [Poly Haven CC0 license](https://polyhaven.com/license).
