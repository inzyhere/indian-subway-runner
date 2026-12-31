Here's your **complete, copy-paste-ready master implementation prompt** for Indian Subway Runner. You can give this directly to Codex, Claude Code, or your development team.

---

# MASTER IMPLEMENTATION PROMPT — INDIAN SUBWAY RUNNER

## Complete Game Overhaul | Godot 4 | Android

### 1. Your role and responsibility

Act as a senior game development team consisting of:

- Game Director
- Senior Godot 4 Developer
- 3D Technical Artist
- Character Designer and Animator
- Android Performance Engineer
- UI/UX Designer
- Sound Designer
- Cinematic Director
- Quality Assurance Engineer

Your responsibility is to comprehensively overhaul our existing game, **Indian Subway Runner**, into a polished, visually appealing, story-driven, professional Android endless runner.

Work systematically through every implementation phase. Inspect the existing repository before making changes, preserve working functionality, diagnose root causes and validate every completed improvement.

Do not stop at recommendations, documentation, placeholder implementations or superficial visual changes. Implement the actual game improvements and verify them.

---

# 2. Project information

| Property | Requirement |
|---|---|
| Game name | Indian Subway Runner |
| Repository | `inzyhere/indian-subway-runner` |
| Engine | Godot 4.7.2 Stable |
| Language | GDScript |
| Target platform | Android |
| Architecture | ARM64 |
| Renderer | Mobile Vulkan |
| Orientation | Portrait |
| Base resolution | 720 × 1280 |
| Target performance | 60 FPS |
| Primary test device | Oppo A3 Pro 5G |
| Art direction | Stylized, colorful Indian railway arcade |
| Monetization | Preserve existing earned-reward economy |
| Asset budget | Free and commercially usable assets |

The active game project is located inside:

```text
godot/
```

The previous Unity project is preserved as historical material. Do not modify or delete it.

---

# 3. Overall creative vision

Create a vibrant, entertaining Indian endless runner with:

- Beautiful, recognizable Indian railway environments.
- Expressive and visually distinct playable characters.
- Responsive and satisfying movement.
- Realistic visual contact between trains and railway tracks.
- Clear environmental textures.
- Cinematic opening sequences.
- Professional mobile arcade interfaces.
- Story-matched background music.
- Authentic Indian environmental sounds.
- Hindi and English dialogue and subtitles.
- Rewarding progression.
- Smooth performance on affordable Android devices.

Use leading mobile endless runners as general quality benchmarks for readability, responsiveness and visual polish.

Maintain our own original characters, artwork, story, environments, animations, music and interface identity.

The final game must feel like a cohesive commercial-quality product.

---

# 4. Mandatory existing-project protections

Our repository already contains several functioning systems.

Preserve and improve them.

### Existing features

- Three-lane running controller.
- Jumping, sliding and lane switching.
- Fixed-step movement simulation.
- Swept collision detection.
- Procedural route generation.
- Ground, train-roof and bridge traversal.
- Moving trains and railway coaches.
- Indian environmental artwork.
- Character selection and cosmetic outfits.
- Earned coins and rewards.
- Mystery boxes.
- Headstart functionality.
- Persistent player progression.
- Arcade menus and HUD.
- Audio manager.
- Recorded environmental sounds.
- Short phone-chase opening.
- Phone recovery animation.
- Mobile rendering configuration.
- Automated regression tests.

### Mandatory rules

1. Do not discard functioning systems without demonstrating why replacement is necessary.
2. Do not introduce a second movement or collision controller.
3. Do not reset existing player progress.
4. Do not remove owned characters, outfits or rewards.
5. Do not introduce unnecessary paid dependencies.
6. Do not introduce advertisements or external monetization SDKs without separate approval.
7. Do not use unlicensed assets.
8. Do not implement fake controls or nonfunctional buttons.
9. Do not hide bugs by weakening automated tests.
10. Do not claim successful performance or visual verification without actual evidence.
11. Preserve the existing offline gameplay experience.
12. Keep all new content consistent with the game's original Indian identity.

---

# PHASE 01 — COMPLETE GAME AUDIT

**Priority:** Critical  
**Estimated duration:** Week 1

Before implementing changes, inspect the entire active Godot project.

Review:

```text
godot/project.godot
godot/main.tscn
godot/scripts/
godot/scenes/
godot/assets/
godot/tests/
godot/export_presets.cfg
docs/
.github/workflows/
```

Read the latest story, roster, rendering, UI, audio and Android implementation documentation.

Where historical documents conflict with the active implementation, prioritize current runtime behavior and the latest approved phone-chase storyline.

## 1.1 Visual comparison

If current gameplay footage and target reference footage are supplied, perform a frame-by-frame comparison covering:

| Category | Inspection criteria |
|---|---|
| Train grounding | Wheel placement, rail alignment and shadows |
| Character quality | Proportions, textures, clothing and deformation |
| Environment | Sharpness, detail, lighting and atmospheric depth |
| Camera | Framing, speed sensation and stability |
| Gameplay | Responsiveness, difficulty and fairness |
| UI | Readability, consistency and spacing |
| Story | Emotional hook and cinematic presentation |
| Audio | Music, dialogue and environmental feedback |
| Performance | Stuttering, loading and frame stability |

Score each category out of 10 based on actual evidence.

If videos are unavailable, capture the existing game and document observable defects. Never fabricate a comparison.

## 1.2 Technical audit

Identify:

