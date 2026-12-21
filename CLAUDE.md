# Zombie World: game design doc (v2)

v2.1, 2026-12-21 @Alex (v2: 2026-12-20, v1: 2026-12-15)

> **For Claude Code:** this file is the project's design doc and source of truth. Every decision row has a value. Build only what the current milestone lists. If two parts of this doc contradict each other, or a task needs a decision this doc does not make, ask instead of guessing.

## How to use this doc

- **Current state, not history:** Claude Code reads what the doc says now. When a decision changes, update the row and add a line to the decision log at the end.
- **Scope list wins:** a feature is built only when it is "In (now)" and named in the current milestone. Everything in "Later" is built feature by feature in its own session, after the first build is done.
- **Defaults are deliberate:** every "Your choice" cell that was blank in v1 now holds the suggested default on purpose. Any of them can be changed later through the decision log.

## Vision and pillars

**Working title:** Zombie World

**Elevator pitch:** An isometric 3D survival game in an endless, procedurally generated small-town region where every house is worth searching, every noise draws zombies, and death is permanent. The player grows stronger by looting items of different classes and by levelling up, which unlocks a skill tree; reaching max level takes about 5 hours, and the goal is to survive as long as possible.

**Reference games:**

| Game | Take this | Leave this |
| --- | --- | --- |
| Project Zomboid | Slow, tense looting; noise as a threat; houses with logic | Hand-built map; depth of crafting and skills |

**Pillars.** A pillar is a test a feature must pass, not a feature.

1. Every building is worth entering. *(Fully testable only once Looting is built; see open questions.)*
2. Noise is the main resource you spend. Walking on different surfaces makes different noise levels; different weapons make different noise when used.
3. The world never runs out: walk in any direction and it continues.
4. Death is permanent: the character and everything they carry are gone.

**Anti-goals (what this game is not):**

- No multiplayer.
- No crafting tree beyond barricading and simple repairs.
- No story, quests or NPCs; the only enemies are zombies, and other enemy types may be added later.

**Target player and session:** Alex, on a MacBook Pro M3 Pro. A typical session lasts 45 to 60 minutes.

## Scope and milestones

**Time budget:** no fixed dates. The pace is set by the milestone gates, one milestone at a time. *(Deliberately open; set start date, hours per week and a target date here if that changes.)*

**First build:** everything marked "In (now)" below, delivered as milestones M0, M0.5, M1 and M2. Everything in "Later" is built afterwards, one feature per session, each with its own short plan and gate.

**Scope list:**

| Feature | In (now) | Later | Never |
| --- | --- | --- | --- |
| Endless procedurally generated world | x |  |  |
| Enterable buildings with interiors (single storey, doors, containers) | x |  |  |
| Zombies with sight and hearing, noise system | x |  |  |
| Melee combat | x |  |  |
| Basic health and death (hit points, run ends at zero) | x *(assumed, confirm)* |  |  |
| Looting and inventory |  | x |  |
| Injury, hunger, thirst |  | x |  |
| Day and night cycle |  | x |  |
| Save and load |  | x |  |
| Barricading |  | x |  |
| Levelling (XP, levels 1 to 50) |  | x |  |
| Skill tree and skill points |  | x |  |
| Firearms |  | x |  |
| Vehicles |  | x |  |
| Multi-storey buildings and basements |  | x |  |
| Crafting (beyond barricading and simple repairs) |  |  | x |
| Multiplayer |  |  | x |

**Gate rule:** a milestone is done when its gate passes in a normal play session, not when the code exists. Claude Code gets one milestone at a time.

**Milestones:**

