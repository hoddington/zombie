// Sprite trees: two crossed upright planes, each showing one view of the same
// tree from an atlas (tools/make_tree_atlas.py). INSTANCE_CUSTOM holds the
// atlas cells of plane A and plane B, a mirror flag and the trunk base.
// Alpha scissor keeps depth and shadows exact; lighting uses an upward
// normal so both planes are lit alike. Dissolves in front of the player.
shader_type spatial;
render_mode cull_disabled;

#include "res://world/render/occlusion.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float cols = 6.0;
uniform float rows = 5.0;
uniform float alpha_cut = 0.5;

varying vec3 world_pos;
varying vec2 atlas_uv;
varying float shade;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// UV2.x marks the plane: 0 = plane A, 1 = plane B.
	float cell = UV2.x < 0.5 ? INSTANCE_CUSTOM.x : INSTANCE_CUSTOM.y;
	float u = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	// Shift down so the trunk base (INSTANCE_CUSTOM.w of the cell height)
	// sits on the ground: the mesh's bottom is at y = 0.
	float v = UV.y * INSTANCE_CUSTOM.w;
	atlas_uv = vec2((mod(cell, cols) + u) / cols, (floor(cell / cols) + v) / rows);
	shade = COLOR.r;
}

void fragment() {
	vec4 tex = texture(atlas, atlas_uv);
	if (tex.a < alpha_cut || occluding(world_pos, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = tex.rgb * shade;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