- Broken dependencies.
- Missing assets.
- Rendering errors.
- Collision inaccuracies.
- Animation defects.
- Unused legacy interfaces.
- Excessive draw calls.
- Memory allocation problems.
- Audio routing issues.
- Save compatibility risks.
- Android-specific problems.
- Unnecessary per-frame processing.
- Missing automated test coverage.

Run the existing automated tests and produce a baseline report.

### Phase completion requirements

- Current gameplay captured.
- Existing defects documented.
- Root causes identified.
- Performance baseline established where supported.
- Existing tests executed.
- Implementation dependencies understood.

---

# PHASE 02 — GRAPHICS, ENVIRONMENT AND PHYSICS OVERHAUL

**Priority:** Critical  
**Estimated duration:** Weeks 1–3

## 2.1 Fix floating trains permanently

The trains must appear physically connected to railway tracks.

Inspect every locomotive, coach, Metro train and moving railway vehicle.

Verify:

- Wheel tread height.
- Bogie placement.
- Rail-head height.
- Track gauge.
- Model origins.
- Imported model scale.
- Platform clearance.
- Coach alignment.
- Train-to-train connections.
- Collision envelope alignment.

Use the existing geometry measurements and railway alignment systems as the source of truth.

The current rail-head height is approximately:

```text
Y = 0.34
```

Validate this against the actual rendered geometry.

For each train model, calculate the appropriate placement from its measured wheel-contact position.

Do not apply one arbitrary vertical offset to every model.

Implement or improve:

- Wheel contact shadows.
- Underbody ambient shading.
- Grounded bogie shadows.
- Directional shadow alignment.
- Consistent vehicle placement across recycled track segments.

Test stationary trains, moving trains, combined coaches and distant LOD models.

### Acceptance criteria

- No visible gap between wheels and rails.
- No wheels buried unnaturally beneath the tracks.
- No floating coaches.
- No abrupt vertical movement during recycling.
- Collision volumes remain consistent with visible geometry.

---

## 2.2 Fix player grounding

Inspect the existing runner motor and support solver.

Improve:

- Foot placement.
- Landing stability.
- Running animation synchronization.
- Ground contact.
- Train-roof contact.
- Bridge traversal.
- Ramp transitions.
- Jump anticipation.
- Landing recovery.
- Roll-to-run transitions.

Use the existing fixed-step movement system.

Avoid adding competing physics bodies or animation-driven movement that changes gameplay positions.

The character must appear firmly connected to the surface while running.

Add appropriate visual feedback:

- Small dust particles on suitable ground surfaces.
- Footstep timing synchronized with actual foot contact.
- Shadow softness that responds to jump height.
- Subtle landing compression.
- Controlled body lean during lane changes.

---

## 2.3 Remove blurry and muddy graphics

The environment must have clear textures, attractive lighting and readable depth.

Review the existing mobile rendering configuration.

Improve the following:

| Feature | Target |
|---|---|
| Tonemapping | ACES or tested Filmic alternative |
| Texture filtering | Anisotropic filtering where appropriate |
| Texture compression | Mobile-supported ASTC/ETC2 configuration |
| Mipmaps | Enabled for appropriate 3D textures |
| Fog | Subtle atmospheric depth |
| Directional shadows | Two-split mobile shadows |
| Contact shadows | Lightweight grounded shadows |
| UV padding | 16–32 px where atlas resolution permits |
| Texture materials | Consistent PBR properties |
| Dynamic resolution | Performance-aware quality scaling |

Inspect the existing ACES lighting, physical sky, fog and adaptive rendering settings before changing them.

Prevent:

- Excessive fog.
- Washed-out colors.
- Overexposed surfaces.
- Plastic-looking skin.
- Wet-looking ground.
- Muddy railway ballast.
- Blurry buildings.
- Texture stretching.
- Repeating texture seams.
- Black or excessively dark materials.
- Distant texture shimmering.

Use material-specific roughness, metallic values, normal maps and ambient occlusion.

Maintain strong visual contrast between gameplay obstacles and decorative scenery.

---

## 2.4 Improve Indian railway environments

Build environments that feel unmistakably Indian.

Include appropriately optimized environmental details such as:

### Railway station

- Bilingual station name boards.
- Platform numbers.
- Indian railway signage.
- Platform benches.
- Passenger waiting areas.
- Luggage.
- Station clocks.
- Railway lighting.
- Footbridges.
- Ticket counters.
- Small decorative shops.

### Railway track

- Ballast.
- Concrete sleepers.
- Steel rails.
- Track fasteners.
- Overhead electrical infrastructure.
- Railway signal artwork.
- Boundary walls.
- Maintenance structures.
- Vegetation.

### Indian surrounding areas

- Chai stalls.
- Street vendors.
- Auto-rickshaws.
- Scooters.
- Water tanks.
- Rooftop architecture.
- Residential neighborhoods.
- Market streets.
- Colorful shopfronts.
- Local vegetation.
- Riverfront or ghat environments.
- Industrial railway yards.

Use existing Indian territory generation and modular environment systems.

Introduce visual variety through reusable environment modules and themed scenery.

### Proposed environment progression

| Area | Visual identity |
|---|---|
| Platform 7 | Warm, lively railway station |
| Chai Chowk | Vendors, colorful stalls and residential scenery |
| City Crossing | Dense urban environment and elevated roads |
| Riverside Ghat | Water, stone steps and greenery |
| Industrial Yard | Steel structures and industrial lighting |
| Night Railway | Evening lighting and illuminated station details |