| Milestone | Build | Gate |
| --- | --- | --- |
| M0 Foundation | Godot project, git, tests, headless smoke run; player walks an endless chunked world with regions, water and roads; debug overview of 20×20 chunks from a seed | 5 minutes of walking without hitches; same seed gives the same world |
| M0.5 Isometric 3D | The world drawn in 3D by an orthographic camera at 30° down and 45° diagonal; ground mesh per chunk built off the main thread; blended ground and smooth water, road and pavement edges; trees and scatter; 3D player with screen-relative movement, mouse aim and fixed zoom levels; anything between camera and player fades; sun, shadows, vignette. Generator, seeds and streaming unchanged | 5 minutes of walking on seed 42 without hitches (`stalls 0`); no chunk edge visible; smooth edges; the player is never hidden; 60 fps with 3×3 chunks drawn; same seed gives the same world |
| M1 Buildings | Templates placed on plots; enterable single-storey interiors in 3D, with walls between camera and player cut away; doors and containers that open and close (containers are empty until Looting); per-chunk change diffs kept in memory | Change something, walk away until the chunk unloads, return, and it is still changed |
| M2 Threat | Zombies with sight and hearing; noise events from every action; melee combat; basic player health; at zero health the run ends and a new character starts in the same world | 10 tense minutes; 150 active zombies at 60 fps |
| Later | Each "Later" feature in its own session, in an order Alex picks | Defined per feature when it starts |

**Notes on the first build:**

- Chunk diffs live in memory until Save and load is built; the format is already JSON, so the later feature only writes them to disk.
- Zombie spawns use daytime density (single individuals, some inside buildings) until Day and night is built.
- The HUD shows health and the noise indicator only; hunger and time of day arrive with their features.

## Levelling and progression *(Later feature; targets fixed now)*

| Decision | Value |
| --- | --- |
| Max level | 50 |
| Pace | About 10 levels per hour of play, so max level at about 5 hours |
| Curve | Roughly even pace: about 6 minutes of play per level on average, at every level *(assumed from "10 levels per hour"; a curve that slows later would break the 5-hour target)* |
| Skill points | One per level; each one must be a meaningful choice. Designed together with the skill tree as a later feature |
| Tuning | XP sources, XP per level and the pace are config values, not code constants |

## Core gameplay loop and mechanics

**Core loop (one line):** Leave safety, search buildings for loot, spend noise carefully to avoid or fight zombies, and get back out alive or die and lose everything.

| Decision | Options | Suggested default | Your choice |
| --- | --- | --- | --- |
| Movement | 8-direction / free analog / click-to-move | 8-direction keyboard, mouse to aim | 8-direction keyboard relative to the screen (W moves up the screen), mouse to aim; mouse wheel steps through fixed zoom levels |
| Time | Real-time / real-time with pause / turn-based | Real-time, pause on menus | Real-time, pause on menus |
| Day length | Fixed minutes per in-game day | 20 real minutes per day | 20 real minutes per day (applies once Day and night is built) |
| Death | Permadeath / respawn at base / checkpoint | Permadeath, new character in the same world | Permadeath, new character in the same world |
| Survival stats | Health, hunger, thirst, fatigue, injury | Health + hunger first; others later | Basic health in M2; hunger is the first Later survival feature |
| Inventory | Slot grid / weight-based list / Tetris grid | Weight-based list | Weight-based list (applies once Looting is built) |
| Combat | Melee only / melee + firearms | Melee first; firearms as a noise trade-off later | Melee first; firearms as a noise trade-off later |
| Stealth | None / noise only / noise + light + line of sight | Noise radius + line of sight | Noise radius + line of sight |
| Interaction | Context key / radial menu / right-click menu | One context key (E) | One context key (E) |
| Win condition | None (survive) / days survived / objective | None; score = days survived | None; score = days survived (time survived until Day and night is built) |

## World and procedural generation

The world is generated in chunks around the player from one seed; only the player's changes are saved.

**Generation layers, coarse to fine** (each layer reads only the layers above it):

1. Regions: town, suburb, forest, field. A new game always starts in a suburb. Water appears as rivers, creeks and lakes.
2. Roads: a network connecting towns, then plots along roads.
3. Buildings: a type per plot (house, shop, gas station, police station). Single storey only in the first build; multi-storey town buildings are a Later feature.
4. Floor plans: rooms per building, from templates.
5. Furnishing and loot: chosen by room type. Furnishing in M1; loot arrives with Looting.
6. Spawns: zombie density by region and time of day. At night there are many more zombies; by day only single individuals. Zombies can spawn inside buildings. Night density applies once Day and night is built.

