# Changelog

> **Last updated:** 2026-11-25  
> All notable changes are recorded here using Keep a Changelog conventions. No stable release exists; debug APK releases are identified below.
> Status vocabulary: Planned / In progress / Implemented / Tested / Verified.

**No Unity gameplay, scene, art, audio, test, Android build, or device verification is claimed.** Unity and legacy Kotlin/libGDX entries below are preserved only as history; ADR-0003 is **superseded** by ADR-0004.

## [Unreleased]

### 2026-11-25 — Authored GLB visuals and gameplay capture (`1.0.0`, smoke/capture/export tested)

#### Added

- `Tools/Blender/Scripts/generate_visual_glbs.py`, a deterministic pure-Python generator that writes 13 original textured/animated GLB assets into `godot/assets/models/` without requiring Blender.
- Authored GLB replacements for characters, train, low/high obstacles, coin, shield/magnet/boost power-ups, track/platform/station/props kits, with OBJ/primitive fallbacks retained in `godot/scripts/main.gd`.
- Animation-state wiring for player idle/run/jump/slide and pursuer idle/run.
- A polished mobile HUD with stat chips, chase-gap meter, case-file story panel, and original labels.
- `.github/workflows/godot-gameplay-capture.yml` plus an opt-in in-game capture harness that writes five 720x1280 gameplay PNG frames and fails on script/engine errors.

#### Changed

- Reframed the chase camera and added fog, sun shadows, fill light, and modular GLB environment instancing.
- Coin and power-up spin changed to the authored GLB-facing Z axis; gameplay lane, z-threshold, jump, slide, scoring, and chase-gap rules were preserved.
- Version bumped to `1.0.0` / code `5` in `godot/project.godot` and `godot/export_presets.cfg`.
- Status docs and the visual-asset inventory now distinguish authored GLB visuals from the rejected `0.1.3` flat placeholder build.

#### Fixed

- `power_text.upper()` changed to `power_text.to_upper()` after the smoke workflow caught a GDScript parse error.
- The gameplay capture workflow now passes `--audio-driver Dummy` to avoid ALSA errors in headless runners.
- Breakline `String`-typed names remain ASCII/underscore-safe (`Chapter`, `Score`, `ChaseGap`, `Coins`, `Distance`, `Power`) to avoid Godot 4 global-name parse errors.

#### Tested

- Structural GLB validation passed for all 13 assets: header/JSON/BIN chunks, accessors, bufferViews, meshes, materials, embedded PNG textures, animation channels, and bounds.
- Headless smoke runs `45518280174` and `45519025297` succeeded with Godot `4.7.2-stable`; no script errors, parse errors, or engine errors were present.
- Gameplay capture run `45518284923` succeeded with five 720x1280 RGBA frames; pixel analysis found nonblank frames and frame-to-frame motion.
- Push build run `45518994775` and release run `45519025297` succeeded; the release smoke gate passed before export.
- The `1.0.0` APK SHA-256 is `9db172007c8a9a25f1bfdb4548804e1bfd01de3c66a0d15cd751f0aedccd6bc7` and matches the published checksum.
- `aapt dump badging` reports package `com.inzyhere.indiansubwayrunner`, version `1.0.0` / code `5`, label `Indian Subway Runner`, and `arm64-v8a` native code.

#### Not verified

- No device installation, logcat, touch input, audible audio, immersive fullscreen behaviour, frame rate, or gameplay verification exists for `1.0.0`.
- No human visual sign-off exists; captured frames prove nonblank motion but not aesthetic acceptance. The old staged `/sdcard/Download/IndianSubwayRunner-debug.apk` still contains rejected `0.1.3` and must be replaced.

### 2026-11-25 — Runtime smoke fix (headless smoke and export tested)

#### Added

- `.github/workflows/godot-headless-smoke.yml` for manual headless Godot import plus a `--quit-after 120` smoke run with the log uploaded as an artifact.
- A headless smoke gate in `.github/workflows/godot-android-release.yml` that fails the release build on `SCRIPT ERROR`, `Parse Error`, or any `ERROR:` line in the smoke log.

#### Fixed

- GDScript parse errors from inferred `Variant` values in `godot/scripts/main.gd`: explicit `float` for `dt`, `maxf()` for spawn interval, and explicit `String` for power-up kind.
- Invalid Godot 4 `MeshInstance3D.material` assignments changed to `material_override`.
- Camera `look_at()` called before the camera was added to the scene tree, changed to add the child first.
- Bumped Godot and Android versions to `0.1.3` / code `4`.

#### Tested

