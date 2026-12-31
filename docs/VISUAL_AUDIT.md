# New reference comparison — 2026-12-31
Baseline: 059989a0d694fd27664f813b9dec538c65a33b78. Actual 40.0s
gameplay capture compared with user-supplied 15.196s live-action
“Subway Surfers In Real Life” clip, 720x1280 (~30 FPS). 12 evenly spaced frames
from each reviewed. This is a **visual quality** reference, not a guide to
performing physical railway stunts; retain safe fictional third-person arcade
rules and original art.
 
| Evidence | Current game limitation | Change to verify |
|---|---|---|
| Reference 0.3–4.1s: tactile weathered roof, dents and rust, strong nearby objects | Current 10.8s/37.5s: large uniformly colored coach surfaces | Wider paint texture contrast, stronger normals, verified close views |
| Reference 5.4–9.2s: changing heights and close foreground | Current 14.2–24.2s: far-away narrow runners and repeating vanishing-point corridor | Preserve original approved camera/view; bring depth via nearer environmental detail and material contrast |
| Reference 10.4–14.2s: varied nearby buildings, foliage, roofs, distinct surfaces | Current 20.8–34.2s: large homogeneous ballast, similar wire/pole spacing | Correct ballast physical UV density; further varied non-colliding roadside detail |
| Current 4.2–7.5s: two side-by-side imported coaches; wheel/rail inspection needed | Reference does not reliably show wheel contacts | Existing measured wheel alignment, test and inspect close-up, no arbitrary global Y offsets |
| Current 0.8s: two characters on rails, title and live UI | Reference is live action/no comparable menu | Full cinematic station establishing segment, six unique identities, expressive character animations |
 
Owner clarified reference is graphics-only; preserve prior game camera/view. Do not treat live-action photorealism or first-person parkour as an exact
mobile 60 FPS target. Desktop software captures are visual evidence only.
Current material data: coach paint pixel values 193–220 before grading;
ballast top UV spans 4.2x4 across 8.4x20 m. These are concrete root causes
of flat paint and unequal gravel scale. Source photos remain the existing
CC0 Poly Haven derivatives with recorded provenance. No reference video
frames, trademark art, or audio copied into the game.

## Paint grading provenance
Source: the previously checked-in CC0 Poly Haven `rusty_metal_sheet`
paint derivative (`coach_paint_base.jpg`, SHA-256
`5bc935fda7e456187e29a0571efb8977d8175fa8f80fc1d8d9a253846fd91c45`).
The 3.5th–98.5th percentile values of 208–216 were graded to 112–244
using `tools/art/grade_existing_coach_paint.py`; output SHA-256
`271b3c128fb748ef9d3369b4588ace33d2e4127aa2c90999879508b91285633a`.
Original UVs, livery vertex colours, texture dimensions and ORM/normal source
stay intact. No new asset license introduced.

## Pinned Vulkan frame review, PR 27 initial head
Actual 22-frame Vulkan witness completed (845 virtual metres, bridge phase 4,
27-second cinematic, single prop transfer). Visual review found two defects
despite green technical capture: nearly black painted modern train in deep
shadow (home/intro) and a decorative elevated span covering the forward
route during bridge phase 3. The visible character alone was not a sufficient
occlusion criterion. Preserve original camera/view: add elevated-only near
camera and forward-route cutaway checks to tagged decorative spans, keep
playable bridge unchanged, and retain sky reflections while using explicit
diffuse fill and limited low-energy paint-colored shadow fill. Re-render
required; do not classify the prior images as final visual acceptance.

Pinned follow-up Vulkan preview (second head, artifact ID 18345959213, SHA-256
a5d599ce15f881a245e338ab4e52032003f9283a4f36864393b6f04af5fd325d):
actual home shows recognizable white/blue livery even in shadow, and
bridge phase 3 shows clear unobstructed forward route while playable deck and
original camera remain. 22 frames and 845.08 virtual metre witness passed,
with no rejected waves. Software Vulkan still reports the pre-existing seven
Texture RIDs on teardown; no assertion that this is resolved or a device-leak
measurement. The separate material regression now allows IEEE float32
roundoff at 0.10 (0.10001 maximum), not a larger visual intensity.
