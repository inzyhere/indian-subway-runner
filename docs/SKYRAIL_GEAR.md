# Skyrail gear

Choose **Shop → Hoverboards** to preview a deck, then tap **Equip Board**. Left and right advance by one design. The additional controls step through larger sets eight designs at a time. Equipping a board is free. The choice lives in a separate preference and never changes the runner, wallet or unlock journal.

A clean checkout builds Monsoon, Jalsa and Peacock with the project's own procedural geometry. The horseshoe magnet uses a shared mesh for the route and the hand. Twin canisters and pulsing plumes replace the box jetpack. Twelve coin contacts activate the board for nine seconds or one impact. After the board and any recovery window end, sixteen more contacts activate the seven-second flight.

## Local art

Only use reviewed art you are authorized to use. The optional directory `godot/assets/gear_local/` is excluded from Git. The Android preset packages game resources, including local art if that directory is present. Use a clean checkout for distribution.

- Place each deck in a textured single-surface Godot ArrayMesh named `NN_Title.tres`. Use two digits for sort order and underscores for spaces. Give each deck a distinct title. The first entry is the default. The local list replaces the three generated designs.
- Use the positive Y axis for up, a length of 1.58 along Z, a width below 1.14 and a standing surface at Y = 0.047. The mount offsets the surface to match the original rigs.
- The files `magnet.tres` and `jet.tres` can replace the two props independently. The magnet is approximately 0.86 units wide. Center a 0.8-unit-tall jetpack on the origin with nozzles near X = ±0.21 and Y = −0.386. Include the texture dependencies with mipmaps.
- Reimport the project. During startup it indexes the board filenames, loads the equipped deck and prepares both props. The shop loads a new deck only for preview. The game never interprets a preference as a resource path.

From the repository root, run the checks after import.

```sh
godot --headless --editor --path godot --import
godot --headless --path godot --script res://tests/skyrail_test.gd
godot --headless --path godot --max-fps 60 --script res://tests/gear_visual_test.gd
```