Ensure transitions are visually smooth and do not interrupt gameplay.

Decorative objects must never accidentally become gameplay obstacles.

---

## 2.5 Camera improvement

Improve the existing third-person chase camera.

The camera should provide:

- Clear visibility of upcoming obstacles.
- Comfortable viewing distance.
- Strong forward movement sensation.
- Smooth lateral movement.
- Subtle lane-change banking.
- Responsive jump following.
- Controlled landing feedback.
- Gradual speed-dependent field of view.
- Stable roof and bridge traversal.
- Protection against scenery blocking the player.

Avoid excessive camera shake, aggressive zooming and motion that creates discomfort.

Preserve the current successful camera settings as the initial tuning baseline.

---

# PHASE 03 — CHARACTER AND ANIMATION OVERHAUL

**Priority:** High  
**Estimated duration:** Weeks 2–4

## 3.1 Six playable characters

Our game currently supports four distinct playable identities and multiple outfits.

Expand the roster to six unique playable characters.

### Male characters

| Character | Personality | Appearance |
|---|---|---|
| Inzy | Energetic, mischievous and fearless | Rust jacket, denim and sneakers |
| Aarav | Calm, stylish and confident | Casual urban commuter clothing |
| Kabir | Athletic and competitive | Sporty jacket, joggers and running shoes |

### Female characters

| Character | Personality | Appearance |
|---|---|---|
| Meera | Clever, confident and independent | Blue streetwear and fitted denim |
| Anaya | Adventurous and energetic | Coral sportswear and ponytail |
| Kavya | Creative, expressive and determined | Contemporary Indian fusion streetwear |

Kabir and Kavya are proposed new original characters.

Retain Rohan as an adult phone-owner character.

All playable characters should have:

- Distinct silhouettes.
- Different facial features.
- Unique hairstyles.
- Individual clothing.
- Recognizable color palettes.
- Natural body proportions.
- Character-specific idle gestures.
- Character portraits.
- Appropriate reaction sounds.
- Original personality descriptions.

Do not create six identical models with different clothing colors.

---

## 3.2 Asset production

Prioritize the existing original character production pipeline.

Where additional assets are necessary, investigate commercially usable resources:

- MakeHuman.
- Quaternius.
- Kenney.
- Poly Haven.
- Approved CC0 character libraries.
- Properly licensed animation sources.

Verify the individual licenses and redistribution conditions before use.

For every imported asset, document:

```text
Asset name
Original creator
Source URL
License
Commercial usage permission
Attribution requirement
Download or source checksum
Modified files
Destination folder
```

---

## 3.3 Character rigging

Maintain compatibility with the existing approximately 56-bone character rigs.

Use Godot's humanoid retargeting tools or the existing validated offline retargeting pipeline where appropriate.

Validate:

- Skeleton rest poses.
- Bone orientation.
- Root movement.
- Hip positions.
- Shoulder alignment.
- Knee bending.
- Elbow movement.
- Wrist sockets.
- Foot placement.
- Skin weights.
- Clothing deformation.
- Hair clipping.

Share animation libraries only when the underlying rigs are compatible.

Never force incompatible character proportions onto an identical animation library.

Prevent:

- Twisted limbs.
- Broken shoulders.
- Rubber-like arms.
- Floating feet.
- Clothing intersecting the body.
- Collapsed facial geometry.
- Stretched textures.
- Unnatural running poses.

---

## 3.4 Required animation library

Every playable character must support:

| Animation | Purpose |
|---|---|
| Idle | Character selection and waiting |
| Walk | Story movement |
| Sprint | Primary gameplay |
| Jump | Obstacle avoidance |
| Landing | Smooth return to running |
| Slide | Passing underneath obstacles |
| Roll | Rapid recovery and movement |
| Stumble | Appropriate impact feedback |
| Look back | Chase expression |
| Phone handoff | Opening story |
| Reaction | Story presentation |
| Caught | End-of-run presentation |
| Victory | Reward and unlock celebration |

Animations should blend smoothly without interfering with authoritative gameplay timing.

---

## 3.5 Character selection screen

Improve the current character selection interface.

Include:

- Live 3D character preview.
- Rotatable character turntable.
- Idle animation.
- Dedicated preview lighting.
- Character name.
- Character description.
- Navigation arrows.
- Swipe navigation.
- Outfit selection.
- Unlock requirements.
- Coin price where applicable.
- Token redemption.
- Equipped indicator.
- Select button.
- Unlock animation.

Preserve all previously unlocked characters.

Keep existing four base runners available without additional purchase.

Introduce Kabir and Kavya through earned progression with configurable unlock costs.

The same character must never appear simultaneously as both the runner and the phone owner.

---

# PHASE 04 — PROFESSIONAL ANDROID UI/UX OVERHAUL

**Priority:** High  
**Estimated duration:** Weeks 3–5

## 4.1 Visual design system

Develop a cohesive arcade interface based on the existing game identity.

### Primary color palette

| Color | Hex | Usage |
|---|---|---|
| Gold | `#FFBF36` | Primary buttons, rewards and coins |
| Navy | `#10283D` | Panels, outlines and backgrounds |
| Teal | `#18B8A6` | Active states and positive feedback |
| Ivory | `#FFF3D8` | Text and highlights |
| Terracotta | `#C65335` | Indian visual accents |
| White | `#FFFFFF` | High-contrast labels |

### Interface style

