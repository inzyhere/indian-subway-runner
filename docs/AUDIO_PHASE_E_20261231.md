# Phase E — actual recorded audio routing and spatial layering

## Integration in canonical game

This source patch intentionally leaves the main scene/controller and UI under
the integrator's ownership. In `main.gd`, construct
`preload("res://scripts/audio/audio_manager.gd").new()` after the existing
Music, Sfx, KolkataNightAmbience, FieldAudio and StoryVoice nodes configure.
Add manager as game child (Node3D) once, and call
`configure(_music,_field_audio,_story_voice,_night_ambience,_player,_sfx)`.
Music stream remains the existing licensed track. Call
`apply_settings(presentation_audio_enabled and bool(_progress_data["music"]), _effects_enabled())`
once and after either persisted settings toggle. Existing v3 save keys are
unchanged. Keep `_sync_music` compatibility if needed; never create a second
music player or duplicate the store save logic.

Every frame, call `advance(delta,pursuit_music,_magnet_timer>0.0,_territory.traffic,_crowd.actors)`.
Replace the existing StoryVoice mix/advance block; AudioManager owns final BGM gain
and advances the story clock when not frozen. Existing _update_night_ambience
may continue in the unpaused foreground (reduce -8 dB night gain if overpowering
at device review). The manager preserves the original gameplay audio events,
gait/foot-contact callbacks, recorded train cues, chapter PA, and optional
fictional captions independent of recorded speech.

Set `set_lifecycle(_paused,_app_backgrounded)` in all pause/focus transitions.
In-game pause keeps low-volume music, OS background pauses it as well. No
auto-resume of gameplay on foreground. Existing pooled train audio players
must also receive the explicit lifecycle changes, as they belong to the train
objects, not the manager.

Add `horn.bus=&"Foley"` and `wheels.bus=&"Ambient"` during existing
_prepare_train_audio. After a verified real horn starts, request cue duck
`request_duck(2.4)`. Existing train and footstep audio remains source-specific.
Use `play_caught()` instead of the duplicate terminal impact sound, and
`play_recovery(on_roof)` only on an actual recovery event; ordinary impact
audio remains untouched. No fabricated TC phrase. No fabricated chai dialogue.

Call `reset_sources()` before new runs and after end-run so carried magnet,
trucks/stall clips and cooldowns reset. Call `shutdown()` along with existing
capture shutdown and on destruction: pooled decoder references released,
callbacks disconnected. Do not call advance before initial configure or
after shutdown.

## Mix and budgets

Project default bus resource:

```
Master (-2 dB)
├── BGM (0 dB)
└── SFX (0 dB)
    ├── Ambient (-1 dB)
    ├── Voice (0 dB)
    ├── Foley (-1 dB)
    └── UI (-1 dB)
```

Home gain -30 dB → chase -25 dB, linear at 5 dB/s; transient duck 5 dB
attacks 45 dB/s and releases 8 dB/s. Audible existing PA or actual warning,
caught and recovery trigger duck. Silent contextual text does not duck
unless the genuine horn is explicitly started. BGM and SFX toggles each
mute only their parent bus; disabling also stops affected clips, so toggling
cannot restart an old one-shot. Ongoing magnet may resume after mute only
if actually still active.

Exactly four new AudioStreamPlayer3D nodes created at startup (two truck
passes, one stall atmosphere, one carried magnet). Real train audio still
prewarmed on train nodes. Nearby visible truck actor indices 0/3 are the only
vehicle source eligible for generic truck recording; no false car/rickshaw
assignment. Sources follow actual actor global transforms; hidden/recycled
objects release sources. Eight-second per-actor cooldown, 34 m max distance.
Stall ambience bound to real nearby ChaiVendor location while approaching
(-13..0 m relative track Z), 18 m max distance and 16 second global cooldown.
No copied or faked Hindi recording. Magnet real hum is sourced from player's
position and fades rather than pops; trigger follows _magnet_timer. Sources
checked at 8-ish Hz (0.12s), active transform updated each render frame.
No per-frame scene instantiation. Disable Doppler inference because scroll
world can rebase abruptly; position/pan/attenuation still use Godot 3D audio.

All additions and license/source/checksum provenance are in
assets/audio/environment/real/README.md. The game reuses the existing
authorized chase music with quieter gain; it was not fetched or recreated.
Actual listening on phone and device audio interruption/capture review remain
release gates.

## Tests

`godot --headless --path godot --script tests/audio_manager_test.gd`
exercises actual imported streams, routing, duck, pooling/cooldown,
mute/resume and shutdown. Keep existing field_audio_test, story_voice_test,
pause/progression and capture smoke coverage. Include new test in pinned CI.

Official API references:
[Audio buses](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html),
[Audio streams](https://docs.godotengine.org/en/stable/tutorials/audio/audio_streams.html),
[AudioStreamPlayer3D](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer3d.html).
