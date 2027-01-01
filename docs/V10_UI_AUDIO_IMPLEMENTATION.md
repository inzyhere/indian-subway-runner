# V10 mobile UI and audio implementation

## Evidence and constraints

No Video A or B attachment was present in the triggering message. This is a code/assets audit, not a frame comparison. The latest repository already bundled a substantial V8 arcade redesign, original nine-slice skins, license manifests and transactional audio preferences. V10 therefore corrects actual gaps instead of replacing working progression, gear, gifts, records, missions, or character navigation. The physical Android target remains 60 FPS; desktop/headless success is not a measured device frame rate.

Published developer references: [SYBO](https://sybogames.com/), [Vector developer Nekki](https://nekki.com/), [Clash Royale developer Supercell](https://supercell.com/en/games/clashroyale/). The public Game UI Database and Kenney pages denied crawler access; no new screen-specific claims are made. The retained design principles are compact anchored HUD metrics, one dominant action, readable active/inactive states, and leaving the visible game stage unobstructed rather than copying proprietary screens. [Godot DisplayServer](https://docs.godotengine.org/en/stable/classes/class_displayserver.html) defines display safe areas and cutout rectangles; [Godot audio effects](https://docs.godotengine.org/en/stable/tutorials/audio/audio_effects.html) documents the dynamics chain.

## UI implementation

- Dominant neutral translucent surfaces remain #141A24 at 88% alpha, with #F4F6F9 for light detail surfaces. Railway cobalt #1E3A5F / #2563EB defines structural frames. Amber #F59E0B is the main CTA and collectible accent. Coral #EF4444 is danger and emerald #10B981 is status. This is a semantic 60-30-10 hierarchy, not a literal pixel ratio including the live 3D scene. V10 makes secondary cobalt modal/panel assignments actually use the existing cobalt nine-slice, and reduces oversized all-amber HUD by moving coin value to amber text on a neutral pill. Score caption is subordinate.
- Preserve 720×1280 design width, canvas_items / keep_width and mobile safe-area calculations. Icon-only actions have meaningful accessibility names. Existing press/bounce and pressed-depth variants, touch targets at least 48 dp, and OFL fonts remain. Optional captions now independently apply safe bottom margins, including display cutouts, and stay clear of the mission tracker.
- Home Settings includes Replay Story. It returns through the authoritative menu owner before starting the complete cinematic. Settings opened from Pause cannot abandon the run through replay; use the existing explicit end-run or restart controls. The Results replay signal requests the in-place playable restart owned by the game controller. No wallet/reward mutation in UI.
- All three channels retain independent toggle, percent label and sliders. Drag release commits one preference transaction, not one disk write per frame. No localization claim beyond existing bundled Latin and Devanagari fonts.

### Node tree and entry points

```
CanvasLayer
  RunnerArcadeShell (scenes/ui/arcade_shell.tscn)
    ModalScrim (ColorRect)
    SafeArea (MarginContainer)
      Home (VBoxContainer, live stage remains visible)
        TopMetrics
        GameTitle
        StationBoard
        TapToRun
        RunnerAndStory
        InventoryActions
        BottomNavigation
      Modal (CenterContainer)
        SummaryCard (PanelContainer)
          CardBody (VBoxContainer)
            Title
            Summary
            SettingsScroll
              AudioSettings (VBoxContainer)
                Music (CheckButton)
                music_volume (HSlider inside row)
                Effects (CheckButton)
                effects_volume (HSlider inside row)
                voices (CheckButton)
                voice_volume (HSlider inside row)
                ReplayStoryFromSettings (Button; home only)
                Credits
            PauseSettings
            PauseRestart
            PrimaryAction
  RunnerArcadeHUD (scenes/ui/arcade_hud.tscn)
    SafeArea
      TopRow
        LeftStack (Pause, MagnetChip/Timer, OtherPowers)
        RightStack (ScorePill, CoinPill, DistancePill)
      MissionTracker
  OptionalCaptions (Label, inset-aware canvas anchor)
  ArcadeMenu (characters/store/missions/records; 3D preview retained)
```

The actual callable implementations live in `godot/scripts/ui/arcade_shell_theme.gd`, `arcade_shell.gd`, `arcade_run_hud.gd`, and `arcade_game_bridge.gd`. Settings signals are applied by main and persisted by the existing progress store/ConfigFile companion, not a parallel authoritative state.

## Audio architecture

```
Master (headroom -2 dB, one HardLimiter ceiling -1 dB)
  Music (low pass, Voice sidechain compressor)
  SFX
    Ambient (spatial traffic, horns, market/station, birds)
    Foley (footfalls, impact, movement, magnet)
    UI (coin and feedback)
  Voice (recorded PA and human reaction)
```

Four user-facing top-level buses with three internal SFX subgroups. Retain subgroup mixing and ensure one independent Voice route rather than breaking existing SFX/Voice controls. V10 renames the primary engine bus to Music, migrating legacy BGM layouts in place; persisted keys `music`, `effects`, `voices` and all three volume keys are unchanged. Source references use Music consistently. A Master HardLimiter registers once and does not add gain. Phase EQ retains Home 3200 Hz, cinematic 4300 Hz, chase now 5400 Hz (less harsh than 6700 Hz), Pause 950 Hz, Results 1700 Hz. Existing 1.7:1 Voice sidechain and bounded 5 dB cue ducking retained; actual audible Voice only. Device subjective listening remains necessary. No new music fetched into the repository; no generated music or voices.

Positional source caps: two truck passes, one horn, one nearby visible chai stall ambience, one carried magnet. Inverse-distance attenuation, source-distance cutoff, one playback per source, visible actor and appropriate context only. Vendor cooldown varies 16–23 s without consuming gameplay RNG. The market recording is genuine ambient conversation, not the requested scripted chai seller phrase. Exact actor and chai lines still need authorized human recordings; current captions are authored fictional lines and genuine recordings are not relabeled. The existing recorded scene and phase EQ are not separate new music compositions. All verified current clips remain in place.

## Assets and provenance

| Source | License | Location and credit |
|---|---|---|
| [GDevelop Gumdrop UI](https://gdevelop.io/asset-store/free/gumdrop-ui-gumdrop-ui) | CC0 1.0 | `godot/assets/ui/arcade`, provenance.json maps upstream icons and project-original nine-slice derivatives. Credit retained. |
| Barlow / Nunito / Noto Sans Devanagari | OFL, see bundled notices | `godot/assets/fonts`; actual shipped fonts retained rather than introducing duplicate font files. |
| [Robot Farm by BaDoink](https://freesound.org/people/BaDoink/sounds/580345/) | CC0 1.0 | `godot/assets/audio/music/chase_real.ogg`, existing documented original; no commercial or reconstructed song. |
| [Market in India by florianreichelt](https://freesound.org/people/florianreichelt/sounds/434853/) | CC0 1.0 | `godot/assets/audio/environment/real/spatial_indian_street.ogg`, existing attribution. |
| [Truck pass by AdrianoAnjos](https://freesound.org/people/AdrianoAnjos/sounds/442528/) | CC0 1.0 | `godot/assets/audio/environment/real/spatial_truck_pass.ogg`, existing attribution. |
| Original field/foley and recorded PA | Mixed documented CC0 / CC BY / public-domain recordings | `godot/assets/audio/environment/real/README.md` includes per-clip sources, credits, licenses and edit/hash records. |

No new candidate needed to be bundled simply for a different label. Primary-source searches for an exact real chai call did not identify an eligible verified match; maintain the no-synthetic-voice requirement.

## Android QA

1. Open home, settings from home, settings from pause, credits/back, explicit full replay, character/stores/missions/records, gameplay, results, pending gifts, and instant run restart. Confirm no accidental purchase/reward mutation.
2. At 720-wide reference, 20:9, 16:9 and punch-hole/notch screen, verify top HUD remains in safe bounds and accessible icon-only controls have meaningful names, min 48 dp hit boxes, captions neither overlap the gesture area nor hide the track.
3. Toggle Music/SFX/Voice individually, set each to 0/50/100, kill and relaunch; validate saved values, visible UI state, and actual decoder/bus behavior. Android pause/background/resume does not resume gameplay automatically.
4. Walk past stationary and moving trains; verify only moving train approaches emit a gated horn. Listen for material-specific contact, coin pitch feedback, impact, spatial traffic and market context, muted-channel isolation, peak protection, and low fatigue across phases with phone speaker and headphones.
5. Select Hindi subtitle language and run the cutscene; inspect actual shaping on-device. Do not infer Hindi voice-over from unrelated exclamations.
6. Profile rendering and audio mix on physical target Android device; measure 95th-percentile frame time near 16.7 ms, warm-up spikes and restart latency. Headless tests establish logic, not handset frame delivery.

## Focused verification (Godot 4.8 executable in cloud)

- `audio_manager_test.gd`: 43 checks, 0 failures.
- `arcade_layout_test.gd`: 823 checks, 0 failures.
- `arcade_shell_test.gd`: PASS; replay visibility/request and guarded paused replay added.
- `story_voice_test.gd`: 0 failures, 14 caption events.
- `expanded_preferences_test.gd`: 0 failures with writable XDG_DATA_HOME.
- `player_selection_v8_test.gd`: 66 checks, 0 failures with writable XDG_DATA_HOME.
- `story_integration_test.gd`: 0 failures (actual main scene and story/recovery/restart flow).
- `arcade_flow_integration_test.gd`: 0 failures (actual main scene, UI routes, settings-to-full-story replay and music lifecycle).
- `arcade_overhaul_integration_test.gd`: 23 checks, 0 failures (real prewarmed models/UI, shop, magnet and gift receipt flow).

Re-run after all module merges/imports: `XDG_DATA_HOME=/tmp/runner-data godot --headless --path godot --script res://tests/audio_manager_test.gd`, and corresponding scene integration tests. Actual Android export and device testing are separate.
