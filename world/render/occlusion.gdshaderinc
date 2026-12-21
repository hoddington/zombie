// Shared by everything that can stand between the camera and the player
// (trees now, walls in M1). Inside a circle around the player, seen from the
// camera, the parts in front of the player dissolve with a dither, so the
// player is never hidden. The globals are set every frame by CameraRig.

global uniform vec3 occlusion_player;
global uniform vec3 occlusion_view_dir;
global uniform float occlusion_radius;
global uniform float occlusion_min_front;

// True when this fragment should be discarded.
bool occluding(vec3 world_pos, vec2 frag_coord) {
	vec3 d = world_pos - occlusion_player;
	float along = dot(d, occlusion_view_dir);
	if (along <= occlusion_min_front) {
		return false;
	}
	float perp = length(d - along * occlusion_view_dir);
	float fade = 1.0 - smoothstep(occlusion_radius * 0.6, occlusion_radius, perp);
	// Interleaved gradient noise: a stable dither per screen pixel.
	float n = fract(52.9829189 * fract(dot(frag_coord, vec2(0.06711056, 0.00583715))));
	return fade > n;
}
