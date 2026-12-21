class_name ChunkBuilder
extends RefCounted
## Turns a chunk coordinate into a ChunkBuild: generator tiles, ground mesh
## and props. Holds its own generator, so each thread uses its own builder.

var gen: ChunkGenerator
var _mesher: GroundMesher
var _props: PropPlacer
var _wall_bottom: float
var _wall_top: float


func _init(seed_value: int, world_cfg: Dictionary, render_cfg: Dictionary) -> void:
	gen = ChunkGenerator.new(seed_value, world_cfg)
	_mesher = GroundMesher.new(seed_value, gen.chunk_size,
			OverviewRenderer.tile_colors(world_cfg), render_cfg["ground"])
	_props = PropPlacer.new(seed_value, render_cfg)
	_wall_bottom = float(render_cfg["collision"]["wall_bottom"])
	_wall_top = float(render_cfg["collision"]["wall_top"])


func build(chunk: Vector2i) -> ChunkBuild:
	var b := ChunkBuild.new()
	b.chunk = chunk
	b.tiles = gen.generate_chunk(chunk)
	var mesh := _mesher.build(gen, chunk, _wall_bottom, _wall_top)
	b.ground = mesh["ground"]
	b.walls = mesh["walls"]
	var props := _props.place(b.tiles, chunk, gen.chunk_size)
	b.trunks = props["trunks"]
	b.canopies = props["canopies"]
	b.sprites = props["sprites"]
	b.bushes = props["bushes"]
	b.grass = props["grass"]
	b.tree_points = props["tree_points"]
	return b