| Decision | Options | Suggested default | Your choice |
| --- | --- | --- | --- |
| World extent | Endless / large but bounded / fixed map | Endless in all directions | Endless in all directions |
| Chunk size | 32×32 / 64×64 / 128×128 tiles | 64×64 tiles | 64×64 tiles |
| Load radius | Chunks kept loaded around the player | 3×3 active, 5×5 generated ahead | 3×3 active, 5×5 generated ahead |
| Determinism | Seed + chunk coordinates → same result | Required; test it automatically | Required; tested automatically |
| Persistence | Save whole chunks / save only changes (diffs) | Diffs per chunk (doors, loot, barricades, corpses) | Diffs per chunk |
| Region placement | Noise / Voronoi cells / coarse grid | Coarse grid of regions, noise for edges | Coarse grid of regions, noise for edges |
| Buildings | Fully generated / templates placed procedurally / hybrid | Templates placed procedurally (15–30 templates) | Templates placed procedurally; start with about 15 |
| Template format | Godot scenes / text or JSON files / image maps | Plain text files Claude Code can write and edit | Plain text files |
| Floors | Single storey / multi-storey | Single storey; basements and upper floors later | Single storey; basements and upper floors later |
| Loot tables | Hard-coded / data files per room type | Data files per room type | Data files per room type (with Looting) |
| Zombie memory | Respawn on reload / persist per chunk | Persist killed zombies in the chunk diff | Persist killed zombies in the chunk diff |

**Test before trusting:** a debug view that renders a 20×20-chunk overview from a seed (part of M0).

## Zombies and AI

| Decision | Options | Suggested default | Your choice |
| --- | --- | --- | --- |
| Behaviour model | State machine / behaviour tree / utility AI | State machine: idle, wander, investigate noise, chase, attack | State machine: idle, wander, investigate noise, chase, attack |
| Senses | Sight / hearing / smell | Sight (cone + line of sight) and hearing (noise events) | Sight (cone + line of sight) and hearing (noise events) |
| Noise system | Per-action noise radius | Every action emits a radius; zombies inside investigate | Every action emits a radius; zombies inside investigate. Surface type changes footstep radius |
| Pathfinding | Grid A\* / navigation mesh / flow field | Godot navigation per chunk; flow field later if hordes lag | Godot navigation per chunk; flow field later if needed |
| Speed | Shamblers / runners / mix | Shamblers, slightly slower than walking pace | Shamblers, slightly slower than walking pace |
| Hordes | Individual only / groups following a leader | Individual first; groups later | Individual first; groups later |
| Off-screen zombies | Simulated / frozen / simplified | Frozen outside active chunks | Frozen outside active chunks |
| Performance budget | Max active zombies at 60 fps | 150 active on the M3 Pro; measure, then raise | 150 active; measure, then raise |
| Difficulty levers | Density, speed, sight range, damage | All four as config values | All four as config values |

## Technical decisions

