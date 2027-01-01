# V10 release-grade refactor — evidence and QA contract

Baseline: `5c828e9166f82bad924507bb7e86bb60e7368e87` (main, v9 Skyrail gear).

## Mandatory comparison before implementation
The request describes VIDEO A and VIDEO B but neither is attached to its message. A new handset recording or target reference is not available here. The following are **defect-report/source assessments**, not scores of watched video frames. A/B video scores are N/A across the board; the provisional severity column indicates implementation priority only (5 = most serious).

| Domain | A video / B video | Source-confirmed baseline and reported flaw | Severity / target |
|---|---|---|---|
| Opening | N/A / N/A | 11.4 s authored full intro, 2.4 s returning intro, editorial cutaway, one logical holder change. Prop is repositioned from wrist transform each tick; no actual parent attachment. | 4 / clear cinematic continuity, exact one transfer, skip and replay; fictional incident implied via edit. |
| Ground contact/physics | N/A / N/A | Analytic support and pooled trains exist; user reports visual floating and unfair side collision. Verify wheel datum, contact shadows and sweeps separately; do not infer actual ground penetration from screenshots. | 5 / wheel contact and roof transition verified, nonterminal first scrape. |
| Characters/persistence | N/A / N/A | Existing six distinct rigged human identities, outfit catalog and separate pursuer; ConfigFile currently mirrors journal rather than independently reading valid selection. User reports mold-like detail and automatic change. | 5 / visibly distinct artists' models, correct bones and stable saved identity (not chaser). |
| Environment | N/A / N/A | Vulkan Mobile, mip/anisotropic settings, railway material and light modules already present; user reports hazy and stretched textures. | 4 / inspect actual material filters and fog; stable mobile shader budget. |
| Camera/pacing | N/A / N/A | Warm-up and score target implemented, existing Skyrail boost behavior; user reports fast early acceleration. | 4 / bounded deterministic warm-up, camera response and speed curve tested. |
| UI/HUD | N/A / N/A | Existing custom arcade UI shell and responsive safe-area layout; user reports harsh colors. | 3 / cohesive slate/indigo/saffron theme, legible portrait HUD and accessible touch. |
| Audio | N/A / N/A | Existing licensed asset manifest, story voice director and persistent prefs; actual recording mix unknown. | 4 / independent three controls, verified spatial events, no fake or unauthorized recordings. |

The prior v8 footage is historical and not evidence about current v9 Android visuals; genuine video scores require both files. The reference is graphics-only, so the existing rear arcade chase gameplay framing remains. All code, asset and device-performance claims below must distinguish source/desktop tests from physical handset verification.