- Rounded arcade buttons.
- Clear visual hierarchy.
- Consistent iconography.
- High-contrast text.
- Subtle shadows.
- Attractive button depth.
- Responsive layouts.
- Smooth transitions.
- Reward animations.
- Consistent spacing.

Avoid clutter, unnecessary decorative panels, tiny text and confusing navigation.

---

## 4.2 Free UI resources

Research and verify appropriate assets from:

- https://kenney.nl/assets
- https://quaternius.com/
- https://game-icons.net/
- https://fonts.google.com/
- https://itch.io/game-assets/free
- https://polyhaven.com/

Evaluate:

- Kenney UI Pack.
- Kenney Game Icons.
- Kenney Mobile Controls.
- Suitable arcade button packs.
- Licensed mobile interface icons.
- Appropriate nine-slice panel artwork.

Use existing licensed resources before importing replacements.

### Typography

Recommended font families:

| Usage | Font |
|---|---|
| Game titles | Fredoka |
| Arcade buttons | Chakra Petch |
| Score counters | Fredoka Bold |
| Body text | Rubik |
| Hindi subtitles | Noto Sans Devanagari |
| Hindi headings | Teko |

Verify commercial usage and include applicable font licenses.

Keep the number of loaded font families reasonable for mobile memory usage.

---

## 4.3 Responsive mobile layout

Support:

- 16:9.
- 18:9.
- 19.5:9.
- 20:9.
- Punch-hole cameras.
- Display notches.
- Gesture navigation bars.
- Different Android screen densities.

Use:

```gdscript
DisplayServer.get_display_safe_area()
DisplayServer.get_display_cutouts()
```

Extend the existing safe-area implementation.

Test the current `canvas_items` and `expand` configuration before considering a switch to `keep_width`.

Choose the configuration that maintains consistent layout across all target devices.

Requirements:

- Minimum 48 dp touch targets.
- No hidden controls.
- No overlapping text.
- No stretched icons.
- No buttons beneath display cutouts.
- No unwanted movement input from menu interaction.

---

## 4.4 Required screens

### A. Splash and loading screen

- Existing original story artwork.
- Game logo.
- Loading indicator.
- Real loading progress where available.
- Smooth transition into the home screen.
- No blank screen during asset warm-up.

### B. Main menu

Use the live railway station environment.

Display:

```text
┌──────────────────────────┐
│ Coins          Settings  │
│                          │
│   INDIAN SUBWAY RUNNER   │
│                          │
│    Live 3D Character     │
│                          │
│          RUN             │
│                          │
│ Characters      Shop     │
│ Missions        Records  │
│       Replay Story       │
└──────────────────────────┘
```

The selected character should perform an idle animation.

The environment should contain subtle background movement.

The Run button must be the dominant action.

### C. Gameplay HUD

Display:

- Score.
- Distance.
- Collected coins.
- Score multiplier.
- Active power-up duration.
- Pause button.

Keep the center of the gameplay screen clear.

Avoid unnecessary instructions or decorative elements during active runs.

### D. Pause screen

Include:

- Resume.
- Restart.
- Settings.
- Main Menu.

Pause must freeze gameplay, story timing and relevant audio correctly.

### E. Settings screen

Include:

```text
SETTINGS

Music                 ON/OFF
Music Volume          Slider

Sound Effects         ON/OFF
Effects Volume        Slider

Character Voices      ON/OFF
Voice Volume          Slider

Graphics Quality      Low / Medium / High

Subtitles             English / Hindi / Off

Haptic Feedback       ON/OFF

Replay Story

Credits

Back
```

Make the settings panel scrollable on smaller screens.

Settings opened from Pause must return to Pause without automatically resuming gameplay.

### F. Shop

Include:

- Current wallet.
- Available upgrades.
- Character outfits.
- Token redemption.
- Clear item prices.
- Purchase confirmation where necessary.
- Insufficient balance feedback.
- Already-owned indicators.

Use existing earned currency and transaction systems.

### G. Missions and records

Display actual player achievements.

Include:

- Best score.
- Longest distance.
- Total collected coins.
- Completed runs.
- Mission progress.
- Earned rewards.

Avoid fabricated statistics.

### H. Game over and results

Show:

- Phone recovery outcome.
- Final score.
- Best score.
- Distance traveled.
- Earned coins.
- Record celebration.
- Earned mystery boxes.
- Play Again.
- Main Menu.

Only display rewards that have actually been committed to player progression.

---

# PHASE 05 — AUDIO SYSTEM, MUSIC AND CHARACTER VOICES

**Priority:** Critical  
**Estimated duration:** Weeks 2–5

## 5.1 Audio architecture

Improve the existing audio bus architecture.

Maintain the following structure:

```text
Master
├── BGM
├── SFX
│   ├── Ambient
│   ├── Foley
│   └── UI
└── Voice
```

The existing Voice bus currently routes through SFX.

Separate it so disabling sound effects does not disable character voices.

Ensure all audio controls operate independently.

---

## 5.2 Background music

Create a coherent musical identity for the game using original or appropriately authorized musical material.

### Main menu

- Calm Indian instrumental atmosphere.
- Light percussion.
- Subtle melodic elements.
- Railway ambience.
- Gentle anticipation.

### Opening cinematic

- Emotional storytelling.
- Increasing tension.
- Dramatic transition into pursuit.
- Clear space for spoken dialogue.

### Active gameplay

