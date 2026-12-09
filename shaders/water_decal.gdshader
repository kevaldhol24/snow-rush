// Marks drawn on the water, under the river's curve: 0 a foam ring round something in the water (so obstacles
// read from far away), 1 a whirlpool (a turning spiral), 2 a patch of shallow rapids (choppy white water).
// A flat quad, UV 0..1 across it.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/river_world.gdshaderinc"

uniform int mode = 0;
uniform float strength = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0; // 0 middle, 1 edge
	float a = 0.0;
	vec3 col = vec3(0.95, 0.99, 1.0);
	if (mode == 0) {
		// a broken white ring with a soft trail
		float n = vnoise(c * 9.0 + vec2(0.0, TIME * 3.0));
		float ring = smoothstep(0.45, 0.62, r) * (1.0 - smoothstep(0.7, 0.98, r));
		a = ring * smoothstep(0.25, 0.6, n) * 0.9;
	} else if (mode == 1) {
		// whirlpool: a dark centre and white spiral arms turning
		float ang = atan(c.y, c.x);
		float arms = sin(ang * 3.0 + r * 9.0 - TIME * 5.0);
		float spiral = smoothstep(0.3, 0.9, arms) * smoothstep(0.08, 0.3, r) * (1.0 - smoothstep(0.75, 1.0, r));
		float hole = 1.0 - smoothstep(0.0, 0.35, r);
		col = mix(vec3(0.95, 0.99, 1.0), vec3(0.0, 0.12, 0.25), hole);
		a = max(spiral * 0.85, hole * 0.8);
	} else if (mode == 3) {
		// a soft shadow on the river bed under something standing in the water (seen through the clear water)
		float o = length(c * 2.0);
		col = vec3(0.0, 0.06, 0.1);
		a = (1.0 - smoothstep(0.3, 1.0, o)) * 0.8;
	} else if (mode == 4) {
		// dappled shade from a canopy over the water: a soft patch with light breaking through, leaves stirring
		float o = length(c * 2.0);
		float n = vnoise(c * 7.0 + vec2(TIME * 0.15, 0.0)) * 0.65 + vnoise(c * 15.0 - vec2(0.0, TIME * 0.2)) * 0.35;
		col = vec3(0.0, 0.08, 0.12);
		a = (1.0 - smoothstep(0.4, 1.0, o)) * smoothstep(0.3, 0.6, n) * 0.6;
	} else {
		// rapids: choppy white water over a rocky shallow, oval
		float edge = 1.0 - smoothstep(0.75, 1.0, length(c * vec2(2.0, 1.1)));
		float n = vnoise(vec2(c.x * 12.0, c.y * 5.0 - TIME * 4.0)) * 0.6 + vnoise(vec2(c.x * 24.0, c.y * 9.0 - TIME * 6.0)) * 0.4;
		a = smoothstep(0.45, 0.7, n) * edge * 0.95;
	}
	ALBEDO = col;
	ALPHA = a * strength;
}
