# Story roster and original adult character production

Base: f6732241783e4d0d054058ed70960ae2d4a862ef. Preserve the existing Inzy outfits and the save's four identifiers. New adult base characters are available without an earned-coin purchase; old cosmetics retain their 0/100/250/500 prices. Exact ownership/selection persistence is handled by the single ProgressStore, not mutable catalogue fields.

| ID | Identity | Eligible roles | Actual triangles | Actual rig |
|---|---|---|---:|---|
| classic | Inzy | runner | 7,843 | existing 56 bones |
| metro | Inzy | runner | 7,844 | existing 56 bones |
| monsoon | Inzy | runner | 7,843 | existing 56 bones |
| sunset | Inzy | runner | 7,844 | existing 56 bones |
| aarav | Aarav (adult male) | runner / owner | 7,910 | new 56-bone proportion rig |
| meera | Meera (adult female) | runner / owner | 7,913 | new 56-bone proportion rig |
| anaya | Anaya (adult female) | runner / owner | 7,911 | new 56-bone proportion rig |
| rohan | Rohan (adult male) | owner | 11,864 | prior actual adult LOD; exact source mesh preserved |

All new heroes are original MakeHuman bodies with independent proportions, fitted actual licensed garments, hairstyles and facial skin maps. Not skin swaps pretending to change gender. Aarav uses casualsuit06, Meera female_casualsuit01 with bob01, Anaya female_sportsuit01 with ponytail01. Shoes and hair are from the exact official system archive licensed CC0 graphical elements. Existing prior authored adult model adapted as suited phone owner Rohan (not a celebrity or third-party real-person likeness); no new GLB duplicate. Existing detective filename remains for compatibility, not narrative/UI identity. The source archive SHA-256 matches the previous verified canonical archive. Pinned MPFB source used offline (editor plugin not distributed). Detailed paths, hashes and source evidence in godot/assets/models/makehuman/STORY_ROSTER_PROVENANCE.json. No copyrighted external music, third-party voices or likenesses fetched. Voice bank values are category metadata (adult_male/adult_female), not evidence of voice recording.

## Offline mesh and material pipeline

The three new GLBs use the exact established bone naming and support markers (Wrist.L/R, Sole.L/R, HairTip, 56 bones). Retarget canonical original clip data to each rest profile; seven actual movement clips are included; Rohan retains the existing five. Per-surface budget decimation keeps vertex colors, UVs, tangents and normalized four influences. Actual authored clothing masks plus hidden lower-body and upper-sock removal were required: first studio frames showed small jeans/calf overlaps. Corrected covered faces and high socks, then re-rendered front/back actual run poses and checked the revised images. Keep all intended exposed face, arms and sports T-shirt midriff; no placeholder mesh masquerades as final art.

Use role-specific atlases (2048² packed per-role 1K skin/cloth/hair regions plus small shoes/eyes/brows), real source base maps, AO/roughness/metalness and normal, three semantic PBR materials, alpha-clipped hair. The nine atlas maps are imported VRAM compressed, mipmaps on, normal maps flagged. Share material resources across role-specific caches; no per-run material allocation.

Reproduction:
1. Download the official system pack and exact MPFB pinned revision listed in provenance; verify hash. Extract the named folders only. Install editor add-on offline in Blender 4.3+.
2. Run tools/art/prepare_story_roster_maps.py with system assets folder and SOURCE/maps/atlases. It creates three actor atlas sets.
3. Run Blender in background with tools/art/build_story_roster_actor.py, arguments actor ID, canonical runner-classic-mobile.glb, output actor GLB, SOURCE. The original source animations are in the existing licensed game asset; new proportions are fitted from independent adult body shapes. Export uses preassigned atlas UVs and no embedded redundant image resources.
4. Studio preview with tools/art/render_story_roster_actor.py on the generated blend, argument output stem. For Rohan use tools/art/render_story_roster_rohan.py on the existing GLB path via repo root, then tools/art/prepare_story_roster_portraits.py source preview directory and destination. Portraits are crops of actual inspected model render, not image-generated concept art.
5. Copy three final GLBs and nine WebP maps, set import compression mode=2, mipmaps/generate=true, normal maps compress/normal_map=1; inspect actual device material/pose visuals before declaring production quality.

## Runtime integration contract

Catalogue resources are immutable metadata: skin_id, character_id, roles, rig_profile, material_role, voice_bank, two actual wrist socket names, appearance, portrait, existing cost and initial availability. SkinCatalog.ids("runner") returns 7, ids("owner") returns 4, ids("all") returns 8 wardrobe IDs. SkinCatalog.rows(role) projects metadata. eligible(id,role) checks role; valid_pair(runner,owner) disallows the same actual character_id occupying both. Existing four Inzy skins are runner-only. Legacy IDs remain accessible via LEGACY_IDS.

Use separate SkinManager instances for runner and owner. Setup:
- runner_manager.prewarm($Player, CHARACTER_SCALE, "runner")
- owner_manager.prewarm($OwnerAnchor, CHARACTER_SCALE, "owner")
- Activate saved eligible runner and role-eligible deterministic owner while not running. The manager returns its already-instantiated actor. Rebind the main fixed-step animator/skeleton/sole references to it. Never create a new rig on collision or Play Again. Disable hidden actors' processing and visibility.
- set_running(true) locks actor changes throughout opening/run/caught; set_running(false) before menu/next intro selection. Separate role pools have 7 and 4 cached actors and independent playback states.
- Distinct rig profiles have independent retargeted motion libraries, not a false byte-identical shared library. The four exact legacy Inzy outfits share the same validated library by profile. Geometry/physics controller remains unchanged; sole support is independent of skinned pose. Do not activate a parallel AnimationTree on the same actor.
- story_actor_motion.gd appends three short local clips once, during warm: phone_handoff (.35 seconds), owner_react (.35 seconds), owner_recover (.70 seconds). Each is based on the actor's own real idle transforms and original authored non-graphic acting offsets, with no root displacement. Existing movement clips are unchanged; main owns the narrative phase and prop state. Wrist sockets are actual bone names. A missing optional story action may fall back to idle but no missing critical locomotion rig is accepted.
- Owner and runner selection facts belong to ProgressStore/session state; no ownership is stored in mutable Resource fields. No new charge for base roster. Old saved cosmetics retain IDs and prices.

## Runtime damage degradation versus release acceptance

Catalogue metadata loads lazily (no missing .glb compile-time preload). If a requested actor asset/rig cannot be used, prewarm tries the role default classic/rohan, then another role-eligible actual validated rig; fallback_ids and effective_id(id) expose the substitution and a warning is issued. It is not a claimed distinct skin. If no usable actual role rig exists, prewarm returns false and adds clearly labelled MISSING_CHARACTER_DIAGNOSTIC capsule **without fake skeleton/animation**; do not start the run. Retrying the menu setup clears the diagnostic.

Release test rejects any fallback on the normal catalogue; explicit fault injection tests verify original actual default substitution and no-rig diagnostic failure. Godot 4.8 headless story_roster_test + legacy skin_catalog_test assert actual imported triangle counts, distinct proportion rests, genuine bone/socket transforms, authored motion joint variation, three PBR slots, UV/tangent/color and normalized four weights, independent roles and caches, no mid-run actor swaps. Actual Blender source model images are inspected. In-game rendering/physical Android target verification is still an independent integration gate.