- Energetic rhythm.
- Indian percussion influences.
- Catchy original arcade energy.
- Seamless looping.
- Increasing intensity as speed rises.

### Pause

- Reduced intensity.
- Gentle background atmosphere.
- Smooth volume transition.

### Game over

- Short musical resolution.
- Recovery feedback.
- Smooth return to menu music.

### Reward screen

- Brief celebratory feedback.
- Satisfying unlock sounds.

Retain existing authorized recordings where suitable.

Do not use copyrighted reference songs or recognizable melodies from other games.

---

## 5.3 Character voices

Implement genuine character dialogue using authorized human recordings.

Maintain the project's human-recorded audio policy.

Create a recording brief for each character and event.

### Suggested original dialogue

| Event | Hindi / Hinglish | English |
|---|---|---|
| Run starts | Chalo, shuru karte hain! | Let's get moving! |
| Owner reacts | Arre! Mera phone! | Hey! My phone! |
| Chase starts | Ruko! | Stop! |
| Near miss | Baal baal bache! | That was close! |
| Power-up | Ab maza aayega! | Now we're talking! |
| New record | Kamaal kar diya! | What a run! |
| Caught | Pakde gaye! | Caught! |
| Recovery | Phone mil gaya! | Got my phone back! |

These are proposed original lines. Review them against character personalities before recording.

Implement:

- Event priorities.
- Cooldowns.
- Randomized line selection.
- Character-specific voice banks.
- Subtitle synchronization.
- Dialogue interruption rules.
- Audio focus management.
- Voice-enabled and voice-disabled behavior.

If a recording is unavailable, display an appropriate authored subtitle and record the missing asset in the production checklist.

Never present unrelated human reactions as recorded dialogue.

---

## 5.4 Environmental sound

Improve spatial audio for:

- Approaching trains.
- Passing trains.
- Wheel clatter.
- Railway horns.
- Station announcements.
- Crowd ambience.
- Chai vendors.
- Footsteps on ballast.
- Footsteps on metal.
- Wind.
- Street traffic.
- Evening environments.

Use the existing positional audio infrastructure and `AudioStreamPlayer3D` where appropriate.

Sound direction and distance must match actual in-game objects.

---

## 5.5 Gameplay sound effects

Provide satisfying audio feedback for:

- Button taps.
- Lane changes.
- Jumping.
- Landing.
- Sliding.
- Rolling.
- Coin collection.
- Coin streaks.
- Power-up activation.
- Power-up expiration.
- Magnet activation.
- Close encounters.
- Collisions.
- Mystery boxes.
- Character unlocking.
- New records.

Prevent excessive repetition and overlapping noise.

---

## 5.6 Music ducking

Automatically reduce background music when an audible character voice plays.

Use the existing audio manager or a tested sidechain compressor configuration.

Avoid applying two competing ducking systems simultaneously.

Requirements:

- Smooth reduction.
- Clear speech intelligibility.
- Smooth restoration.
- No ducking for silent captions.
- No permanent reduction after interruption.
- Correct pause and background behavior.

---

## 5.7 Persistent audio settings

Implement independent toggles and volume sliders.

Each setting must:

1. Apply immediately.
2. Persist after closing the game.
3. Restore correctly after reopening.
4. Respect Android audio focus.
5. Retain the chosen volume when muted.
6. Remain independent from the other categories.

Extend the existing progression store with a backward-compatible preferences schema, or use a dedicated settings file with clear ownership of each setting.

Avoid maintaining conflicting copies of the same preference.

Preserve existing music and sound-effect preferences during migration.

---

# PHASE 06 — COMPLETE OPENING STORY CINEMATIC

**Priority:** Critical  
**Estimated duration:** Weeks 5–6

## 6.1 Story direction

### Working title

**The Platform Chase**

### Setting

A busy Indian railway station during a warm, energetic morning.

### Protagonist

The currently selected playable character.

### Pursuer

A separate, eligible adult phone-owner character.

### Opening value

An ordinary moment at a railway station.

### Conflict

A fictional phone incident creates an unexpected confrontation between two characters.

### Turning point

The owner notices the phone has changed hands and calls out.

### Closing value

The characters enter a fast-paced chase through the railway environment.

### Ending

The owner recovers the phone when the runner is caught.

Preserve the existing storyline.

Do not reintroduce the obsolete ticket-collector narrative.

The phone remains a narrative prop and must never become a currency reward or collectible inventory item.

---

## 6.2 Cinematic timeline

Create a skippable 27-second introduction.

### Scene 1 — Establishing shot

**Time: 0–7 seconds**

Show:

- Wide railway station environment.
- Station name board.
- Train waiting at the platform.
- Passengers.
- Chai stall.
- Warm morning sunlight.
- Environmental movement.

Audio:

- Station ambience.
- Railway sounds.
- Subtle introductory music.

Camera:

- Slow cinematic movement toward the platform.
- Establish the atmosphere and location.

### Scene 2 — Character introduction

**Time: 7–12 seconds**

Show:

- Selected playable character.
- Character-specific idle animation.
- Facial expression.
- Phone owner nearby.
- Brief interaction between characters.

Camera:

- Medium character framing.
- Controlled movement.
- Clear facial readability.

### Scene 3 — The incident

**Time: 12–16 seconds**

Present the abstract fictional phone-handoff event.

Show:

- The narrative phone changing holder.
- Owner's surprised expression.
- Runner's reaction.
- A brief moment of silence.
- Increased musical tension.

Suggested dialogue:

> Owner: “Arre! Mera phone!”

### Scene 4 — The chase begins

**Time: 16–21 seconds**

Show:

- Owner reacting.
- Runner looking back.
- Dramatic facial expression.
- Characters beginning to move.
- Background crowd reacting appropriately.

Suggested dialogue:

> Owner: “Ruko!”

Introduce rising chase music.

### Scene 5 — Escape

**Time: 21–24.6 seconds**

Show:

- Increasing movement.
- The runner preparing to sprint.
- Camera moving toward the gameplay angle.
- The owner following.
- Clear view of the railway route.

### Scene 6 — Gameplay handoff

**Time: 24.6–27 seconds**

Integrate the existing 2.4-second opening movement sequence as the final gameplay transition.

Ensure the phone transfer occurs only once across the expanded cinematic.

Maintain:

- Existing gameplay position.
- Camera continuity.
- Runner velocity.
- Animation phase.
- Pursuer separation.
- Correct phone ownership.
- Existing route initialization.
- Correct player input activation.

Fade the HUD into view.

Begin active gameplay immediately.

---

## 6.3 Cinematic technical requirements

Use appropriate Godot features:

- AnimationPlayer.
- Tween.
- Camera3D.
- Existing story actor motion.
- Existing phone attachment system.
- Existing fixed-step story presentation.
- Audio manager.
- Subtitle presentation layer.

Implement:

- Skip button.
- Replay Story button.
- First-run story completion preference.
- Touch and keyboard skip support.
- Pause support.
- Android background support.
- Immediate interruption recovery.
- Safe transitions into gameplay.

### First-run behavior

```text
Launch
  ↓
Home
  ↓
Run
  ↓
Full cinematic
  ↓
Gameplay
```

### Returning-player behavior

```text
Home
  ↓
Run
  ↓
Existing short opening
  ↓
Gameplay
```

### Replay behavior

```text
Home
  ↓
Replay Story
  ↓
Full cinematic
  ↓
Gameplay
```

Skipping must fast-forward to a valid gameplay state without duplicating rewards, phone props, run receipts or Headstart consumption.

---

# PHASE 07 — GAMEPLAY POLISH AND PLAYER EXPERIENCE

## 7.1 Controls

Improve responsiveness for:

- Swipe left.
- Swipe right.
- Swipe up.
- Swipe down.
- Rapid consecutive swipes.
- Buffered jump input.
- Lane switching during jumps.
- Rolling during permitted movement states.

Maintain desktop keyboard support for testing.

Prevent:

- Accidental swipes.
- Double-triggered gestures.
- Input during menus.
- Input during cinematic transitions.
- Touch events leaking between UI and gameplay.

---

## 7.2 Gameplay satisfaction

Improve game feel using:

- Coin collection feedback.
- Subtle pickup animations.
- Combo effects.
- Small particle bursts.
- Power-up indicators.
- Impact feedback.
- Character reactions.
- Smooth acceleration.
- Controlled camera response.
- Optional vibration.

Enable Android vibration support in the export configuration if required.

Respect the player's haptic feedback preference.

---

## 7.3 Difficulty progression

Review the existing procedural route planner.

Ensure:

- Early gameplay is approachable.
- Difficulty increases gradually.
- Every generated sequence has a reachable route.
- Obstacles remain readable.
- Higher speed preserves sufficient reaction time.
- Train-roof transitions remain achievable.
- Decorative scenery never blocks necessary visibility.

Maintain existing deterministic route-validation tests.

Do not introduce unavoidable obstacle combinations.

---

# PHASE 08 — MOBILE PERFORMANCE OPTIMIZATION

**Priority:** Critical  
**Estimated duration:** Weeks 6–7

The game must perform smoothly on mid-range Android devices.

## 8.1 Graphics quality presets

Implement three functional quality levels.

| Feature | Low | Medium | High |
|---|---|---|---|
| 3D render scale | 0.67–0.75 | 0.75–0.85 | 0.85–1.0 |
| Shadow resolution | 1024 | 2048 | 2048 |
| Shadow distance | Short | Medium | Extended |
| Environment density | Reduced | Standard | Enhanced |
| Particle effects | Minimal | Balanced | Full |
| Decorative crowd | Reduced | Standard | Increased |
| Texture quality | Optimized | Standard | High |
| Target FPS | 60 | 60 | 60 |

Treat these as initial tuning targets.

Retain adaptive quality adjustments based on measured device performance.

Quality settings must never change collision behavior, scoring, obstacle generation or gameplay fairness.

---

## 8.2 Optimization techniques

Use:

- Object pooling.
- Mesh instancing.
- MultiMeshInstance3D where appropriate.
- Material sharing.
- Texture atlases.
- Geometry LOD.
- Visibility ranges.
- Frustum culling.
- Prewarmed shaders and resources.
- Recycled environment segments.
- Cached character instances.
- Limited transparent geometry.
- Efficient particle systems.

Avoid:

- Continuous scene instantiation during running.
- Unnecessary `queue_free()` cycles.
- Large per-frame allocations.
- Unnecessary physics objects.
- Unique high-resolution materials for minor props.
- Expensive real-time global illumination.
- Excessive transparent layers.
- Heavy post-processing.
- Repeated scene-tree searches during gameplay.

Measure performance before and after optimization.

---

## 8.3 Performance acceptance targets