## Primary references
- Godot: [BoneAttachment3D](https://docs.godotengine.org/en/stable/classes/class_boneattachment3d.html), [AnimationPlayer](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html), [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html), [3D lights/shadows](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html).
- Alternative CC0 models: [Quaternius Animated Men](https://quaternius.com/packs/animatedmen.html), [Animated Women](https://quaternius.com/packs/animatedwomen.html), [Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html), [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html), [Library 2](https://quaternius.com/packs/universalanimationlibrary2.html). Existing anatomically detailed CC0 rigs are preferred over replacing them with more stylized blocks unless a validated comparison proves otherwise.
- Game UI Database blocked automated retrieval; no claim that individual shipped-game screens were audited. Use its published entry and the already licensed UI parts as visual reference, never copy a proprietary interface package.

## QA gates
- Source / Godot import: no parse or missing resource errors; all prewarmed assets load. Actual run through Home/selection/replay/skip/pause/resume/gear/shop/game over, persistent selection across process and retry, no surprise ownership or wallet changes.
- Train fixture: wheel tread meets both railheads, front impact terminal, first side scrape nonterminal, second within recovery terminal, roof switching/coyote/slide; no pooling churn mid-run. Test moving as well as static coaches.
- Audio: independent music, effects and voices toggle + slider persist across fresh process; muted sound has camera/haptic danger feedback; verified attribution and no applause on catch.
- Mobile acceptance (requires physical Android): 60 FPS target (16.7 ms frame budget, capture p95/p99 frame times and GPU/CPU), notch/cutout on actual phone, touch input latency, restart under 2 s after first load, text shaping and rendered Hindi subtitle, warm-up over 20–30 s, visual contact/skin quality across station variants. Do not claim these from desktop or headless tests.

## Implemented modules and integration order
1. **Asset refinement:** [Character model pack](CHARACTER_V10_MODEL_PACK.md) with real GLB sculpt and material changes, 56-bone custom rigs, seven preserved action clips, shared atlas, stable IDs and recoverable validated ConfigFile preference. Retain the original compatible rig profile rather than forcing a destructive humanoid retarget just because both have 56 bones. The six standalone PBR GLBs and actual Blender renders are delivered separately; only the shared-material game variants and actual roster portraits ship in the source tree.
2. **Visual pipeline:** `project.godot`, `scripts/world/mobile_lighting.gd`, `mobile_quality.gd`, `railway_surfaces.gd`, `aligned_track.gd`, `projected_contact.gd`, `train_grounding.gd`, `contact_shadow.gd`. Primary key light ACES / physical sky, single 40 m two-split sun, 0.22 split, shadow bias 0.03, normal bias 1, 0.82 fade start, fog density 0.00075 and aerial perspective 0.06. Four priority albedo maps ASTC; use `tools/art/prepare_etc2_fallback.py` for a separate ETC2 import/export rather than promising an automatic per-texture fallback. Explicit mobile Decal receiver layers and four-train/two-character cap, original compatibility quads. Real CC0 mobile rickshaw off the playable corridor. 8× anisotropy, mipmaps and adaptive sampling: reduce shadow coverage before lowering resolution below 85%.
3. **Motor and progression:** [Physics contract](V10_PHYSICS_RELEASE_CONTRACT.md). Keep tested 60 Hz virtual motor/swept contact source of truth; do not stack a conflicting CharacterBody3D motor on the same world-scrolling simulation. Side/front classification with corner and bridge solids, seven-second rearm, 25s warm-up, immediate replay and saved wallet. Existing rare powers, character purchases, Skyrail gears, route pool and coyote/fastfall contracts retained.
4. **Cinematic scene:** `main.gd`, `scripts/player/phone_story.gd`, `story_timeline.gd`, `home_stage.gd`, `scripts/ui/story_cinematic_overlay.gd`. Prewarm one `NarrativePhoneSocket` (`BoneAttachment3D`, Wrist.R, override_pose=false) under each pooled imported `Skeleton3D`. `StoryPhone` controller owns one `HolderTimeline` AnimationPlayer (immediate method-call mode); the actual `PhoneMesh` is reparented to the current holder's bone socket, controller/animation player remain stable outside the actor. The cinematic visual clock drives a single authored abstract prop ownership event, with idempotent fallback on skip. Full story 11.4 seconds with environmental edit, optional brief initial story, no depiction of a practical theft maneuver; owner reaction, caption, chase handoff and recovered prop. Replay is distinct from instant Play Again. Test `phone_attachment_v10_test.gd` and actual story cinematic integration. This is an arcade narrative sequence, not a reconstruction of a real incident.
5. **UI/audio:** [UI/audio implementation](V10_UI_AUDIO_IMPLEMENTATION.md). Existing complete screens and actual navigation preserved, cobalts and amber hierarchy, safe-area captions, independent Music/SFX/Voice and Master headroom. Voice cue captions and verified human field recordings are distinct. Exact scripted chai and character voices still require real authorized recording. Current licensed music is reused; no copyrighted tracks retrieved.
6. **Asset license inventory:** [combined manifest](ASSET_LICENSE_MANIFEST.md), with source URLs, licenses, attribution, paths and hashes; new rickshaw and model provenance alongside source. No added paid services or proprietary packs.

### Actual node ownership
```
Game (main.tscn)
  Player (origin-fixed virtual motor)
    RunnerSkin_<id> (pooled Node3D)
      Skeleton3D
        NarrativePhoneSocket (BoneAttachment3D)
  OwnerRoster (pooled owner skins and their own wrist sockets)
  StoryPhone (persistent Node3D)
    HolderTimeline (AnimationPlayer)
    PhoneMesh (initially; subsequently under active holder's socket)
  World (station, tracks, 20m art chunks, bounded scenery)
  Dynamic (pooled obstacles, coins and power-ups)
  Camera / VisualJuice / RunnerContactShadow / OwnerContactShadow
  HUD CanvasLayer (safe area, vignette, full arcade screen graph)
```

### Remaining verification, not implied complete
The absent handset videos cannot be scored. Exact matching spoken human dialogue is not included. The device must be profiled on the actual target Android GPU for sustained frame times, ASTC support, cutouts, audio comfort and haptic feedback. Desktop/import/simulation success cannot establish production frame rate or final visual taste.
