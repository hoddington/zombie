# Zombie World

Top-down survival in an endless, procedurally generated small-town region.
The design doc and source of truth is [CLAUDE.md](CLAUDE.md).

**Current milestone: M0 Foundation.** You can walk an endless chunked world generated from a seed.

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
| W A S D or arrow keys | Walk (8 directions) |
| Mouse | Aim |
| F2 | Show or hide the debug line |
| F3 | Show or hide the 20×20-chunk overview of this seed |

The debug line shows the seed, your tile, chunk and region, the number of loaded chunks,
**stalls** (a visible chunk that was not ready in time) and **slow frames** (over 25 ms).

### M0 gate check

1. Run `scripts/run.sh 42` and walk in one direction for 5 minutes, crossing water and forests.
   Pass: no visible hitches, and the debug line still says `stalls 0` and `slow frames 0`.
2. Quit, run `scripts/run.sh 42` again and press F3.
   Pass: the overview and your start point are the same as the first time.

## Develop

```sh
scripts/test.sh                 # GUT unit tests, headless
scripts/smoke.sh                # headless smoke run: walks 40 chunks, fails on stalls or errors
scripts/overview.sh 42 out.png  # writes the 20×20-chunk overview of seed 42 as a PNG
```

GitHub Actions starts the game from a fresh clone and runs the tests and the smoke run on every push.

### Layout (by feature)

| Folder | What is there |
| --- | --- |
| `config/` | Every tunable value, as JSON (world, player, debug, smoke run) |
| `core/` | Config loader, deterministic hashing |
| `world/gen/` | Pure generation: regions, water, roads, spawn search |
| `world/` | Chunk streaming, chunk views, placeholder tileset, world root |
| `player/` | Player movement and aim |
| `debug/` | Debug line, F3 overview, headless overview export |
| `tests/unit/`, `tests/smoke/` | GUT tests, smoke run |

### How the world is made

`ChunkGenerator` is a pure function of seed and tile coordinate. Layers go from coarse to fine.

1. **Regions:** a grid of 4×4-chunk cells. Each cell is a town, suburb, forest or field, picked
   by weight from the seed, and noise warps the cell edges.
2. **Water:** rivers and creeks follow noise zero lines, and lakes are noise peaks.
3. **Roads:** a winding arterial road runs north-south and east-west through every cell, so all
   towns are connected and roads bridge water. Towns and suburbs add a street grid.

The 3×3 chunks around the player are drawn and collidable. The 5×5 ring around them is generated
ahead on a worker thread, and chunk views are built 16 rows per frame.
