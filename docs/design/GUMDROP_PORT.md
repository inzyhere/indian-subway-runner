# Indian Subway Runner — real arcade screen system
## Public design references reviewed
- [Official Subway Surfers Play Store](https://play.google.com/store/apps/details?id=com.kiloo.subwaysurf) and [SYBO character selection](https://sybo.helpshift.com/hc/en/5-subway-surfers/faq/223-outfits-and-characters-separation/): character-first turntable, big readable action, high contrast outlined headings; official screenshots are reference only.
- [Flomob screen flow](https://flomob.com/discover-games/subway-surfers-68) and [Uiland flow catalogue](https://uiland.design/screens/subwaysurfers/screens/e10b3af5-6b85-4265-a479-d9ceefa3c824/flows/all): navigation and screen grouping references only. No commercial game logo, icon, screenshot or character bundled.
- **Selected [GDevelop Gumdrop UI full design kit](https://gdevelop.io/asset-store/free/gumdrop-ui-gumdrop-ui)**, CC0 public domain: 80 assets, 49 built-in screen objects. Verified and downloaded original exported object JSON and original graphic resources from official GDevelop CDN. Author GDevelop; CC0 1.0 Universal [license](https://creativecommons.org/publicdomain/zero/1.0/). JSON source templates are preserved under design/gumdrop. Source files and URL/SHA256 provenance in docs/design/gumdrop/source and assets/ui/arcade/provenance.json. Adapted resources preserve the kit's thick white borders, glossy lime/grape buttons, pressed depth, purple framed cards and original pink title ribbon. Adaptation recolors saturated surfaces for content contrast and downsamples to mobile atlas dimensions.
- [Overdrive UI](https://gdevelop.io/asset-store/free/overdrive-ui-overdrive-ui) rejected as dark racing-centric. SunGraphica free kit rejected for raw-source redistribution restriction.
- Existing Kenney game glyphs remain CC0. Bundled Nunito and Barlow Condensed OFL 1.1 with original license documents. No artist or stock asset charge.

## Adaptation map from full screen designs (not screenshot rasters)
| Gumdrop source | Native Godot port |
|---|---|
| Arcade Title Menu | Huge outlined italic title, live stage center, dominant lime Play, four icon-first destination tabs |
| Currency Counter / HUD Bar / Timer | Existing real wallet and score restored as thick frame/control chips; original magnet graphic and timer fill |
| Character Carousel / Character Roster | Large actual GLB turntable, browse strip, actual name/price/availability, roster cards |
| Grid Shop | Real source framed product cards in two-column responsive portrait grid, original earned wallet icon, true unlock confirmation |
| Missions Dialog | Real milestone progress with original Gumdrop progress bar resources |
| Pause Dialog | Purple body panel, original pink ribbon, large real Resume/Restart/Home buttons |
| Settings Dialog | Original switch and slider skins; existing native audio/graphics/caption settings and signals |
| Game Over / Info/reward | Real persisted gift count and transaction, results/ack/continue with bright card framing and original record medal |

9-sliced textures, not per-frame vector redraws. Original button 280×92, native derivatives 168×56 (source L/R 42; T30; B34). Panel 300×260 to 120×104. Header ribbon is cropped from original blank header (800×540). Texture resources cached in shared theme. Live 3D camera, controller, story and transaction behavior untouched. No ads, invented purchases, fake milestone claims or new authority pathways. Physical device FPS/touch remains a device gate.

## Android launcher icon
The new launcher icon combines the existing approved story splash portrait with the actual white-framed Gumdrop purple panel. `tools/art/build_launcher_icons.py` produces the classic square, 432px adaptive foreground/background, and monochrome Android themed icon. Both project config and Android export preset explicitly select these assets. The game, save data and package ID are unchanged; debug version code increments to 6. The Android CI checks APK signature, package, ABI and launcher manifest entries. No external artwork or paid resources were added.
