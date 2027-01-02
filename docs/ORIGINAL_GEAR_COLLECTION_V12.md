# Original Indian Runner gear and inventory collection

The user-supplied reference archive contained 649 nested packs; 208 were
named board packs, plus character variants, UI slices, power-up models,
trophies, tokens, effects and other presentation resources. No license was
provided. Its geometry, textures, designs, names, screenshots and audio
are **not shipped or copied**. The new content is independently authored
for the existing Indian Runner game mechanics.

## Actual integrated assets
- 16 distinct engineered deck silhouette profiles, camber, beveled sidewall,
  sealed tips, painted patterns and paired hover pads, with 13 original
  color palettes. 208 explicitly named original designs. The default Monsoon
  deck remains free; other cosmetic items use only earned coins, not money.
  One real 3D preview is browsable by shape, palette, arrows and drag. Only
  six generated mesh resources are cached while browsing; selecting equips
  the actual controller's board before a run. No per-run mesh allocation.
  Save v3 preserved, additive ownership/selection migration; authenticated
  journal is sole authority, duplicate debits cannot occur. One run's board
  never alters charge timing, speed, hazard detection or collision protection.
- Original low-poly 3D pickup models for the magnet, shield, speed-boost
  arrows and mystery gift; original twin-canister jet and exhaust and the
  selected hover deck are actual runtime equipped visuals. All use pooled
  geometry, original PBR colors and finite normals. No extra scene lights
  or external media. Gift opening remains the existing durable reward flow.
- Original vector inventory icons for INR coin, token, medal, multiplier,
  headstart, magnet, shield, boost, board, jet and the matching split-lid gift.
  Wired through live HUD, shop and reward UI. Existing licensed base UI kit
  and generic navigation retained.

## Scope boundaries
The collection expands original equivalents of the real game mechanics.
Archive-only gameplay items, premium bundles, third-party logos, celebrity
characters, and repeated promotional slices are not imported or mechanically
cloned. The six original character redesigns require separate visual and
animation acceptance; this is not a claim that every avatar in the reference
archive has an original replacement. Remaining appropriate asset families
should be addressed with independent designs and actual gameplay usage.

## Verification
- `tests/original_gear_collection_test.gd`: every ID, name, palette, mesh,
  independent silhouette family, bounded cache, geometry budget, additive
  save migration, durable unlock/equip, actual Shop confirmation, runtime
  board mount and reused gear, and live power-up pool paths.
- `tests/gear_art_export_witness.gd`: exports actual runtime meshes to GLB
  for visual QA (not mockup). No reference-game assets used in witness.
- No APK or public merge is authorized until the asset redesign/integration
  and final review are complete.
