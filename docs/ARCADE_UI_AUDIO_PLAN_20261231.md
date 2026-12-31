# Original Indian Subway Runner: arcade UI and audio plan
## Research and design decisions
The owner asked for a playful, polished mobile game UI; a home hub, settings,
characters and store; consistent externally sourced game icons; natural
movement/transition timing and non-generated recorded audio.
 
- [Imangi Temple Run FAQ](https://imangistudios.com/faq/) documents score,
  objective progress, earned currency, and audio controls. Use the principles
  of a simple main play action, visible earned rewards, and predictable
  settings rather than copying another game's artwork or interface.
- [SYBO support](https://sybogames.com/support/) and the user-supplied gameplay
  reference show clearly separated mission/play states, coin feedback and a
  compact HUD. Keep this game's own Indian station/chase story, original UI
  shapes and title; never import game-brand assets or a third-party soundtrack.
- [Godot Control sizing and anchors](https://docs.godotengine.org/en/stable/tutorials/ui/size_and_anchors.html):
  anchors plus containers for portrait screens, bounded cards, scrollable
  overlays, stable layout, large touch areas, clear labels with icons.
- [Kenney Game Icons](https://kenney.nl/assets/game-icons), CC0, and
  [Kenney Game Icons Expansion](https://kenney.nl/assets/game-icons-expansion).
  Primary site fetch unavailable; selected genuine Kenney CC0 vectors/PNGs
  are obtained from the Kenney icon-font distribution pinned at
  50794239cffd480791210d84c8f572d80c8dc2f8, with creator/source recorded.
  Uniform glyphs are an authored third-party icon pack, not drawn replacements.
 
## Flow and visual language
Boot: existing illustrated splash with frightened runner and stern TC.
Home: keep actual 3D station scene visible, big warm yellow PLAY button,
coin balance and best score, three clear icon-and-label destinations:
Characters, Store, Settings. Title hierarchy, generous spacing, teal/navy
structure, warm turmeric accents, terracotta/coral status accents and cream
text. A familiar arcade feel, not a dashboard. No web-style nav or ads.
 
Characters: preview the actual skinned runner in different playable outfits;
default original runner is always unlocked. Select only an unlocked outfit;
preview locked outfit and clear coin cost, link to store. Do not invent new
camera physics or imply recoloured rigs are separate fully modelled people.
 
Store: offline earned-coin cosmetics (three outfit variants), no real-money
charges, cards with visible price, owned/unaffordable state; atomically debit
wallet only on successfully saved unlock. Existing lifetime collected coin
counter remains a statistic. Selection never changes collision or animation.
 
Settings: explicit Music and recorded sound effects toggles, pause/resume,
back and credits. User may mute audio. Full-screen secondary screens consume
touch/keyboard movements; no swipe starts a run behind an overlay.
 
Game over: score, distance, collected coins, best record, clear retry and
home. Run credit at most once; no fake ads or 'watch to continue'. Retry
starts a fresh ticket-check chase. Pause: continue or return home.
 
Animation: tiny button press/release or 180–240 ms eased overlay fade/slide,
anchored containers avoid layout reflow; UI transition must never alter
runner physics, jump, forward roll, contact sounds or route witness.
Actual motor events trigger recorded action sounds only on accepted moves/
ground takeoff/roll/landing; no repeating action sound in midair. Audio loops
survive menu changes and game-over, respect toggles and app background.
 
## Persistent state and verification
Keep v1 two-slot integrity checks and backward-compatible migration of the
old lifetime coin balance to a spendable wallet exactly once; preserve score,
distance, runs, music/effects. Validate outfit identifiers, persist ownership
and selection, reject negative/duplicate spends. Existing damaged/newer saves
remain protected. Do not build/playtest on owner device until rendered
verification; no fees, no ads or network dependency. Test all destinations,
navigation blocking, save recovery, store idempotency/no overspend, real
sound start/stop/pause, safe route witness, actual 3D capture. Add screenshots
of menu screens to rendered CI. Maintain Android GL Compatibility and
avoid heavy per-frame rendering or duplicate characters.