- Smoke run `45512471537` succeeded from commit `846a065`; the smoke log contains no script errors, parse errors, or engine errors.
- Release run `45512629961` succeeded from commit `846a065` with the smoke gate enabled and replaced the Release assets at tag `godot-debug-apk`.
- APK SHA-256 is `8347b98ca7fb4f74af26b9e591f24a0958fa3a697b79a8367037a9f180fbbf05` and matches the published checksum.
- `aapt dump badging` reports package `com.inzyhere.indiansubwayrunner`, version `0.1.3` / code `4`, and `arm64-v8a` native code.
- `sha256sum -c` passed on the staged `/sdcard/Download/IndianSubwayRunner-debug.apk`.

#### Not verified

- No device installation, logcat, rendering, touch input, audible audio, immersive fullscreen behaviour, or gameplay evidence exists yet for `0.1.3`.

### 2026-11-25 — Clean-room gameplay pass (implemented and export tested)

#### Added

- Story case files with original Hindi-style ACP/constable/announcer dialogue, chapter titles, hints, and a start/retry overlay in `godot/scripts/main.gd`.
- Five rotating chapters with progressive chapter scores, backdrop changes, increasing speed, narrower spawn intervals, and two-lane waves after chapter 3.
- Guaranteed safe-lane wave spawning so every obstacle pattern leaves one playable lane.
- Train obstacles using the original `SM_Trains_Express_001.obj` model, train horn SFX, jump/slide barriers, coin trails, and score rewards for cleared obstacles.
- Shield, magnet, and sprint-boost power-ups using the original power-up models, plus HUD status for active effects.
- Distance HUD, power-up HUD, chapter HUD, timed status messages, camera shake on impact, and near-capture restart flow.

#### Changed

- Bumped Godot and Android versions to `0.1.2` / code `3`.
- Corrected the clean-room research record to name ADR-0004 as the active binding decision.
- Hardened gameplay updates with clamped delta time and explicit typed state collections.

#### Checked

- Static scan found zero undeclared `_`-prefixed identifiers, balanced brackets/braces, and 17 existing `res://` asset references.
- `git diff --check` found no whitespace errors.

#### Tested

- Release run `45510290459` exported and published `0.1.2` / code `3` from commit `a620f52`.
- APK SHA-256 is `518b8f30d15c8335eca41fb70543a465f0cd01359805f571a6dc16b48ded5267` and matches the published checksum.
- `aapt dump badging` reports package `com.inzyhere.indiansubwayrunner`, version `0.1.2` / code `3`, and `arm64-v8a` native code; `aapt dump xmltree` reports `android:screenOrientation=0x1`.
- `sha256sum -c` passed on the staged `/sdcard/Download/IndianSubwayRunner-debug.apk`.

#### Not verified

- No Godot import, GDScript execution, rendering, input, audio playback, installation, or device gameplay is verified for `0.1.2` yet.

### 2026-11-25 — Portrait runtime hotfix (export tested)

#### Fixed

- Declared `_hud` in `godot/scripts/main.gd`; the missing declaration prevented GDScript parsing and explains the blank main scene after the Godot splash screen.
- Switched the Godot project and Android export preset to portrait: `720x1280` viewport, `window/handheld/orientation=1`, `screen/orientation=1`, fullscreen, and `canvas_items`/`expand` stretch settings. Android immersive mode remains enabled.
- Corrected the Android version-code key to Godot 4.7's `version/code`; the incorrect `version_code` key exported version code `1` instead of `2`.

#### Changed

- Bumped the Godot/Android version to `0.1.1` / code `2` so the rebuilt debug APK can replace the earlier installed build.
- Corrected status docs to state that the first published APK was not playable and that runtime behaviour remains unverified.

#### Tested

- Release run `45508181618` succeeded from commit `fb277a0` and replaced the Release assets at tag `godot-debug-apk`.
- Hotfix APK SHA-256: `3d7d8ed10c4ed61fab50376fe7a8f7fc6610cc7f71900793df5a9ddc682b91a3`; local `sha256sum -c` passed when it was staged to `/sdcard/Download/IndianSubwayRunner-debug.apk`.
- `aapt dump badging` reports package `com.inzyhere.indiansubwayrunner`, version `0.1.1` / code `2`, and `arm64-v8a` native code.
- `aapt dump xmltree` reports `android:screenOrientation=0x1` (portrait).

#### Not verified

- No device retest, logcat, rendering, touch input, audio, immersive fullscreen behaviour, or gameplay evidence exists yet for the corrected APK.

### 2026-11-25 — Public GitHub Release delivery (tested)

#### Added

- `.github/workflows/godot-android-release.yml` for manual, artifact-independent delivery: secret-free Godot Android export, SHA-256 checksum, and GitHub Release asset upload with the automatic `GITHUB_TOKEN`.
- Public Release delivery docs in `docs/godot-android-build.md` covering the build workflow, release workflow, permissions, and evidence boundary.

#### Changed