| Decision | Options | Suggested default | Why it matters | Your choice |
| --- | --- | --- | --- | --- |
| Engine | Godot 4 / Unity / Bevy / Phaser / MonoGame | Godot 4, latest stable, version pinned | Text-based scenes and scripts; free; strong 2D tilemaps and noise | Godot 4.8 stable (latest at M0), pinned in `GODOT_VERSION` |
| Language | GDScript / C# | GDScript | Most examples and docs; no build step | GDScript |
| Perspective | Top-down / isometric / 3D fixed camera | Top-down first; isometric later | Isometric adds draw-order and art problems | 3D with an orthographic camera at 30° down, 45° diagonal (isometric look, as in Project Zomboid) |
| Tile size | 16 / 32 / 64 px | 32 px | Decides usable asset packs | 1 tile = 1 world unit (about 1 m) in 3D |
| Rendering | TileMapLayer / custom drawing | TileMapLayer per chunk | Built-in, fast, fits chunk loading | 3D mesh per chunk (ground) plus multimeshes for props, Forward+ renderer |
| Target platform | Windows / macOS / Linux / web | Your desktop OS only | One machine to develop, test and play | macOS native, Apple Silicon (MacBook Pro M3 Pro, 32 GB); Windows and web as later exports |
| Resolution and scaling | Fixed pixel-art resolution / free scaling | 640×360 base, integer scaling | Keeps pixel art sharp | Native resolution; a pixelated low-res mode stays optional for later |
| Input | Keyboard + mouse / controller | Keyboard + mouse, all keys in the input map | Rebinding comes free later | Keyboard + mouse, all keys in the input map |
| Save format | JSON / Godot resources / binary | JSON per chunk diff + one world file | Human-readable for debugging | JSON per chunk diff + one world file |
| Content data | Hard-coded / JSON / Godot resources | JSON for items, loot tables, templates | Balance without code changes | JSON |
| Project structure | By type / by feature | By feature | Related files stay together | By feature (world/, buildings/, zombies/, player/) |
| Testing | None / unit / unit + headless smoke run | gdUnit4 or GUT + headless smoke run | The only way Claude Code can check its own work | GUT unit tests + a headless smoke run |
| Version control | git local / git + GitHub | git + private GitHub repo, Godot .gitignore | Undo button and backup | git + public GitHub repo (hoddington/zombie), Godot .gitignore |
| Performance target | fps at max zombie count | 60 fps on the M3 Pro | Measured, not assumed | 60 fps with 150 active zombies |

## Art, UI and audio

| Decision | Options | Suggested default | Your choice |
| --- | --- | --- | --- |
| Art style | Pixel art / flat vector / low-poly 3D | Pixel art at 32 px tiles | Low-poly 3D |
| Asset source | Free packs / purchased / commissioned / own | Free CC0 pack for the first milestones | Free CC0 low-poly 3D pack, picked when art starts |
| Placeholders | Coloured shapes / assets from day one | Coloured shapes until the gameplay gate passes | Flat-coloured low-poly shapes until M2's gate passes, except trees: sprite trees (crossed planes) from "Tree Sprites" by klamtii, already in |
| Licence tracking | None / CREDITS file | CREDITS.md listing every asset, source and licence | CREDITS.md |
| Lighting | None / day-night tint / dynamic light and vision cone | Day-night tint first; vision cone later | One sun with soft shadows and a vignette from M0.5; day-night tint with Day and night |
| HUD | Minimal stats / full survival panel | Health, hunger, noise indicator, time of day | Health and noise indicator now; hunger and time of day with their features |
| Inventory UI | List / grid | List matching the weight-based inventory | List (with Looting) |
| Font | Engine default / pixel font | One free pixel font, noted in CREDITS.md | One free pixel font, noted in CREDITS.md |
| Audio | None / free SFX / music | Free SFX for footsteps, doors, zombies; music later | Free SFX for footsteps, doors, zombies; music later |

## Working with Claude Code

**Rules for Claude Code:**

1. Work on one milestone task at a time; ask before starting anything outside it.
2. Before writing code for a new system, write a short plan and wait for approval.
3. Every new system gets unit tests; run the tests and the headless smoke run before saying a task is done.
4. Never hard-code tunable values; put them in config or data files.
5. Commit after each working step with a clear message; never commit a broken build.
6. Keep files under about 300 lines; split by responsibility.
7. When two parts of this doc contradict each other, or a needed decision is missing, ask instead of guessing.
8. Update the decision log when a decision changes.

**Rules for Alex:**

- One session per feature; `/clear` between features.
- Opus for design and hard bugs, Sonnet for implementation.
- Bug reports state: what you did, what you expected, what happened, and the log output.
- Play-test after every task. You are the only one who sees the screen.
- Check `/usage` at the start of each session.

**Definition of done for a task:** tests pass, smoke run passes, Alex has seen it work in the game, committed.

## Decision log, risks and open questions

**Decision log** (newest first):

