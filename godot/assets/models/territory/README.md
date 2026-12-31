# Territory assets — provenance
All five actual mesh assets derive from Quaternius CC0 packs (free, public-domain dedication). Only civilian/non-armored vehicle files are used. Source mirror pinned to commit db3df04d1e4714298a09510b26fb6de6645138a2, [agentkaerf/FreeModels](https://github.com/agentkaerf/FreeModels/tree/db3df04d1e4714298a09510b26fb6de6645138a2). Creator/license pages: [Ultimate Animated Animals](https://quaternius.com/packs/ultimateanimatedanimals.html), [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html), [Stylized Nature MEGAKIT](https://quaternius.com/packs/stylizednaturemegakit).
The compacting script tools/art/compact_territory_gltf.py preserves the source mesh, skin, materials and selected Idle/Walk/Eating clips, omits unused animation channels, packs standalone GLBs and caps external tree textures to 512 px. These models are decorative, not gameplay colliders. Source public CC0 assets are adapted as cattle, deer, broadleaf tree, civilian pickup and truck in a fictional Indian landscape. No third-party game video, music, artwork, or restricted Sketchfab model bytes are imported.

| Asset | Source pack | Source glTF SHA-256 | Derived GLB SHA-256 |
|---|---|---|---|
| cow.glb | Ultimate Animated Animals | `b04af067688d9fadf1395b4456dbf3117c2f760fb49e704ee5c8b6391fc8adb5` | `6628f6d627e9ba1bad3f2dba1d2a8ba5df972ccbe2c187bd2122d7f5b6638cf4` |
| deer.glb | Ultimate Animated Animals | `b8afd0647e7a74332ce802c8326dfefe1a2b76da67ab925a631aaddb5ae9bdd4` | `02aa23a1e9bd24158416ae756e21c95010ed188fa282c42ff79ee56d13f503b3` |
| pickup.glb | Zombie Apocalypse Kit (civilian pickup) | `b0f522dc1fbc8daafb4df1a7e86d9d7df087c04b06a012f05d48a49b0a99655a` | `58e3136c8cee76877628e94acb28071ec1697129d512e78cfdaf04dda2c7d7c4` |
| truck.glb | Zombie Apocalypse Kit (civilian truck) | `44465d831e9220a7449a9e65fb277f0920d54588b6e9c610f7fdfda6e476456a` | `c37ee8f2ebf2da48d1fa23769942cb970d1dac1679b5bff01ac991439358e3f3` |
| tree.glb | Stylized Nature MEGAKIT (Standard) | `b51cdea6545edb51d102dd6c27caafe62aa75e3c328ac8f9039f4e7bfd690bfa` | `4f0938cf074c8e9da41f9e21d2627a727587b25d6fa6d5becbfa7d1376f39ffc` |

Tree external source data SHA-256:
- CommonTree_1.bin: `9dd689e84e1aa2f5b08db8def591254d582783c73737af54ba0d89b3e549c3ae`
- Bark_NormalTree.png: `f36e94fdd73255347325b998e02a0b2575fdf714b0315bfe5e8ff34bc8e13603`
- Bark_NormalTree_Normal.png: `852f6155404b8c39e100e41e26970e02a6a5c81b482d3726618dab28e3ad03a2`
- Leaves_NormalTree_C.png: `998612bdf0b76a22f5f54d65cd7a457815d2842d89653fa4348a4ebb42933ad3`