- `README.md`, `PROJECT_STATUS.md`, `ARCHITECTURE.md`, `SECURITY.md`, `CONTRIBUTING.md`, and ADR-0004 now describe GitHub Release delivery and public repository visibility.
- Repository visibility changed to public after owner approval; no payment method, spending limit, Unity credential, repository secret, or release key was added.

#### Fixed

- Corrected Godot 4.7.2 debug keystore environment variable names in both Android workflows and the local build docs: `DEBUG_PATH`, `DEBUG_USER`, and `DEBUG_PASSWORD`. The first release run reached the export step but failed because only the path variable was recognized.

#### Tested

- Release run `45505392990` succeeded and published tag `godot-debug-apk` with the APK and SHA-256 checksum assets.
- Downloaded APK SHA-256 matches the published checksum: `884a86a3dca7240cdab94e80af0ab67d254a4de6926079eaf63c0c6736b3da3e`.
- `aapt dump badging` reports package `com.inzyhere.indiansubwayrunner`, version `0.1.0` / code `1`, debuggable application, and `arm64-v8a` native code.

#### Not implemented

- No device installation, logcat, rendering, input, audio, performance, or gameplay verification exists yet.

### 2026-11-25 — Active Godot prototype foundation (unverified)

#### Added

- [ADR-0004](docs/decisions/architecture-decisions.md) as the active binding decision: Godot 4, GDScript, Android debug APK, and the preserved Unity project retained only as history. ADR-0003 and earlier are historical.
- New Godot 4 project under `godot/`: `project.godot`, `main.tscn`, `export_presets.cfg`, `icon.svg`, `.gitignore`, and `README.md`.
- `godot/scripts/main.gd` with an unverified playable prototype: three lanes, keyboard/touch input, jump, slide, low/high barriers, coins, increasing speed, score, chase gap, procedural track, HUD, restart, camera, and original audio glue.
- Original OBJ/MTL models copied to `godot/assets/models/` and original WAV music/SFX copied to `godot/assets/audio/`; Godot import and playback are not verified.
- `.github/workflows/godot-android.yml` for a secret-free debug APK: public Godot `4.7.2-stable` download, matching export templates, Android SDK setup, CI-generated debug keystore, headless import, debug export, and artifact upload.
- [docs/godot-android-build.md](docs/godot-android-build.md) with the active build path and evidence boundary.

#### Changed

- Root documentation now treats Godot/GDScript as active and Unity as preserved history.
- Android signing expectations changed to a disposable CI-generated debug keystore; no Unity credential, GitHub secret, release key, or signing password is required.
- Status records now explicitly separate implemented source/assets from tested export and verified device evidence.

#### Not implemented

- No Godot import, GDScript runtime, resource import, rendering, input, audio playback, APK artifact, installation, logcat, performance capture, or device verification exists yet.
- GitHub Actions run `45500464511` failed before any step because GitHub reported failed account payments or a spending-limit issue; the workflow remains unexecuted and no artifact was produced.

### 2026-11-25 — Source implementation and generated original assets (Unity-unverified)

#### Added

- Pure C# gameplay source for action arbitration, locomotion, scoring, difficulty, power-ups, chase gap, collision, RNG, and procedural chunk validation/generation, plus EditMode test source.
- Unity-facing gameplay glue: `RunnerSimulation`, input, runner/chunk views, HUD, audio playback, `GameBootstrap`, and an editor scene generator for Boot/MainMenu/StoryIntro/Game/Results.
- `Tools/Blender/Scripts/generate_assets.py`, tested with Blender 4.5.14 LTS; it generated 11 original OBJ/MTL model pairs under `Assets/Resources/Art/Models`.
- `Tools/Audio/generate_audio.py`, tested in this shell; it generated one original WAV music loop and seven original WAV SFX under `Assets/Resources/Audio`.

#### Changed

- Status documents now distinguish generated source/assets from Unity-compiled, Tested, or Verified content.
- Environment notes now record installed Blender and `adb`, the broken Android Blender FBX operator, and the OBJ/MTL workaround.

### 2026-11-25 — Private remote connected

#### Added

- Private GitHub remote `inzyhere/indian-subway-runner` configured as `origin`; local `main` tracks `origin/main`.

#### Changed

- Remote `Initial commit` was fetched and merged into local history without force; the expanded README and owner-attributed MIT LICENSE were retained.
- Stale docs that described GitHub auth or the remote as blocked were updated.

### 2026-11-25 — Unity foundation decision (final)

#### Added