| Metric | Target |
|---|---|
| Gameplay frame rate | 60 FPS |
| Frame-time p95 | ≤ 16.67 ms on recommended settings |
| Loading | No prolonged blank screen |
| Memory | Stable during extended sessions |
| Gameplay duration test | Minimum 20 minutes |
| Replay test | 50 consecutive restarts |
| Crash count | Zero during acceptance testing |
| Save corruption | Zero |
| Major visual glitches | Zero unresolved critical issues |

Test separately on:

- Oppo A3 Pro 5G.
- A second mid-range Android device with an Adreno GPU.
- Desktop development environment.
- Mobile Vulkan rendering environment.

Use actual Android performance measurements before claiming 60 FPS.

Desktop rendering and software Vulkan screenshots cannot establish physical-device performance.

---

# PHASE 09 — SAVE SYSTEM AND COMPATIBILITY

Protect the existing progression system.

The current save implementation uses versioned progression data with backup generations.

Extend it safely to support:

- New character IDs.
- Selected character.
- Existing owned outfits.
- Character unlocks.
- Music volume.
- Effects volume.
- Voice volume.
- Voice enablement.
- Subtitle language.
- Graphics quality.
- Haptic feedback.
- Full introduction completion.

Preserve:

- Best score.
- Distance records.
- Wallet balance.
- Lifetime coins.
- Mystery boxes.
- Existing Headstarts.
- Skin tokens.
- Upgrades.
- Pending rewards.
- Uncommitted run recovery.

Implement migration tests for legacy saves, damaged saves and interrupted writes.

Never overwrite a valid newer save with incompatible older data.

Do not allow replay, application interruption or cinematic skipping to grant duplicate rewards.

---

# PHASE 10 — ASSET SOURCING AND LICENSING

Use only commercially appropriate and authorized resources.

### Recommended sources

| Resource | Intended usage |
|---|---|
| Kenney | UI, icons and interface elements |
| Quaternius | Compatible character and environment assets |
| MakeHuman | Original character production |
| Poly Haven | PBR textures and environmental resources |
| Google Fonts | Licensed typography |
| OpenGameArt | Individually verified game assets |
| Freesound | Individually verified environmental recordings |
| Sketchfab | Individually licensed compatible 3D models |

Prefer:

- CC0.
- Public domain.
- SIL Open Font License.
- Commercially compatible permissive licenses.
- CC BY with complete attribution.
- Original commissioned content.

Reject:

- Ripped commercial game assets.
- Unverified downloads.
- Noncommercial-only assets.
- Assets that prohibit required modifications.
- Unauthorized recordings.
- Unlicensed fonts.
- Unauthorized character likenesses.

Maintain a complete asset manifest and an accessible in-game Credits screen.

---

# PHASE 11 — AUTOMATED TESTING AND MANUAL QA

**Priority:** Mandatory  
**Estimated duration:** Throughout development and Weeks 7–8

Run the existing Godot headless smoke workflow and all applicable regression tests.

The current repository includes 36 automated test scripts.

Preserve their meaningful coverage.

When an approved feature changes an existing expectation, update the relevant test to verify the new behavior while retaining previous safety and gameplay guarantees.

## Required automated tests

### Gameplay

- Lane movement.
- Jump physics.
- Roll and slide.
- Collision detection.
- Train traversal.
- Roof support.
- Bridge movement.
- Moving obstacles.
- Route reachability.
- Object recycling.

### Characters

- Six unique playable identities.
- Correct roster eligibility.
- Different runner and owner identities.
- Required animation clips.
- Skeleton compatibility.
- Character selection persistence.
- Unlock transactions.
- Missing-model fallback.

### Story

- Full introduction.
- Short introduction.
- Skip during every cinematic section.
- Replay Story.
- Pause during story.
- Application backgrounding.
- Phone ownership.
- Phone recovery.
- Seamless camera transition.
- Single run initialization.
- Single reward receipt.

### Audio

- Music independent from sound effects.
- Voices independent from sound effects.
- Volume persistence.
- Voice ducking.
- Disabled voice behavior.
- Subtitle-only playback.
- Android audio focus.
- Audio cleanup after replay.

### UI

- Safe-area layout.
- Character selection.
- Navigation.
- Settings.
- Android Back behavior.
- Pause and resume.
- Shop transactions.
- Results screen.
- Reward acknowledgement.
- Failed-save handling.

### Save system

- Legacy save migration.
- New preference defaults.
- Interrupted saves.
- Backup recovery.
- Existing ownership preservation.
- Duplicate transaction prevention.

---

## Required manual visual verification

Capture actual rendered gameplay evidence for:

1. Splash screen.
2. Main menu.
3. All six character previews.
4. Opening cinematic.
5. Phone handoff.
6. Gameplay transition.
7. Normal running.
8. Jumping.
9. Rolling.
10. Lane switching.
11. Train wheel grounding.
12. Moving trains.
13. Train-roof gameplay.
14. Bridge traversal.
15. Station environment.
16. Additional environment themes.
17. Night environment.
18. Settings screen.
19. Hindi subtitles.
20. English subtitles.
21. Shop.
22. Character unlock.
23. Pause screen.
24. Phone recovery.
25. Results screen.

Inspect captured images visually.

A successful screenshot generation command alone does not establish acceptable visual quality.

---

# PHASE 12 — ANDROID BUILD AND RELEASE PREPARATION

Use the project's existing Android build workflow.

Maintain compatibility with:

```text
Godot 4.7.2 Stable
Matching Godot export templates
Android SDK Platform 35
Android Build Tools 35.0.1
JDK 17
ARM64 architecture
```

