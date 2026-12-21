class_name WorldLighting
extends Node3D
## Sun with soft shadows, ambient light, tone mapping and a light vignette.
## All values from config/render.json.


func setup(render_cfg: Dictionary) -> void:
	name = "Lighting"
	var lc: Dictionary = render_cfg["light"]
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(float(lc["pitch_deg"]), float(lc["yaw_deg"]), 0)
	sun.light_energy = float(lc["energy"])
	sun.light_color = Color(str(lc["color"]))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = float(lc["shadow_max_distance"])
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(str(lc["background_color"]))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(lc["ambient_color"]))
	env.ambient_light_energy = float(lc["ambient_energy"])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = bool(lc["ssao"])
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var layer := CanvasLayer.new()
	layer.name = "Vignette"
	layer.layer = -1
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float strength;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.35, 0.8, d) * strength);
}"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("strength", float(render_cfg["vignette_strength"]))
	vig.material = sm
	layer.add_child(vig)
	add_child(layer)
