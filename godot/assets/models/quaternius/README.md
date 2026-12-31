# Character art provenance

Source: Quaternius, [Ultimate Modular Characters](https://quaternius.com/packs/ultimatemodularcharacters.html), CC0 1.0 ([dedication](https://creativecommons.org/publicdomain/zero/1.0/)); exact source files retrieved from the public CC0 redistribution mirror [agentkaerf/FreeModels](https://github.com/agentkaerf/FreeModels/tree/db3df04d1e4714298a09510b26fb6de6645138a2/Ultimate%20Modular%20Men-%20Feb%202022). No actual television character likeness, privately selected source model, or TV audio is included. The two fictional character candidates are intended for in-engine visual review, not an approved final look.

| Source | Source SHA-256 | Derivative SHA-256 | Triangles |
|---|---|---|---:|
| Casual_Hoodie.gltf | dd74886c26998a0fa888b4ce557a0932d7d97b0265dd4c763154d081b7a6cb98 | a1380a9decba3d5afc1ab8c7069e035d61d819c8e7f3f33c03c76c65460720a7 | 15646 |
| Suit.gltf | 6c89fbb31b96c1a63ad94e3dee0942bd7b34bc789a5d39fd6a6a1738a9214fb3 | 0eafecd1124f4a409f92e517985e6442ff5362e5324b6539b42267b59a794d2c | 18794 |

Each model retains the original 62-joint skeleton and true skin weights. Modifications: welded seams, smooth norms, face subdivision, clothing/skin palette, fictional detective facial hair, removal of unrelated source props, selected idle/run/walk clips and original jump/slide keyframes. Blender 4.3 rebuild script: `tools/art/build_quaternius_character.py`; provide the source file, destination GLB, and role `runner` or `detective`. The binary hashes identify the actual repository files, not a promise of bit-for-bit reproducibility across Blender versions.

License notice from the source pack: Ultimate Modular Males by @Quaternius; CC0 1.0 Universal Public Domain Dedication.

### Platform life (P9)
The decorative chai seller and railway worker are original palette adaptations of the same CC0 Ultimate Modular Men pack. They carry no weapon or combat animation and only use the source idle/walk rig. These are fictional game characters, not specific real people. The worker retains high-visibility clothing and safety helmet; neither model enters the running corridor.

| Role | Source | Source SHA-256 | Derivative SHA-256 | Triangles | Bones |
|---|---|---|---|---:|---:|
| Chai seller | Casual_2.gltf | 55c654d09a2a5ff6e3bd6158d4a1b462f181cd6f1e12a0f5e9d959f9c3abc438 | d126a5a9d573f349c0a9fadddfff342d15766d90daa552210ccf63acd99edbe4 | 14196 | 62 |
| Platform railway worker | Worker.gltf | e49f8ec0f8a7de72dd26b1c01e6413c9a87a9116eeee21f9364ccd36bc286335 | 637f0e319f60a043a94a61b7949fbf548038c9677dc50e5800990c91d7ed2286 | 9920 | 62 |

Reproduction: `blender -b -t 3 --python tools/art/build_platform_character.py -- <source> <output> <vendor|rail_worker>`. The exporter welds coincident seams, applies original materials, smooths the facial silhouette and exports two actual skinned animation clips. Source licensing and redistribution details above remain applicable.

### Public passengers
Commuter with backpack: CC0 Adventurer.gltf source SHA-256 `21f7a61afb6bd6cef6961490c367594e3c2fc01ec1f041662131172ce763063e`, derivative SHA-256 `d20432c39467d35e0caa6339b08b97041c83e332aaa0506e637becd93e5f8088`, 28,302 triangles and 62 bones. Original palette adaptation, idle and walk clips, decorative platform-only actor. Rebuild role `commuter`.

### Original articulated roll
The earlier forward-crouch runner GLB (SHA-256 `7a9ca6adc8ccad3d80e421254f3ee1248e399fbdcae83a1f9fe09110701c78d7`) is the source for the new roll. Reproduce using `tools/art/add_original_roll.py`; all six clips, 62 bones and 15,646 triangles retained. The authored roll folds the same skinned character and rotates the root through a full turn using the existing fixed 38-tick slide motor. Independent reimport measurement of 55 half-tick samples in the low interval gave local maximum 1.0850 and actual scaled/offset height 1.1191, below the modeled game barrier clearance. No reference video motion capture or copyrighted asset was imported.
