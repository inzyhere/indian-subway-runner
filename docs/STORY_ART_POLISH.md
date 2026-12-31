# Story art direction: mobile visual polish

Base: f6732241783e4d0d054058ed70960ae2d4a862ef. Reference reviewed at 3-second intervals from the owner-provided video (visual direction only; no frames or copyrighted media copied). Target warm sun, restrained haze, worn stone, layered foreground, recognizable Indian architecture; retain established fictional railway layout and existing route physics.

## Changed
- Mobile single sun: warm light (1, .85, .66) with energy 1.18, pitch -39°, azimuth -48°. ACES exposure .88; PhysicalSky turbidity 3.6, energy 1.65; ambient energy .78; fog density .0022, aerial perspective .35, sky affect 0. Unchanged 2048 shadow map / 2 splits / 40m distance / shadow bias and fixed update-once probe. Existing adaptive .85/.75/.67 render scale remains. Compatibility path uses a separate warm, contrast-adjusted palette; it is not a Vulkan benchmark.
- Existing licensed rock-ground photographic texture and irregular orientation give neighborhood buildings a grounded surrounding without adding a building count. Imported Indian market/house/apartment and actual tea stall, scooter, crate, chair, cylinder, and marigold models retain their existing provenance and attribution; no new unverified downloaded assets. See docs/runner-rebuild-execution.md and assets/models/mobile_props/PROVENANCE.json. Extra patterned shutter/valance surfaces share existing trim materials, and broadened ghat terraces add stepped stone detail beyond lanes. All constructed only during existing 21-art-cartridge prewarm; no collider, route change, or runtime allocation.
- Decorative concrete road and station pedestrian overpasses split central overhead surfaces into a dedicated tagged batch at startup. Broad axis-aligned spans are sliced so outskirts and pillars remain; the central batch is hidden only if camera-to-runner sight segments intersect the authored overhead AABB. Hysteresis mitigates repeated toggles. World/local transforms honor recycled chunks. Gameplay bridge support and collisions remain untouched. Vehicle movement remains unchanged.

## Main-scene integration
Main scene owner must preload **decorative_overpass_visibility.gd**, cache nodes once after constructing the static route:
```gdscript
const Cutaway = preload("res://scripts/world/decorative_overpass_visibility.gd")
var _overhead_occluders: Array[Node] = []
# after all pooled terrain/station setup:
_overhead_occluders = get_tree().get_nodes_in_group(Cutaway.GROUP)
# after every camera pose update, including cinematic and reset/home:
Cutaway.update(_overhead_occluders, _camera.global_position, _player.global_position)
```
No Cutaway call searches the scene tree or performs a physics query. Existing camera wire policy remains separate. A/B starting values: camera base (0, 4.8, 6.8), pitch -18°, vertical FOV 60° at entry to 62° at top speed. Verify 1.5s obstacle readability at maximum speed and preserve cinematic poses. This module does not edit main.gd or player motion; root integration controls the camera.

## Verification
Run Godot headless imports and tests: decorative_overpass_visibility_test, visual_detail_test, station_geometry_test, indian_territory_test, mobile_art_pipeline_test, mobile_renderer_config_test. Existing test camera FOV expectations belong to main/juice integration. New test exercises ground vs roof occlusion, far restoration, lane offset, chunk rebase, unchanged side geometry and playable bridge exclusion. Godot 4.8 local runtime used; pinned CI 4.7.2 and physical Android remain separate verification. No 60 FPS claim.
