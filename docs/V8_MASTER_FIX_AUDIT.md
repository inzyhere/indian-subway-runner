# Master fix v8 — baseline delta and acceptance contract
Source baseline: `aba20b4d81e641a9c332ad223bca085db8f92c2f` (v7 Android internal test, version code 7). The Jan 1 Master Fix Prompt is the authoritative defect report. The message contains a text plan, not the two specified videos. We reviewed the previously delivered actual Godot v7 capture (3m45s, plus individual frame witnesses) as the nearest available baseline; it is not the user's new Android recording. No numeric scores or frame-level observations are attributed to the absent Video B. The comparison scores below are qualitative provisional baseline assessments, with target acceptance stated as a requirement, not an observed measurement.

| Dimension | v7 capture/source baseline (1 poor–5 strong) | Missing target evidence / required v8 acceptance |
|---|---|---|
| Story/cinematic | 2/5: existing editorial cut, prop continuity, purposeful chase; flat actor reaction, prominent shadowed faces and brief handoff. | Responsive fictional reactions, clear phone continuity via editorial cut, replay/skip and meaningful transition. No real-world technique recreation. |
| Grounding/collision | 3/5: wheel treads verified; visible gap/body contrast still reads floating; all swept contacts end runs. | Tight grounding, legible contact shadows, side collision recovery and separate front terminal, safe roof transitions. |
| Character | 3/5: detailed CC0 meshes and genuine gait, existing six identities; source lacks explicit independently persisted selected-character setting and reset reapplication. | Deterministic selected ID, stable across cold/warm restarts; wardrobe and unlock save migration; clear visual identity. |
| Environment | 2/5: horizon has cyan haze, shade crushes detail; terrain legible but insufficient texture contrast. | Crisp mip/anisotropy, mobile PBR, less fog, warmer/cooler balanced daylight, actual raster witness. |
| Camera/pacing | 2/5: close chase retained, speed term score/200 ramps early. | Measured 20–30 s warmup, smooth capped linear rise, bounded camera response, 1-slot input. |
| UI | 3/5: responsive navigation and tactile shapes, but lime/purple/blue mixed accents and inconsistent hierarchy. | Slate/cobalt/saffron dominant theme with danger/success semantic color and accessible text/icons. |
| Audio | 3/5: recorded ambience and music, independent settings controls; no verified matching voice dialogue, weak approaching-train cue and mixing. | Spatial cues, true independent mix, ducking, persistence, no AI voice or unauthorized music. |

Target B score: unavailable. No claims on the current physical device's FPS, frame timings, or target-video exact matching are warranted. Automated desktop renderer and fixture tests must be distinguished from Oppo A3 Pro 5G mobile testing.

## Release verification
- Every new functional contract has a runnable regression. Revalidate previous 49 suites (update assertions only for deliberately changed behavior) and prior V7 contact/start and UI workflows.
- Record actual Godot frames, not mockups; show loading, home, selection persistence, story/replay/skip, settings and toggles, pace and roof/collision recovery, terminal catch, restart, rewards, varied environments. Capture via pinned Godot 4.7.2 CI if no local GPU/display is available. No APK build requested on this turn.
- Measure Android 60 FPS, notch, touch feel, warm/cold restart duration on actual Android hardware after a test APK; desktop capture cannot establish those targets.
