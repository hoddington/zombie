class_name World
extends Node3D
## Root of a run: builds the generator from the seed, finds the suburb spawn,
## and wires streamer, player, camera, lighting and debug tools together.

const SmokeRunner := preload("res://tests/smoke/smoke_runner.gd")
const Screenshot := preload("res://debug/screenshot.gd")

var seed_value: int
var generator: ChunkGenerator
var streamer: ChunkStreamer
var player: Player
var rig: CameraRig
var hud: DebugHud
var overview: OverviewPanel

var _world_cfg: Dictionary


func _ready() -> void:
	var args := GameArgs.parse(OS.get_cmdline_user_args())
	if args.has("smoke"):
		args["seed"] = str(int(GameConfig.section("smoke")["seed"]))
	start(GameArgs.seed_from(args), GameArgs.tile_from(args, "at"))
	if args.has("smoke"):
		var runner := SmokeRunner.new()
		runner.setup(self, GameConfig.section("smoke"))
		add_child(runner)
	if args.has("screenshot"):
		var shot := Screenshot.new()
		shot.setup(self, str(args["screenshot"]), args, GameConfig.section("debug"))
		add_child(shot)


## `start_tile` (from --at=x,y) overrides the suburb spawn, for checking a place.
func start(p_seed: int, start_tile: Variant = null) -> void:
	seed_value = p_seed
	_world_cfg = GameConfig.section("world")
	var render_cfg := GameConfig.section("render")
	generator = ChunkGenerator.new(seed_value, _world_cfg)

	var lighting := WorldLighting.new()
	lighting.setup(render_cfg)
	add_child(lighting)

	streamer = ChunkStreamer.new()
	streamer.name = "Chunks"
	streamer.setup(seed_value, _world_cfg, render_cfg)
	add_child(streamer)

	rig = CameraRig.new()
	rig.name = "CameraRig"
	rig.setup(GameConfig.section("camera"), render_cfg["occlusion"])
	add_child(rig)
	rig.camera.make_current()

	player = Player.new()
	player.name = "Player"
	player.setup(GameConfig.section("player"))
	player.rig = rig
	var spawn: Vector2i = start_tile if start_tile != null else SpawnFinder.find_spawn_tile(generator, _world_cfg["spawn"])
	var g := WorldCoords.tile_center(spawn)
	player.position = Vector3(g.x, 0, g.y)
	add_child(player)
	rig.follow(player.position)

	streamer.load_immediately(player.ground_position())

	var debug_cfg := GameConfig.section("debug")
	hud = DebugHud.new()
	hud.setup(self, debug_cfg)
	add_child(hud)
	overview = OverviewPanel.new()
	overview.setup(seed_value, _world_cfg, debug_cfg)
	add_child(overview)
	print("World: seed %d, spawn tile %s (%s)" % [seed_value, spawn, region_name_at(spawn)])


func _process(_delta: float) -> void:
	rig.follow(player.position)
	streamer.update(player.ground_position(), visible_world_rect())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_overview"):
		overview.toggle(player_tile())


## Ground rect (X, Z) the camera can see.
func visible_world_rect() -> Rect2:
	return rig.visible_ground_rect()


func player_tile() -> Vector2i:
	return WorldCoords.ground_to_tile(player.ground_position())


func region_name_at(tile: Vector2i) -> String:
	return RegionTypes.name_of(generator.regions.region_at(tile.x, tile.y))


func debug_text() -> String:
	var tile := player_tile()
	return "Seed %d  tile %s  chunk %s  %s on %s  zoom %d\nViews %d  data %d  built %d  stalls %d" % [
		seed_value, tile, streamer.centre_chunk, region_name_at(tile),
		TileTypes.name_of(streamer.loaded_tile_at(tile)), rig.zoom_index + 1,
		streamer.view_count(), streamer.data_count(), streamer.views_built, streamer.stalls]
