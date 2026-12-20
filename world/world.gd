class_name World
extends Node2D
## Root of a run: builds the generator from the seed, finds the suburb spawn,
## and wires streamer, player and debug tools together.

const SmokeRunner := preload("res://tests/smoke/smoke_runner.gd")

var seed_value: int
var generator: ChunkGenerator
var streamer: ChunkStreamer
var player: Player
var hud: DebugHud
var overview: OverviewPanel

var _world_cfg: Dictionary
var _tile_size: int
var _camera: Camera2D


func _ready() -> void:
	var args := GameArgs.parse(OS.get_cmdline_user_args())
	if args.has("smoke"):
		args["seed"] = str(int(GameConfig.section("smoke")["seed"]))
	start(GameArgs.seed_from(args))
	if args.has("smoke"):
		var runner := SmokeRunner.new()
		runner.setup(self, GameConfig.section("smoke"))
		add_child(runner)


func start(p_seed: int) -> void:
	seed_value = p_seed
	_world_cfg = GameConfig.section("world")
	_tile_size = int(_world_cfg["tile_size_px"])
	generator = ChunkGenerator.new(seed_value, _world_cfg)

	streamer = ChunkStreamer.new()
	streamer.name = "Chunks"
	streamer.setup(generator, _world_cfg, TilesetBuilder.build(_world_cfg))
	add_child(streamer)

	player = Player.new()
	player.name = "Player"
	player.setup(GameConfig.section("player"))
	var spawn := SpawnFinder.find_spawn_tile(generator, _world_cfg["spawn"])
	player.position = WorldCoords.tile_center_pixel(spawn, _tile_size)
	add_child(player)
	_camera = Camera2D.new()
	player.add_child(_camera)
	_camera.make_current()
	_camera.force_update_scroll()

	streamer.load_immediately(player.position)

	var debug_cfg := GameConfig.section("debug")
	hud = DebugHud.new()
	hud.setup(self, debug_cfg)
	add_child(hud)
	overview = OverviewPanel.new()
	overview.setup(seed_value, _world_cfg, debug_cfg)
	add_child(overview)
	print("World: seed %d, spawn tile %s (%s)" % [seed_value, spawn, region_name_at(spawn)])


func _process(_delta: float) -> void:
	streamer.update(player.position, visible_world_rect())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_overview"):
		overview.toggle(player_tile())


func visible_world_rect() -> Rect2:
	var size := get_viewport_rect().size / _camera.zoom
	return Rect2(_camera.get_screen_center_position() - size * 0.5, size)


func player_tile() -> Vector2i:
	return WorldCoords.pixel_to_tile(player.position, _tile_size)


func region_name_at(tile: Vector2i) -> String:
	return RegionTypes.name_of(generator.regions.region_at(tile.x, tile.y))


func debug_text() -> String:
	var tile := player_tile()
	return "Seed %d  tile %s  chunk %s  %s on %s\nViews %d  data %d  built %d  stalls %d" % [
		seed_value, tile, streamer.centre_chunk, region_name_at(tile),
		TileTypes.name_of(streamer.loaded_tile_at(tile)),
		streamer.view_count(), streamer.data_count(), streamer.views_built, streamer.stalls]
