# Character art provenance

Source: Quaternius, [Ultimate Modular Characters](https://quaternius.com/packs/ultimatemodularcharacters.html), CC0 1.0 ([dedication](https://creativecommons.org/publicdomain/zero/1.0/)); exact source files retrieved from the public CC0 redistribution mirror [agentkaerf/FreeModels](https://github.com/agentkaerf/FreeModels/tree/db3df04d1e4714298a09510b26fb6de6645138a2/Ultimate%20Modular%20Men-%20Feb%202022). No actual television character likeness, privately selected source model, or TV audio is included. The two fictional character candidates are intended for in-engine visual review, not an approved final look.

| Source | Source SHA-256 | Derivative SHA-256 | Triangles |
|---|---|---|---:|
| Casual_Hoodie.gltf | dd74886c26998a0fa888b4ce557a0932d7d97b0265dd4c763154d081b7a6cb98 | 26dd62e8ff864261152349cef8a717d7f42099aead780ebd2ee366e1209bba41 | 15646 |
| Suit.gltf | 6c89fbb31b96c1a63ad94e3dee0942bd7b34bc789a5d39fd6a6a1738a9214fb3 | 0eafecd1124f4a409f92e517985e6442ff5362e5324b6539b42267b59a794d2c | 18794 |

Each model retains the original 62-joint skeleton and true skin weights. Modifications: welded seams, smooth norms, face subdivision, clothing/skin palette, fictional detective facial hair, removal of unrelated source props, selected idle/run/walk clips and original jump/slide keyframes. Blender 4.3 rebuild script: `tools/art/build_quaternius_character.py`; provide the source file, destination GLB, and role `runner` or `detective`. The binary hashes identify the actual repository files, not a promise of bit-for-bit reproducibility across Blender versions.

License notice from the source pack: Ultimate Modular Males by @Quaternius; CC0 1.0 Universal Public Domain Dedication.