| Date | Decision | Why | Replaces |
| --- | --- | --- | --- |
| 2026-12-21 | M0.5 gate passed on the M3 Pro; trees are sprites ("Tree Sprites" by klamtii, two crossed planes per tree, species and views mixed at random); forest tree chance 18% → 14.4% | Low-poly trees looked sterile; dense forest was hard to move through under pressure | Low-poly placeholder trees until M2's gate; 18% tree chance |
| 2026-12-21 | New milestone M0.5 Isometric 3D before M1: 3D world, orthographic camera at 30° down and 45° diagonal (look-test angle A), low-poly art, native resolution, sun and shadows | Alex wants the Project Zomboid look; cheapest before M1 builds buildings | Top-down 2D, TileMapLayer, 32 px pixel art, 640×360 base, no lighting |
| 2026-12-21 | Movement relative to the screen (W moves up the screen); mouse wheel steps through fixed zoom levels | Alex's choice, as in Project Zomboid | W = world north, fixed zoom |
| 2026-12-20 | Roads (layer 2: arterial network and town/suburb streets) built in M0; plots follow in M1 | M1 plots attach to roads | Roads unassigned to a milestone |
| 2026-12-20 | GitHub repo stays public | Alex's choice | Private repo |
| 2026-12-20 | Engine pinned to Godot 4.8 stable; GUT 9.7.1 vendored in `addons/gut` | Latest stable at M0 | "Latest stable at M0" |
| 2026-12-20 | All blank "Your choice" cells take the suggested default | Sensible starting point; any row can change later | Blank cells |
| 2026-12-20 | Testing framework: GUT | The default named two options; one had to be picked. Simple, pure GDScript, runs headless | "gdUnit4 or GUT" |
| 2026-12-20 | Levelling targets: max level 50, about 10 levels per hour, max at about 5 hours; one meaningful skill point per level; built as a Later feature | Fixes the pace before the system is designed | "Roughly 5 hours to max", no level count |
| 2026-12-20 | Looting and inventory stay Later; M1 containers open and close but hold nothing | Loot is added feature by feature after the first build | Loot implied by the pitch and M1 |
| 2026-12-20 | First build = items marked "In (now)" only, as M0 to M2; old M3 (hunger, day and night, save and load) moves to Later features | Keep the first build small; the rest comes feature by feature | M3 Survival loop milestone |
| 2026-12-20 | Enterable buildings moved to "In (now)" and built in M1 | Buildings are the core of the loop | Buildings marked Later while M1 built them |
| 2026-12-15 | Target platform: macOS native on Apple Silicon | Development and play on a MacBook Pro M3 Pro; a browser build limits performance and save reliability | Desktop OS, undecided |

**Known risks:**

| Risk | Early signal | Fallback |
| --- | --- | --- |
| Generated buildings look samey or illogical | You stop entering houses after 10 minutes | More hand-made templates, fewer generated rooms |
| Chunk persistence bugs (doors reset, loot respawns) | Anything changes after walking away and back | Automated test: change, unload, reload, compare |
| Zombie count kills performance | fps drops below target with a horde | Freeze off-screen zombies, cap active count, flow fields |
| Scope creep | New features added before the current gate passes | Move it to "Later" in the scope list |
| Art never gets done | Still coloured boxes after the gameplay gate | Commit to one free pack and stop looking |
| Usage limits slow progress | Hitting the 5-hour limit daily | Shorter sessions, Sonnet for implementation |
| Empty buildings feel pointless | M1 and M2 play-tests feel aimless | Pull Looting forward as the first Later feature |

**Open questions:**

- [ ] **Permadeath vs. 5-hour progression (undecided).** With 45 to 60 minute sessions and permanent death, a run that dies in its first session reaches about level 10 of 50. Max level needs about 5 sessions without dying. Is that the intent, or should something carry over between deaths (for example a share of XP, or unlocked skills)? Decide before the Levelling feature starts.
- [ ] **Basic health in M2 (assumed, confirm).** The v1 scope list put all of health under "Later", but zombie threat and permadeath need a way to die. v2 assumes simple hit points in M2; injury stays Later.
- [ ] **What carries over in "new character in the same world"?** Proposed: the world keeps its changes (looted houses stay looted, killed zombies stay dead); the character's items are gone. Confirm with the Looting feature.
- [ ] **Order of the Later features.** Suggested: Looting and inventory, Save and load, Day and night, Hunger, Levelling, Skill tree, then the rest.
