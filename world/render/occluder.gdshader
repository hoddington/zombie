// Low-poly props that dissolve in front of the player (occlusion.gdshaderinc).
shader_type spatial;

#include "res://world/render/occlusion.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness = 0.95;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (occluding(world_pos, FRAGCOORD.xy)) {
		discard;
	}
	// Instance colours carry a brightness factor in gamma space.
	ALBEDO = albedo.rgb * pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = roughness;
}
