extends Node
## Saves screenshots of a running game and quits:
##   godot --path . -- --seed=42 --screenshot=/abs/dir [--at=x,z] [--walk=x,z] [--name=forest]
## Takes one PNG per zoom level after the world has settled. --at moves the
## player to a tile first (the jump counts as a stall); --walk then walks
## that ground direction for a few seconds. Needs a real renderer.

var _world: Node
var _out_dir: String
var _walk := Vector2.ZERO
var _at: Variant = null
var _name := "game"
var _settle_frames: int
var _walk_seconds: float


func setup(world: Node, out_dir: String, args: Dictionary, debug_cfg: Dictionary) -> void:
	var walk := str(args.get("walk", ""))
	_name = str(args.get("name", "game"))
	if args.has("at"):
		var a := str(args["at"]).split(",")
		_at = Vector2(float(a[0]) + 0.5, float(a[1]) + 0.5)
	_world = world
	_out_dir = out_dir
	_settle_frames = int(debug_cfg["screenshot_settle_frames"])
	_walk_seconds = float(debug_cfg["screenshot_walk_seconds"])
	if not walk.is_empty():
		var p := walk.split(",")
		_walk = Vector2(float(p[0]), float(p[1]))


func _ready() -> void:
	_world.hud.visible = true
	if _at != null:
		_world.player.position = Vector3(_at.x, 0, _at.y)
	if _walk != Vector2.ZERO:
		_world.player.autopilot_direction = _walk
		await get_tree().create_timer(_walk_seconds).timeout
		_world.player.autopilot_direction = Vector2.ZERO
	for i in range(_world.rig.zoom_levels_count()):
		_world.rig.set_zoom_index(i)
		for f in range(_settle_frames):
			await RenderingServer.frame_post_draw
		var path := "%s/%s_zoom%d.png" % [_out_dir, _name, i + 1]
		get_viewport().get_texture().get_image().save_png(path)
		print("screenshot: %s" % path)
	get_tree().quit(0)
