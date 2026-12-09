// Toot Run river bed (jungle look): sand, pebbles, dark stones, weed patches and moving caustics, seen through the
// clear water above it. Shallow at the banks, deeper down the middle and in pools (the same depth the water uses).
// Stepped at waterfalls and curved with the world, like the water.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
global uniform vec3 sun_dir;
#include "res://shaders/river_world.gdshaderinc"

uniform float half_width = 6.5;
uniform float max_depth = 1.2; // metres under the surface down the middle

varying vec3 v_flat;
varying float v_depth;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float caustic(vec2 q) {
	float t = TIME * 0.7;
	vec2 a = q;
	a += vec2(sin(a.y * 1.3 + t), cos(a.x * 1.1 - t * 0.8)) * 0.55;
	a += vec2(sin(a.y * 2.1 - t * 1.2), cos(a.x * 1.7 + t)) * 0.3;
	float v = abs(sin(a.x * 1.6) + sin(a.y * 1.6)) * 0.5;
	return pow(1.0 - clamp(v, 0.0, 1.0), 5.0);
}

// 0 at the banks, 1 in the deepest pools (shared with river.gdshader's jungle water)
float river_depth(vec2 p) {
	float shore = smoothstep(half_width - 3.6, half_width - 0.2, abs(p.x));
	float pool = vnoise(p * vec2(0.12, 0.035));
	return clamp(1.0 - shore * 1.15 + (pool - 0.5) * 0.55, 0.0, 1.0);
}

void vertex() {
	v_flat = VERTEX;
	vec2 p = vec2(VERTEX.x, VERTEX.z - flow);
	v_depth = river_depth(p);
	VERTEX.y = level_at(flow - VERTEX.z) - 0.15 - v_depth * max_depth;
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec2 p = vec2(v_flat.x, v_flat.z - flow);
	float d = river_depth(p);
	// sand, two tones
	vec3 col = mix(vec3(0.66, 0.58, 0.4), vec3(0.8, 0.72, 0.52), vnoise(p * 0.45));
	// pebbles: cells, each a rounded stone of its own shade
	vec2 g = p * 1.6;
	vec2 cell = floor(g);
	vec2 fc = fract(g) - 0.5;
	float h = hash(cell);
	vec2 off = (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.4;
	float peb = smoothstep(0.32, 0.22, length(fc - off) * (1.0 + h));
	vec3 stone = mix(vec3(0.42, 0.4, 0.36), vec3(0.62, 0.6, 0.55), hash(cell + 1.3));
	col = mix(col, stone, peb * step(0.45, h));
	// bigger dark stones, sparse
	vec2 g2 = p * 0.35;
	vec2 c2 = floor(g2);
	float h2 = hash(c2 + 9.0);
	float big = smoothstep(0.28, 0.2, length(fract(g2) - 0.5 - (vec2(hash(c2), hash(c2 + 2.0)) - 0.5) * 0.3));
	col = mix(col, vec3(0.3, 0.3, 0.28), big * step(0.72, h2));
	// weed patches, greener in the deep
	float weed = smoothstep(0.6, 0.75, vnoise(p * vec2(0.5, 0.25) + 31.0)) * smoothstep(0.2, 0.6, d);
	col = mix(col, vec3(0.32, 0.55, 0.2) * (0.8 + 0.4 * h), weed * 0.6); // h: the pebble cell hash, a free variation
	// caustics, stronger in the shallows
	col += vec3(1.0, 0.97, 0.8) * caustic(p * 0.85) * mix(0.55, 0.2, d);
	// what the water does to it: red goes first, so the shallows look cyan-tinted sand and the deep turns teal
	vec3 absorb = mix(vec3(0.82, 1.0, 1.0), vec3(0.18, 0.62, 0.72), smoothstep(0.0, 1.0, d));
	col = col * absorb + vec3(0.0, 0.1, 0.13) * d;
	float f = smoothstep(fog_start, fog_end, length(VERTEX));
	ALBEDO = mix(col, fog_color.rgb, f);
}
