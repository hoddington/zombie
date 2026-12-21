// Things that can stand between the camera and the player (trees now, walls
// in M1). Inside a circle around the player, seen from the camera, the parts
// that are in front of the player dissolve with a dither, so the player is
// never hidden. The globals are set every frame by CameraRig.
shader_type spatial;

global uniform vec3 occlusion_player;
global uniform vec3 occlusion_view_dir;
global uniform float occlusion_radius;
global uniform float occlusion_min_front;

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness = 0.95;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = world_pos - occlusion_player;
	float along = dot(d, occlusion_view_dir);
	if (along > occlusion_min_front) {
		float perp = length(d - along * occlusion_view_dir);
		float fade = 1.0 - smoothstep(occlusion_radius * 0.6, occlusion_radius, perp);
		// Interleaved gradient noise: a stable dither per screen pixel.
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (fade > n) {
			discard;
		}
	}
	// Instance colours carry a brightness factor in gamma space.
	ALBEDO = albedo.rgb * pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = roughness;
}
