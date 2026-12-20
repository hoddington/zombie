class_name ChunkWorker
extends RefCounted
## Generates chunk data on a background thread with its own generator.
## The main thread queues chunk coordinates and collects finished data.

var _gen: ChunkGenerator
var _thread := Thread.new()
var _mutex := Mutex.new()
var _semaphore := Semaphore.new()
var _queue: Array[Vector2i] = []
var _results: Dictionary = {}  # Vector2i -> PackedByteArray
var _exit := false


func _init(seed_value: int, world_cfg: Dictionary) -> void:
	_gen = ChunkGenerator.new(seed_value, world_cfg)
	_thread.start(_run)


## Replaces the waiting queue (nearest first). Work already running finishes.
func set_queue(chunks: Array[Vector2i]) -> void:
	_mutex.lock()
	_queue = chunks.duplicate()
	_mutex.unlock()
	_semaphore.post()


## Returns and forgets all finished chunks.
func take_results() -> Dictionary:
	_mutex.lock()
	var out := _results
	_results = {}
	_mutex.unlock()
	return out


func stop() -> void:
	_mutex.lock()
	_exit = true
	_mutex.unlock()
	_semaphore.post()
	if _thread.is_started():
		_thread.wait_to_finish()


func _run() -> void:
	while true:
		_semaphore.wait()
		while true:
			_mutex.lock()
			if _exit:
				_mutex.unlock()
				return
			if _queue.is_empty():
				_mutex.unlock()
				break
			var chunk: Vector2i = _queue.pop_front()
			_mutex.unlock()
			var data := _gen.generate_chunk(chunk)
			_mutex.lock()
			_results[chunk] = data
			_mutex.unlock()
