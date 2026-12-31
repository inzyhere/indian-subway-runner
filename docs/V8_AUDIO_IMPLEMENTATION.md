# v8 audio: existing licensed recordings, bounded approach audio and independent controls

## Baseline audit
The v7 soundtrack and field audio proved genuine in previous captures, but the
mix was static across screens, a bus at zero volume still ran its decoders,
and the SFX toggle could suppress the independent Voice reaction. Near stationary
coaches emitted fake movement horns and several nearby coaches could play at
once. Existing award, coin, movement, pause, captions and persistent preferences
are retained; no new synthetic dialogue or sound generation.

## Implementation
- Preserve Master/BGM/SFX/Voice and child Ambient/Foley/UI routing. A single
  BGM low pass transitions smoothly by scene; Voice sidechain compression is
  1.7:1, -26 dB threshold, 16 ms attack, 350 ms release, 65% blend. Existing
  deterministic gain ducking covers genuine transient cues. No BGM re-creation;
  the already licensed CC0 original is retained.
- Independent zero volumes now actually stop corresponding sources and mute
  buses. Reaction and recorded PA are Voice, not SFX. Game pause freezes
  positional sources but softens the existing music; Android background
  pauses all. Enabling audio cannot replay stale warnings or dialogue.
- Moving train warning and wheel audio share a 3-second onset budget; no
  recorded moving stock sounds on stationary coaches; softer peaks. Existing
  physical collision sound, near-miss, jump, slide, coin and recovery paths
  remain intact. Input-driven movement cues retain their phase/contact gates.
- A new fixed single positional source carries a real Indian road horn,
  attached to a visible nearby road vehicle with varying 11–15-second cooldown,
  distance cutoff and source lifecycle. Existing traffic/market/birds/magnet
  recordings retained. Attribution and hashes in asset READMEs.
- No matching authorized actor reading story dialogue or chai call was found.
  Existing human nonverbal reaction, genuine PA and market ambience remain
  accurately named; optional Hindi/English dramatic captions remain authored
  fiction, not claimed transcript. No copyrighted external music fetched.
- Progress store's transactional two-generation settings continue to protect
  progress. Companion ConfigFile mirror is integrated by the roster module;
  UI remains bound to existing preference identifiers and independent sliders.

## Audio QA
Test physical Android speaker/headphones separately. Run menu/cinema/pursuit/
pause/caught, listen at 100% and lower volume, individually mute Music/SFX/Voice,
close and reopen app, verify values, trigger moving/stationary train and road
vehicle pass, vendor ambience, coin/magnet/collision/recovery. The tests
assert bus/sidechain topology, mute and zero-volume source lifecycle, bounded
train/road cues, and actual real recording resources. No device FPS or subjective
speaker-quality claim is made.