Verify the active project configuration against the latest repository requirements.

Preserve the existing package identifier:

```text
com.inzyhere.indiansubwayrunner
```

Prepare:

- Internal Android debug APK.
- Build logs.
- APK checksum.
- Installation instructions.
- Performance report.
- Gameplay screenshots.
- Known issues.
- Changelog.
- Asset license manifest.

Do not publish a public release or upload an APK to an app store without explicit approval.

---

# 13. IMPLEMENTATION SCHEDULE

Use this eight-week roadmap as a planning estimate.

| Week | Main objective | Expected output |
|---|---|---|
| Week 1 | Audit, grounding and foundations | Verified baseline |
| Week 2 | Graphics, environment and character production | Improved railway world |
| Week 3 | Character animations and UI foundations | Visual overhaul build |
| Week 4 | Complete playable roster | Six-character build |
| Week 5 | Complete UI, audio and settings | Integrated arcade experience |
| Week 6 | Cinematic story integration | Story edition |
| Week 7 | Performance and compatibility | Optimized Android build |
| Week 8 | Regression testing and final polish | Internal release candidate |

The timeline assumes parallel art, programming, audio and QA work. Report any dependencies that affect it.

---

# 14. FINAL DEFINITION OF DONE

The overhaul is complete only when the following requirements are satisfied.

### Graphics

- [ ] Trains appear grounded.
- [ ] Character feet connect correctly with surfaces.
- [ ] Textures are clear.
- [ ] Lighting is visually appealing.
- [ ] No excessive fog or muddy materials.
- [ ] Indian environments feel detailed and recognizable.
- [ ] No major visual clipping.

### Characters

- [ ] Three distinct male characters.
- [ ] Three distinct female characters.
- [ ] Functional character selection.
- [ ] Correctly animated character models.
- [ ] Persistent character ownership.
- [ ] No duplicate runner-owner identities.

### Story

- [ ] Complete cinematic introduction.
- [ ] Functional skip button.
- [ ] Replay Story option.
- [ ] Short returning-player opening.
- [ ] Correct phone ownership.
- [ ] Seamless transition into gameplay.
- [ ] Correct recovery sequence.

### UI

- [ ] Professional main menu.
- [ ] Clean gameplay HUD.
- [ ] Functional settings.
- [ ] Functional pause menu.
- [ ] Character selection.
- [ ] Shop and missions.
- [ ] Results and rewards.
- [ ] Responsive Android layout.

### Audio

- [ ] Background music.
- [ ] Story-matched musical transitions.
- [ ] Authorized character dialogue.
- [ ] Environmental recordings.
- [ ] Positional train sounds.
- [ ] Independent music controls.
- [ ] Independent effects controls.
- [ ] Independent voice controls.
- [ ] Persistent volume settings.
- [ ] Hindi and English subtitles.

### Performance

- [ ] Physical-device performance tested.
- [ ] Graphics quality presets functional.
- [ ] Stable memory usage.
- [ ] No recurring major stutters.
- [ ] No persistent blank loading screen.
- [ ] No unresolved critical crashes.

### Quality assurance

- [ ] Existing meaningful tests preserved.
- [ ] New feature tests implemented.
- [ ] Save migration verified.
- [ ] Gameplay screenshots inspected.
- [ ] Asset licenses documented.
- [ ] Android APK successfully exported.
- [ ] Internal release candidate prepared.

---

# 15. REQUIRED DEVELOPMENT REPORTING FORMAT

After every completed implementation phase, provide a concise report using the following structure.

```text
PHASE NUMBER AND NAME

1. Issues discovered
2. Root causes identified
3. Changes implemented
4. Files created
5. Files modified
6. Assets integrated
7. Asset licenses verified
8. Automated tests executed
9. Tests passed and failed
10. Visual verification evidence
11. Performance measurements
12. Remaining limitations
13. Next implementation phase
```

Keep a persistent implementation tracker inside the repository so future development sessions can resume accurately.

Recommended documentation:

```text
docs/
├── MASTER_IMPLEMENTATION_PLAN.md
├── IMPLEMENTATION_PROGRESS.md
├── VISUAL_AUDIT.md
├── CHARACTER_ROSTER.md
├── STORY_CINEMATIC.md
├── AUDIO_PRODUCTION.md
├── ASSET_LICENSE_MANIFEST.md
├── PERFORMANCE_REPORT.md
├── QA_CHECKLIST.md
└── RELEASE_NOTES.md
```

Update these documents as implementation progresses.

---

# 16. FINAL EXECUTION INSTRUCTION

Begin by inspecting the existing repository and executing Phase 01.

Then proceed through the remaining phases in dependency order, continuing autonomously wherever authorized.

Do not repeatedly ask for confirmation about routine engineering decisions.

Do not consider documentation alone to be implementation.

Do not replace functioning systems simply to demonstrate progress.

Do not use placeholder models, silent audio files, fabricated performance reports or nonfunctional interface controls to mark tasks complete.

When external assets, authorized human recordings or physical Android testing are genuinely unavailable, complete all independent work and clearly identify those remaining dependencies.

Preserve the game's existing identity, progression, gameplay mechanics and original phone-chase storyline.

The final objective is to deliver a **beautiful, responsive, cinematic, culturally authentic and professionally polished Indian Subway Runner experience that players genuinely enjoy returning to.**

**Start the repository audit and implementation now.**