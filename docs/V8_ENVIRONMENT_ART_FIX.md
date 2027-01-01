# v8 environment and contact rendering

## Baseline evidence and limits

The v7 real rendered gameplay storyboard shows a pale low-contrast horizon,
shaded home actors, a coarse distant surface impression and a visually dark
underframe gap. The v7 train geometry already passes genuine per-wheel tests:
the rail-head elevation is .34 m and every tread lies on the same datum to
millimetre tolerance. Do not change validated coach dimensions or collision
surfaces just to address perceived floating. No newly paired current/target
clip was attached with the master-fix text; the target is consequently the
provided defect list and previous art direction, not a newly scored clip.

Six territory source JPGs previously used lossless uncompressed import and
disabled mipmaps. Their materials explicitly selected isotropic filtering.
This caused angle-dependent sampling/smearing and wasted memory. Other
PBR maps already used mipmaps/aniso and 1k/2k source data; preserve these.
The PBR source texture and license inventory remains
[Poly Haven CC0](../godot/assets/textures/mobile_pbr/PROVENANCE.json),
[terrain provenance](../godot/assets/textures/territory/README.md) and
[existing asset license manifest](ASSET_LICENSE_MANIFEST.md).
No new third-party downloads, source substitution, or proprietary art.

## Settings and art changes

- Mobile + Vulkan, directional 2048 atlas, soft medium, 2 splits, .22 split,
  40 m max distance, .82 fade and existing bias values remain. Single light.
- [rendering] textures/default_filters/anisotropic_filtering_level=3 (8x);
  ground/terrain and neighbourhood surfaces explicitly use anisotropic
  mipmaps. All six territory texture imports use GPU compression mode 2
  (ETC2, normal-map flag correctly set), mipmaps on. Existing ASTC high-quality
  PBR normal maps and ETC2 albedo/ORM maps remain. Godot selects one format per
  family based on compression quality; this is not a claim that the same
  texture has both format variants. Device texture support still needs QA.
- Default/medium render scale .90; adaptive frame-pressure fallback
  .90 → .85 → .75 → shadow range 35m → .67. Low/high remain .75/1.0.
  This is a modest clarity increase, not an assumed device FPS benchmark.
- Physical sky energy 1.0 rather than 1.65, turbidity 2.6 rather than 3.6,
  cool explicit ambient fill .52 and warm key 1.28. ACES exposure .94.
  Standard fog density .0012, aerial perspective .06, sky affect 0,
  sun scatter .035; restrained contrast/saturation grade. Compatibility
  profile retains Filmic and day/night variants, more shade fill, similarly
  lower haze. No Forward+, SSR, volumetric or extra real-time lights.
- Trim runtime box UV inset .015625 normalized: 16px for 1024, 32px for
  2048. Existing atlas source dilation is 8px for 1k and 16px for 2k;
  additional interior UV guard avoids sampling neighbouring cells. Imported
  mesh islands and their UVs are untouched.
- Pooled per-car contact multimesh still one draw, stronger broad underbody
  and local wheel shadows, visibility extends to 52m; receiver plane .139m
  is only .014m above the highest measured sleeper (.125m), below the .34m
  rail heads. No redundant decal nodes or runtime allocations. Runner
  contact shadow retains jump-height fade and support floor tracking
  with a stronger core. No altered gameplay contact logic or metal meshes.

## Verification

Godot 4.8 local headless import and three suites pass:
mobile_renderer_config_test (lighting contract), mobile_art_pipeline_test
(6 terrain import metadata and textures, anisotropy, adaptive scale,
three atlas sets, actual 21-chunk pool and 188 recycles),
train_grounding_test (2936 actual per-axle contact checks, 100 pool reuse
cycles, maximum absolute error 3.57628e-9 m; receiver plane measurement).
The repository's pinned 4.7.2 CI and genuine Vulkan render remain required.
No local raster/Vulkan device is available; no physical Android measurements
or new frame comparisons are claimed.
