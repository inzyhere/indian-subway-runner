# v7 device feedback: startup, collision audio and home UI

## Startup
Android's mandatory operating-system splash remains. Godot's boot artwork is disabled,
and minimum display time is zero. The intentional loading overlay is a single
CanvasLayer at the SceneTree root. It spans asset loading, scene transition,
world/pool construction and mobile material warm-up, then is removed once.
Heavy GLB and catalogue assets are loaded via ResourceLoader's threaded API;
the main script graph is parsed on the main thread after those assets arrive.
An experiment loading the script graph on a worker produced 27–28 zero-ref
ObjectDB shutdown warnings on Godot 4.8; asset-only threaded loading with
batched main-thread construction produced no such warning. Godot 4.7.2
also reproduced a renderer RID race when multiple GLB jobs were requested
concurrently. The loader now handles one background asset request at a time,
yielding to the same presentation while each loads. The pinned 4.7.2 actual
startup regression passes after this change, with no renderer error.
Resource status and completed preparation groups drive monotonic progress.
Input is gated until ready. Existing pool warm-up remains before gameplay;
world and pool construction yield between bounded batches on the launch path.
Mobile material/rig warm-up uses one rendered frame per representative
instead of two while the same cover remains in view. Real handset cold/warm
startup and GPU hitch timings are still required; desktop headless timing is not
a physical speed claim.

## Audio
The CC0 real shutter impact replaces metal-obstacle collision foley;
the non-metal path retains gravel impact. The previously used solo clapping
sample and record feedback registration are removed; record recognition is visual.
See the real audio manifest for source, checksum and reproducible trim.
No generated sounds or music were added.

## UI
Gifts and headstart utilities are compact, counted, right-aligned, above the
primary CTA; the live stage remains visible. Four original Gumdrop nav tiles,
settings, reward receipts and launch/replay signals remain unchanged.
The 48dp logical-target layout checks cover 4 portrait sizes, both utilities
visible and maximal numeric counts. All existing settings and menu actions
continue through the original UI bridge.
