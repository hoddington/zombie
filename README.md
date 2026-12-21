# Zombie World

Isometric 3D survival in an endless, procedurally generated small-town region.
The design doc and source of truth is [CLAUDE.md](CLAUDE.md).

**Current milestone: M0.5 Isometric 3D.** You walk an endless world generated from a seed, drawn in 3D
by an orthographic camera at 30° down on the diagonal, with trees, water and roads.

## Requirements

- Godot **4.8 stable**, standard build (not .NET). The exact version is in [GODOT_VERSION](GODOT_VERSION).
- On macOS (Apple Silicon), download the **arm64** build from https://godotengine.org/download/macos/ and move `Godot.app` to `/Applications`.
  The scripts find it there. Anywhere else, set `GODOT=/path/to/Godot`.

## Play

```sh
scripts/run.sh          # new random world
scripts/run.sh 42       # world from seed 42
```

`run.sh` first imports the project (a few seconds), which builds Godot's script class cache.
Without that step, a fresh clone fails with `Could not find type ...` errors.
You can also open the project in the Godot editor and press F5, because the editor imports it too.

| Key | Action |
| --- | --- |
| W A S D or arrow keys | Walk (8 directions, relative to the screen: W walks up the screen) |
| Mouse | Aim (the player faces the mouse) |
| Mouse wheel, or `-` and `=` | Zoom out and in (three fixed levels) |
| F2 | Show or hide the debug line |
| F3 | Show or hide the 20×20-chunk overview of this seed |

The debug line shows the seed, your tile, chunk and region, the zoom level, the number of loaded
chunks, **stalls** (a visible chunk that was not ready in time) and **slow frames** (over 25 ms).
Trees between the camera and you dissolve in a circle around you, so you are never hidden.

### M0.5 gate check

1. Run `scripts/run.sh 42`, press F2, and walk for 5 minutes through suburb, forest and town, across rivers.
   Pass: no visible hitches, and the debug line still says `stalls 0` and `slow frames 0` (FPS 60).
2. While walking, look for chunk borders (every 64 tiles; the debug line shows the chunk).
   Pass: no seam, colour jump or restarting pattern anywhere, at every zoom level.
3. Pass: river, lake, road and town edges are smooth curves, not tile steps.
4. Walk into a forest. Pass: the trees in front of you dissolve, so you can always see yourself.
5. Quit, run `scripts/run.sh 42` again and press F3.
   Pass: the overview and your start point are the same as the first time.

## Develop

```sh
scripts/test.sh                 # GUT unit tests, headless
scripts/smoke.sh                # headless smoke run: walks 40 chunks, fails on stalls or errors
scripts/overview.sh 42 out.png  # writes the 20×20-chunk overview of seed 42 as a PNG
scripts/look_test.sh out_dir    # M0.5 look test: stills of several camera angles (opens a window)
```

Screenshots of the real game, one per zoom level (opens a window for a few seconds):
`godot --path . -- --seed=42 --screenshot=/abs/dir [--at=x,y] [--name=forest]`.

GitHub Actions starts the game from a fresh clone and runs the tests and the smoke run on every push.

### Layout (by feature)

| Folder | What is there |
| --- | --- |
| `config/` | Every tunable value, as JSON (world, player, debug, smoke run) |
| `core/` | Config loader, deterministic hashing |
| `world/gen/` | Pure generation: regions, water, roads, spawn search, and their continuous fields |
| `world/render/` | Ground mesher, surface contours, prop placement, shared materials, occlusion shader, lighting |
| `world/` | Chunk builds (worker thread), chunk streaming, chunk views, camera rig, world root |
| `player/` | Player movement and aim |
| `debug/` | Debug line, F3 overview, headless overview export, screenshots |
| `lookdev/` | M0.5 look test (camera angle stills); removed once M0.5 passes |
| `tests/unit/`, `tests/smoke/` | GUT tests, smoke run |

### How the world is made

`ChunkGenerator` is a pure function of seed and tile coordinate. Layers go from coarse to fine.

1. **Regions:** a grid of 4×4-chunk cells. Each cell is a town, suburb, forest or field, picked
   by weight from the seed, and noise warps the cell edges.
2. **Water:** rivers and creeks follow noise zero lines, and lakes are noise peaks.
3. **Roads:** a winding arterial road runs north-south and east-west through every cell, so all
   towns are connected and roads bridge water. Towns and suburbs add a street grid.

The 3×3 chunks around the player are drawn and collidable. The 5×5 ring around them is built
ahead on a worker thread: tiles, the ground mesh and the tree and grass buffers. On the main thread
a chunk view is assembled one step per frame (ground, trees, scatter, collision).

### How the world is drawn

One tile is one world unit. Natural ground (lawn, field, forest floor) blends its colour over a few
tiles with world-space noise, so chunk borders cannot show. Pavement, water and roads come from
continuous fields that match the generator's tiles, and each tile is split along their contours,
so their edges are smooth curves. Water sits lower than the ground, with earth banks that are also
collision walls. Trees, bushes and grass are multimeshes placed by hash from world tiles.
All values are in `config/render.json` and `config/camera.json`.
