# Visual reference audit and original upgrade
Reference: user-provided 15.889s portrait video at 480×1070 (477 decoded
frames); baseline: actual TC build capture, 40s at 720×1280 (1,200 frames),
commit d0efabd188c2af4e01a05fdad33d8f75882e85f2. Only frames were
analyzed; no reference audio, code, game art, meshes or UI were reused.
 
Every decoded frame was evaluated at a common 96×160 size for median color
saturation, luminance span, spatial gradient and temporal luminance change.
The reference median center-region saturation was 0.388 versus 0.118 in our
baseline; luminance P10–P90 span 0.439 vs 0.454; gradient 0.081 vs 0.087;
temporal luminance change 0.063 vs 0.031. These are imperfect diagnostics
(theme, aspect ratio, menu and controls differ); they are not quality scores.
 
| Reference gameplay time | Visible production-quality cue | Original game change |
|---|---|---|
| 1.4–2.9s | Short atmospheric depth bands, readable ground and route silhouette | Grounded character contact shadows, warm/cool lighting, distance haze, layered platform boundaries |
| 4.3s | Oncoming train clearly advances against scenery | Independent nonstationary approach ratios on tutorial and route trains, genuine spatial wheel sound |
| 5.8–8.7s | Collectible feedback, immediate nearby obstacle pressure | Real coin recording at actual collection, denser guaranteed safe-lane waves |
| 10.1–11.6s | Multiple visual layers and route choices, roof/deck readable | Original railway fasteners, textured ballast/platform/canopy materials, high-clearance Indian footbridges and exterior stairs |
| 13s | Obstacles force actions rather than empty corridor | Previous safe lane blocked, adjacent accessible lane, companion cars, bounded density and score-dependent acceleration |
 
Model inspection: baseline BallastBed, sleeper and rail material images were
64×64, with ballast UVs spanning 4.2×18 repeats over 8.4×36 m. New original
512×512 crushed stone and 256×256 concrete/platform/corrugated canopy maps
include height-derived normals; deterministic offline texture generation.
The six recycled segments share material resources. Fine detail remains
noncolliding and batched. The bridge underside is above the arcade roof
and camera envelope; exterior stairs do not enter the track corridor.
 
No direct reproduction of the reference game's seasonal theme, copyrighted
assets or sounds. The intended result remains an original Indian setting.
No claim of hardware-tested performance or photorealism without a device run.

The startup splash uses original illustrated art commissioned for this game
and references the project's actual red-shirt/blue-jeans runner and older
dark-suited TC. It is a separate illustration, not claimed as an in-engine
screenshot. Godot uses the PNG as its true startup splash; no logo copy from
the supplied reference. See godot/project.godot.

Follow-up: the supplied [VIS-All railway signals collection](https://sketchfab.com/VIS-All/collections/railway-signals-5ad577d580eb4cc38631e9238ae7d145) returned 20 model records from Sketchfab's public API on 31 Dec. All reported isDownloadable=false; the German KS signal sets use a Standard license and the public model page carries NoAI restrictions. No model files, viewer data, or proprietary geometry were downloaded. Instead, original purely decorative Indian-style colour-light signal props replace the old simple placeholders; the props are outside the playable corridor and not real control logic. Their individual head, lenses, housing, mast and ladder are independently authored.
 
Actual first visual pass captured 40s and all route/mechanics witnesses, but
the first moving train warning preempted the station PA at 60m. Fixed by
retaining the pending PA until accepted; regression now tests deferred PA.
Refined filmic exposure and colour, bridge steel cross-braces and roof, and
revised the splash boy from smiling to visibly scared per owner feedback.
