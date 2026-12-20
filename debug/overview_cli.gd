extends SceneTree
## Headless overview export:
##   godot --headless --path . -s res://debug/overview_cli.gd -- --seed=42 --out=overview.png
## Optional: --cx=0 --cy=0 (centre chunk), --size=20 (chunks), --step=4 (tiles per pixel).


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	var world_cfg := GameConfig.section("world")
	var debug_cfg := GameConfig.section("debug")
	var seed_value := int(args.get("seed", "1"))
	var out_path: String = args.get("out", "overview.png")
	var size := int(args.get("size", str(debug_cfg["overview_size_chunks"])))
	var step := int(args.get("step", str(debug_cfg["overview_tiles_per_pixel"])))
	var centre := Vector2i(int(args.get("cx", "0")), int(args.get("cy", "0")))
	var gen := ChunkGenerator.new(seed_value, world_cfg)
	var started := Time.get_ticks_msec()
	var image := OverviewRenderer.render(gen, centre, size, step,
			OverviewRenderer.tile_colors(world_cfg), Color(str(debug_cfg["overview_grid_color"])))
	var err := image.save_png(out_path)
	if err != OK:
		push_error("overview: cannot write %s (error %d)" % [out_path, err])
		quit(1)
		return
	print("overview: seed %d, %dx%d chunks around %s -> %s in %d ms" % [
		seed_value, size, size, centre, out_path, Time.get_ticks_msec() - started])
	quit(0)