- [ADR-0003](docs/decisions/architecture-decisions.md) as the final, binding platform decision: Unity 6000.0.86f1+ LTS, C#, URP, Android; original Blender 3D assets, FBX/GLB, PNG/JPEG, URP materials, Animator, Unity Physics, Unity Audio; Git/GitHub and Markdown + Mermaid docs.
- [docs/environment-assessment.md](docs/environment-assessment.md) with exact shell facts: `aarch64` Termux, no Unity Editor, no Blender, no `dotnet`/`csc`, `gh` installed but unauthenticated, Git installed with no repository at assessment time, Android SDK path present with `aapt`/`aapt2`/`zipalign`, `adb`/`sdkmanager` absent, `ANDROID_HOME`/`ANDROID_SDK_ROOT` unset.
- Unity direction documents: [docs/unity-project-setup.md](docs/unity-project-setup.md) and [docs/android-build-instructions.md](docs/android-build-instructions.md).
- Root documentation rewritten to Unity/URP vocabulary; [README.md](README.md), [ARCHITECTURE.md](ARCHITECTURE.md), [ROADMAP.md](ROADMAP.md), [CONTRIBUTING.md](CONTRIBUTING.md), [DEVELOPMENT.md](DEVELOPMENT.md), [TESTING.md](TESTING.md), and [SECURITY.md](SECURITY.md) now follow ADR-0003 and the five-word status vocabulary.
- Explicit note that the criminal always escapes in v1, with story chapters and contextual Hindi dialogue as planned narrative support.

#### Changed

- Authoritative engine direction is now ADR-0003. ADR-0001 is historical, and ADR-0002 is superseded.
- Root status claims were reduced to evidence: research is **In progress**; ADR and environment assessment are **Implemented**; Unity foundation is **In progress** and Unity-unverified; gameplay, art, audio, tests, builds, and devices remain **Planned**.
- Documentation now states that Kotlin is limited to specialized Android-native Unity plugins; Kotlin gameplay, libGDX, Three.js, WebView gameplay, React Native, Flutter, and engine switches without owner approval are prohibited.

#### Deprecated / removed from active direction

- Kotlin/libGDX gameplay modules (`:core`, `:game`, `:android`, `:desktop`), Gradle gameplay build commands, `MainActivity`, `SpriteBatch`/`TextureAtlas`, Scene2D, and the old APK handoff flow. Any remaining legacy files are non-authoritative historical artifacts, not the Unity project.
- All root-documentation claims that the JVM modules compiled, a `:core` config test passed, or a legacy debug APK was a deliverable.

#### Security

- Policy restated for Unity: no secrets, tokens, or keystores in source control; no unauthorized or ripped assets; no voice cloning; GitHub remote was blocked at that stage until `gh auth login`. No security audit has been performed.

#### Not implemented

- No Unity project import, compile, scene, prefab, URP render, Animator, Physics, AudioMixer, Addressables group, EditMode/PlayMode test, AAB/APK, or device result exists in this environment.

### 2026-11-24 — LEGACY / SUPERSEDED Kotlin + libGDX foundation

> **Historical only.** These items were recorded under the now-superseded ADR-0002. They are not part of the active Unity project and must not be used as implementation guidance.

- Added documentation set, public-behaviour research record, and an explicit status vocabulary.
- Added a Gradle/Kotlin/libGDX skeleton with `:core`, `:game`, `:android`, and an optional `:desktop` harness; empty boot/menu/game screens; and a JVM config test.
- Recorded a local legacy debug APK (`/sdcard/Download/Indian-Subway-Runner-debug.apk`, SHA-256 `83d70d47a0f0c809e8cc3792c44a066aa6aa4e4ab6eea572544fbf247899eebc`). **This artifact was built from the abandoned stack, is not the final game, and is not a release or verification result.**
- Fixed Gradle repository-mode imports, JVM target alignment, and Android manifest component names in the legacy skeleton.
- Superseded ADR-0001 with ADR-0002 at that time; ADR-0002 itself was superseded by ADR-0003 on 2026-11-25.

## Change categories

| Category | Meaning |
| --- | --- |
| Added | New documented capability, policy, or specification. |
| Changed | Deliberate direction, scope, or documentation change. |
| Deprecated / removed | No longer part of the active direction. |
| Security | Privacy, secrets, or asset-provenance policy. |
| Not implemented | Explicit boundary against unsupported claims. |

Versioned sections such as `[1.0.0]` will be added only when an active build exists, a release version is assigned, and evidence is recorded. Until then all changes remain under `[Unreleased]`, and status claims must not exceed [TESTING.md](TESTING.md) gates.

## V10 character-first production pass (candidate)
- Six distinct rigged PBR characters and actual portraits; stable player setting recovery.
- Train side scrape / second stumble vs. lethal front impact; gentle 25s warmup and instant replay.
- Bone-attached story prop, Mobile projected shadows, sharper atmosphere, licensed rickshaw, and refined HUD/audio routing.
- See [V10 audit and integration guide](docs/V10_RELEASE_GRADE_AUDIT.md). Android visual/60 FPS verification remains pending.
