// The raft's V-shaped foam wake: two arms spreading back from the stern, broken foam that streams away with the
// river (global `flow` = distance run), fading along the arms. Mesh UV: u across an arm, v from the stern back.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://shaders/river_world.gdshaderinc"

uniform float strength = 1.0; // 0 = off (airborne / under water)

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	VERTEX = bend(VERTEX);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	vec2 p = vec2(u * 3.0, v * 9.0 - flow * 1.1);
	float n = vn(p) * 0.65 + vn(p * 2.3 + 7.0) * 0.35;
	// a bright crest on the outer edge, broken foam inside
	float edge = smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.55, u);
	float crest = smoothstep(0.55, 0.85, u) * smoothstep(1.0, 0.85, u);
	float foam = smoothstep(0.45 - 0.25 * v, 0.75, n) * edge + crest * 0.8 * smoothstep(0.3, 0.6, n);
	float fade = smoothstep(0.0, 0.06, v) * pow(1.0 - v, 1.4);
	ALBEDO = vec3(0.95, 0.99, 1.0);
	ALPHA = clamp(foam * fade * strength, 0.0, 0.9);
}
