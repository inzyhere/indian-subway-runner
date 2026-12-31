# Audio production — Phase 05 cue register and recording brief

## Current shipping status

**No authorized character-specific spoken dialogue or exact chai vendor call
has been acquired.** The existing licensed human-created chase score and
railway/crowd/bird/train/wheels/spatial environment recordings remain. Seven
new actual recorded CC0 arcade Foley edits are added for distinct feedback,
with original source pages, licenses, source-preview hash and derivative bytes
in `godot/assets/audio/environment/real/README.md`. The engine retains existing
phase-driven footsteps, recorded reaction, PA, and train sound. The new Hindi
and English authored captions work with the existing caption language selector,
without a fabricated audio signal, voice duck or misleading transcript.

## Source screening, 2026-12-31

| Primary source | Permission / fit | Decision |
|---|---|---|
| [Mozilla Common Voice Hindi dataset catalogue](https://commonvoice.mozilla.org/en/datasets) and [Common Voice terms](https://commonvoice.mozilla.org/en/terms) | CC0 scripted speech corpus, not a cast performance. Mozilla requests datasets not be rehosted or mirrored in whole or in part. No verified exact dialogue performance or suitable recurring game character actor. | Not fetched or redistributed. |
| [Lingua Libre Hindi pronunciation example](https://commons.wikimedia.org/wiki/File:LL-Q1568_(hin)-SHUBHAM_KR_SONI-संवेदक.wav) | Explicit CC0 for an isolated pronunciation; not approved emotional dialogue, and no matching character corpus. | Not fetched or stitched into artificial speech. |
| [Making chai in Kumbakonam](https://commons.wikimedia.org/wiki/File:Making_chai_in_Kumbakonam.ogv), Arian Zwegers | CC BY 2.0 for documentary footage of tea making; description does not verify a specific audible Hindi vendor call, matching language, or consent to attribute dialogue to our fictional role. | Not downloaded or presented as spoken vendor words. |
| [Market in India, florianreichelt](https://freesound.org/people/florianreichelt/sounds/434853/) | Actual CC0 Indian market recording, already curated and credited; not verified intelligible chai vendor speech. | Retain the existing filtered ambient-only stall bed, no new speech claim. |
| [Palghar railway station entrance, man selling tea](https://bharatsounds.com/sound/palghar-railway-station-entrance-people-morning-less-crowded-man-selling-tea-spot-1/) / [Train India Chai Sellers](https://www.pond5.com/sound-effects/item/69011899-train-india-chai-sellers) | Paid licensable recordings, not free CC material. Preview does not grant redistribution. | No purchase, no preview extraction. |
| Freesound Hindi/Hinglish phrase and railway chai searches | No verified set matching our lines, emotional delivery, consistent roles, explicit reusable licensing, and actual language. | Do not substitute arbitrary public voice samples. |

The research is not an assertion that no Hindi or Indian voice recordings exist;
these are the rights/fit decisions for reviewed candidates. Do not use news,
cinema, TV, social-video clips or recognizable actor voices as substitutes.
Do not fetch or reconstruct protected songs. Existing `chase_real.ogg` stays
unaltered; proposed new scene-specific music awaits genuinely authorized
recorded source/composer material.

## Cast and delivery brief

Use a small group of consenting adult human performers for the playable cast
and owner characters. Prefer native Hindi / natural Hinglish, no caricature,
no imitation of a celebrity or performer from a protected show. Match character
energy rather than recognizable real-person voices; capture two natural takes
per cue with the same performer and consistent recording position.

| Role / stable roster ID | Direction |
|---|---|
| Inzy / classic (palette variants share voice) | Youthful energetic, cheeky, nervous then confident. |
| Aarav | Calm, stylish, confident delivery. |
| Meera | Clever, composed, independent. |
| Anaya | Adventurous and energetic. |
| Kabir, when approved | Athletic, competitive, warm rather than aggressive. |
| Kavya, when approved | Distinct grounded character, confident natural pace. |
| Rohan / owner | Adult upset by the incident, urgent but not abusive; relief at phone recovery. |
| Additional selectable owners | Record actual owner cue set for the authorized performer, independently of runner bank. |
| Tea seller / station extras | Real consenting adult seller/performance; natural advertisement and station context. No recording of private conversations or personal addresses. |

## Exact cue list

The identifiers below are implemented as authored caption cues in
`story_voice.gd`; no empty sound files or arbitrary fallback dialogue.
All voices below are **RECORDING REQUIRED**. The original authored dialogue
and English translation can be revised with the performer for natural language;
review and sign off actual transcript before shipping any clip.

| Cue ID | Role and moment | Hindi/Hinglish text | English caption | Target duration | Priority/cooldown |
|---|---|---|---|---|---|
| phone_owner_reacts | Owner, fictional transfer at ~14 s | अरे! मेरा फोन! | Hey! My phone! | 1.7 s | 70/12 s |
| chase_start | Owner calling after runner ~16 s | रुको! | Stop! | 1.3 s | 75/15 s |
| run_start | Runner at gameplay handoff | चलो, शुरू करते हैं! | Let's get moving! | 1.5 s | 22/45 s |
| near_miss | Runner after validated close pass | बाल-बाल बचे! | That was close! | 1.5 s | 45/12 s |
| powerup | Runner, actual pickup | अब मज़ा आएगा! | Now we're talking! | 1.6 s | 25/12 s |
| new_record | Runner, newly committed result | कमाल कर दिया! | What a run! | 1.7 s | 60/15 s |
| caught_confirmed | Owner/runner contextual reaction on actual end state | पकड़े गए! | Caught! | 1.5 s | 100/0 s |
| phone_recovered | Owner only, actual narrative recovery | फोन मिल गया! | Got my phone back! | 1.5 s | 105/8 s |
| vendor (future verified cue; existing vendor_chai is descriptive caption) | Consenting stall seller, nearby visible station/stall | गरम चाय! चाय ले लो! | Hot tea! Tea here! | 1.8–2.5 s | Low priority / ≥16 s |
| breaths, effort, startled reactions | Nonverbal actions, role-specific if replacing existing CC0 Foleys | No text | No text | 0.25–1.5 s | Sparse |

Legacy opening, chapter, caught and contextual PA captions remain compatible.
Actual railway PA remains the only `REAL_CUES` entry; it is an archival
recorded announcement, described as such, never relabeled as the game's words.
Do not show named actor speech as an audio transcript when no matching audio
plays; authored captions are plainly dialogue context. Caption-off still
respects users' selection without affecting game state.

## Session / delivery format

- Record in a quiet room, take room tone separately; dry mono 48 kHz 24-bit
  PCM WAV, no synthesized layers, no copyrighted tracks/TV/radio in background.
  Use a pop filter at roughly 15–25 cm, level speech with peak below clipping,
  no hard limiting, no heavy noise suppression or artificial reverb.
- Capture clean takes with 0.3 s handles. Preserve raw contributor delivery
  privately. Export trimmed mono Vorbis 32–48 kHz, peak about −6 dBFS,
  manageable loudness range, soft edge fades; listen for natural intelligibility.
- Original role/cue/take filenames e.g. `runner_inzy/run_start_01.ogg`,
  `owner_rohan/phone_owner_reacts_01.ogg`, `vendor/chai_call_01.ogg`.
  Publish only actual recorded/approved rows under curated story directory.
- Record documented permission before distribution: actor name or agreed credit,
  explicit voluntary authorization to use, edit, synchronize, publicly distribute
  and commercialize the particular original performance in this game and
  authorized promotional captures, territories/term, payment or voluntary
  arrangement, allowed attribution. State that it is not a voice-cloning,
  identity simulation or unrelated training authorization. Do not bundle
  personal contact information in the public repo; only agreed credits.
- Maintain rights register per take: public source URL or private permission ID,
  transcript per language, approval date, performer credit, original SHA-256,
  derivative SHA-256, sample rate/channels/duration. If source cannot be
  authenticated, omit it entirely.
- At import, require voice bank role IDs and valid selected character, exact
  approved cue text/locale, nonempty decodable stream, hashes and provenance.
  Choose among 2+ approved same-role event takes only; don't build a fake
  bank or randomize between unrelated speakers. Existing cue priority/cooldown,
  PA non-overlap, actual-audible ducking, independent Voice mute, and caption
  fallback must remain. Test a real approved voice before claiming that
  character-specific recorded voice selection is complete.

## Distinct SFX integration and tests

`FieldAudio.feedback(kind)` returns true only for a real accepted sound
request. Existing `action(kind)` delegates these event names as well.
Its one extra prewarmed AudioStreamPlayer arbitrates priority, prevents
duplicate playback using monotonic per-event cooldown, drops lower-priority
noise rather than queueing old clips, and obeys pause/SFX mute/reset/cleanup.
Existing foot contact, jump/roll, coin pitch streak, train, and environment
voices are not replaced.

Call once from real gameplay and durable UI outcomes:
- `powerup_activate` for actual shield/boost, `magnet_activate` for actual
  magnet start (do not additionally fire generic activation), `powerup_expire`
  only on transition from positive timer to zero; no per-frame calls.
- `near_miss` only when game collision/proximity proof identifies a real
  arcade close encounter. Sound is recorded air movement, not literal train audio.
- `box_open` after a committed reward reveal; `skin_unlock` after successful
  committed purchase/redemption. v7 removes record applause entirely; a new
  best remains visual only. Never trigger on rejected receipt, rerender or an old reveal reopening.
- `lane_change` delegates existing guarded cloth Foley; existing direct cloth
  call is sufficient. Never call both for one accepted input. Existing foot
  plant, roll, jump, landing and coin streak remain the authoritative cues.

`godot --headless --path godot --script tests/arcade_feedback_audio_test.gd`
exercises actual imported short streams, priority, cooldown, independent
UI/Foley routing, pause, mute, shutdown, and the new silent bilingual caption
fallback; existing audio_manager/field_audio/story_voice/context_audio tests
must continue passing. Exact integrated call sites and capture are separate
root-owned work. Actual device speaker/fatigue listening and performer
recording/approval are release gates, not declared complete here.
