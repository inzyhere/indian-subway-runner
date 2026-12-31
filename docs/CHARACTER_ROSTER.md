# Phase 03 — six playable identities

This is the character/rig/wardrobe module for the approved 12-phase overhaul. Four old Inzy outfit IDs and all existing unlocked character IDs are kept. Two additional genuine original adults, Kabir and Kavya, are unlocked with earned currency (configurable catalogue resources).

| Identity | Playable ID(s) | Eligible roles | Personality and visual identity | Earned unlock |
|---|---|---|---|---|
| Inzy | classic / metro / monsoon / sunset | runner | bold, energetic; rust jacket, denim, sneakers and selectable costumes | previous ownership unchanged |
| Aarav | aarav | runner / owner | calm commuter; ivory tee, denim, short hair | free existing |
| Meera | meera | runner / owner | clever, confident; blue streetwear, bob hairstyle | free existing |
| Anaya | anaya | runner / owner | adventurous; coral sportswear, charcoal leggings, ponytail | free existing |
| Kabir | kabir | runner / owner | athletic, competitive; ink-teal long-sleeved sportswear, tailored charcoal tapered trousers, rugged trainers, compact afro | 800 coins or 1 earned skin token |
| Kavya | kavya | runner / owner | creative and determined; terracotta-striped blouse, navy leggings, long braid — contemporary fusion streetwear | 1200 coins or 1 earned skin token |
| Rohan | rohan | owner only | suited adult phone owner | unchanged NPC |

There are six playable identities, nine playable wardrobe IDs, six eligible owner IDs, ten wardrobe IDs in total. Existing costume/user ownership remains authoritative in ProgressStore, not static resources. New ids are initially locked for playable selection; their coin/token prices are data fields. They can appear as fictional NPC owners without granting a playable unlock. SkinCatalog.valid_pair() continues to disallow the same actual character identity in runner and owner roles. Two independent role managers prewarm and select visual instances; no new rig creation during runs.

## Actual original assets

The new files are genuine fitted, skinned Blender/MakeHuman actors with separate proportion/rest profiles, individualized faces/skin and hair. Kabir derives from an actual licensed sports sweatshirt-and-denim garment with original texture recolor by UV component ownership and below-knee tailoring into tapered jogger silhouette, not a fabricated third-party jacket model. Kavya combines the real fitted blouse component of the licensed female elegant suit and the actual leggings component of the sports suit, preserving both original mesh shapes and UV maps with an original warm/ink palette. The female combined-parts mask deliberately removes the crop-top's irrelevant chest coverage, retaining the visible blouse V-neck; low-LOD hidden body and extended sock faces are trimmed. Hair is actual afro01 and braid01, not placeholder blocks.

The exact official MakeHuman system assets (CC0 graphical resources) and pinned MPFB commit are documented in the per-file register godot/assets/models/makehuman/OVERHAUL_ROSTER_PROVENANCE.json. The archive listing is https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html; each named source asset there is MakeHuman System / CC0. Commercial use and redistribution of those graphical assets is permitted without required attribution; attribution/source hashes are included voluntarily. MPFB editor code is GPL and used offline only, not bundled in the game. Source motion is the previous verified original/CC0-derived canonical Inzy gait already in this repository; no protected third-party music, voice or real-person likeness is retrieved.

Both mobile hero meshes (Kabir 7,912 triangles; Kavya 7,910 triangles) have exactly 56 joints, including the established Wrist.L/R and Sole.L/R sockets and HairTip. Three material roles; skin/hair/shoes and AO vertex colors/UVs/tangents are preserved after decimation and four normalized weights. New role-specific 2048 atlas sets pack actual source 1K material regions (Kavya's two cloth components occupy separate padded 512 regions). ETC2/ASTC compression and mipmaps set for six new map textures; no runtime texture invention. New source Blender models were rendered and visually inspected from front/back; actual portrait crops come from those same frames. Source variant scripts are retained; no source raw MakeHuman archive or large Blender project is shipped.

Reproduction: extract only the named licensed system-pack folders, install exact MPFB source offline, run tools/art/prepare_story_roster_maps.py with extracted assets directory and SOURCE/maps/atlases plus kabir or kavya, run tools/art/build_story_roster_actor.py from Blender with role, canonical runner-classic-mobile.glb, destination GLB, and SOURCE directory. Recheck the source archive digest and model/texture output digests. Portraits are produced from actual studio frames with render_story_roster_actor.py and prepare_story_roster_portraits.py.

## Motion contract

The original canonical motion library is retargeted separately to each new 56-bone profile, normalized and verified, rather than forcing distinct proportions into byte-shared rigs. The four exact Inzy outfit rigs still share their common validated base library. New actors preserve neutral fitted hand-to-forearm alignment during in-place idle/walk/run; visual controller and collision timing are unchanged.

Existing imported idle/walk/run/jump/slide/roll/stumble stay intact. Sprint points to the existing real authored running gait, renamed only as an optional presentation alias; gameplay controls speed. StoryActorMotion appends local named idle_character, landing, look_back, caught, victory, phone_handoff, owner_react, owner_recover and the reaction alias at menu warm, never while running. Idle gestures are original and identity-specific, reset exactly at the loop seam. All appended acting poses have no root translation: they do not affect route collision, score or movement authority. The main scene may request them for presentation; do not run an additional AnimationTree alongside the existing fixed-step sampler.

SkinManager.prewarm remains responsible for role-appropriate real rig validation and diagnostics. Missing/invalid assets substitute an actual eligible default if possible and explicitly report fallback; all-invalid catalogue remains a disabled-run diagnostic. Release tests require zero fallbacks. Voice bank identifiers adult_male/adult_female select category metadata; the audio module must provide appropriate licensed/authorized effects and no claim is made that this module recorded new voices.

## Local verification gates

- story_roster_test.gd checks exact roster counts, earned prices and role pairing, actual new model triangles and rest profiles, real rig/phone/sole markers, seven original motion clips, added named gestures, three PBR roles, UV/tangent/color and four normalized weights, independent runner/owner caches, no mid-run actor change, actual recovery fallback and no-rig diagnostic.
- skin_catalog_test.gd retains previous four Inzy models' exact clips and shared rig-library verification.
- character_pose_contract_test.gd checks all six identities' full named animation contract, identity-specific idle variation and loop seam, named sprint/reaction aliases, critical landing/head/caught/victory joint transforms, no authored acting root travel, and zero release fallback.
- Real Blender studio frames and portrait crops inspected separately; pinned Godot integrated renderer capture and actual Android sustained frame performance are independent acceptance gates. No Android FPS claim inferred from headless or offline render timings.
