extends Node
## Headless smoke run: walks the player across many chunks at high speed and
## fails on any stall (a visible chunk not ready in time) or a gross frame.
## Started by `world.gd` when the game runs with `-- --smoke`.
## Exit code 0 = pass, 1 = fail. Script errors are caught by scripts/smoke.sh.

const DIRECTIONS: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2(-1, -1), Vector2.DOWN, Vector2.RIGHT]

var _world: Node
var _cfg: Dictionary
var _visited: Dictionary = {}
var _frame_ms: Array[float] = []
var _frames := 0
var _elapsed := 0.0
var _stalls_at_warmup := -1
var _dir_index := 0
var _chunks_since_turn := 0
var _last_pos := Vector2.ZERO  # ground position (X, Z)
var _still_time := 0.0
var _turns_when_stuck := 0
var _done := false
var _last_usec := 0


func setup(world: Node, smoke_cfg: Dictionary) -> void:
	_world = world
	_cfg = smoke_cfg


func _ready() -> void:
	_world.player.speed_multiplier = float(_cfg["speed_multiplier"])
	_world.player.autopilot_direction = DIRECTIONS[0]
	if bool(_cfg["ghost"]):
		# Walk through trees and water: this run tests streaming, not collision.
		_world.player.collision_mask = 0
	_last_pos = _world.player.ground_position()
	print("Smoke: seed %d, target %d chunks" % [_world.seed_value, int(_cfg["target_chunks_visited"])])


func _process(delta: float) -> void:
	if _done:
		return
	_frames += 1
	_elapsed += delta
	if _frames == int(_cfg["warmup_frames"]):
		_stalls_at_warmup = _world.streamer.stalls
	elif _frames > int(_cfg["warmup_frames"]):
		# Wall-clock time between frames: the engine's delta can be smoothed
		# or capped in headless mode and would hide a slow frame.
		_frame_ms.append((Time.get_ticks_usec() - _last_usec) / 1000.0)
	_last_usec = Time.get_ticks_usec()
	_track_chunks()
	_steer(delta)
	if _visited.size() >= int(_cfg["target_chunks_visited"]):
		_finish()
	elif _elapsed > float(_cfg["max_seconds"]):
		_finish("timed out after %.0f s" % _elapsed)


func _track_chunks() -> void:
	var chunk: Vector2i = _world.streamer.centre_chunk
	if not _visited.has(chunk):
		_visited[chunk] = true
		_chunks_since_turn += 1
		if _chunks_since_turn >= int(_cfg["turn_every_chunks"]):
			_turn()


func _steer(delta: float) -> void:
	var pos: Vector2 = _world.player.ground_position()
	if pos.distance_to(_last_pos) < 0.03:
		_still_time += delta
		if _still_time > float(_cfg["stuck_seconds"]):
			_turns_when_stuck += 1
			_turn()
	else:
		_still_time = 0.0
	_last_pos = pos


func _turn() -> void:
	_dir_index = (_dir_index + 1) % DIRECTIONS.size()
	_world.player.autopilot_direction = DIRECTIONS[_dir_index]
	_chunks_since_turn = 0
	_still_time = 0.0


func _finish(failure: String = "") -> void:
	_done = true
	var failures: Array[String] = []
	if not failure.is_empty():
		failures.append(failure)
	var stalls: int = _world.streamer.stalls - maxi(_stalls_at_warmup, 0)
	if stalls > 0:
		failures.append("%d stall(s): visible chunks were not ready in time" % stalls)
	var sorted := _frame_ms.duplicate()
	sorted.sort()
	var worst: float = sorted.back() if not sorted.is_empty() else 0.0
	# SMOKE_FRAME_GUARD=off reports frame times without failing on them. CI
	# uses it on the shared macOS VM, whose timing says little about a real Mac.
	var guard := OS.get_environment("SMOKE_FRAME_GUARD") != "off"
	if guard and worst > float(_cfg["fail_frame_ms"]):
		failures.append("worst frame %.1f ms > %.1f ms" % [worst, float(_cfg["fail_frame_ms"])])
	print("Smoke: %d chunks visited in %.1f s, %d frames, %d views built, %d stuck turns" % [
		_visited.size(), _elapsed, _frames, _world.streamer.views_built, _turns_when_stuck])
	print("Smoke: frame ms p50 %.1f  p99 %.1f  worst %.1f  (headless; not the M3 Pro gate)" % [
		_percentile(sorted, 0.5), _percentile(sorted, 0.99), worst])
	if failures.is_empty():
		print("SMOKE PASS")
		get_tree().quit(0)
	else:
		for f in failures:
			print("SMOKE FAIL: " + f)
		get_tree().quit(1)


static func _percentile(sorted: Array, q: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(q * (sorted.size() - 1)), 0, sorted.size() - 1)]
