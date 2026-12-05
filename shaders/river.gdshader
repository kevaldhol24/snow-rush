// Toot Run river: stylized water flowing towards the camera. Stepped at waterfalls, curved with the world.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, specular_schlick_ggx, cull_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
global uniform int art_style;

uniform float half_width = 6.5;
uniform vec3 deep : source_color = vec3(0.04, 0.42, 0.58);
uniform vec3 shallow : source_color = vec3(0.16, 0.72, 0.78);
uniform vec3 foam_col : source_color = vec3(0.93, 0.98, 1.0);
// the next biome's colours, from river distance pal_d on (the next waterfall)
uniform vec3 deep_b : source_color = vec3(0.04, 0.42, 0.58);
uniform vec3 shallow_b : source_color = vec3(0.16, 0.72, 0.78);
uniform float pal_d = 1e9;

varying vec3 v_flat; // before curving, for patterns
varying float v_drop; // how steep the water is here (waterfalls)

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
	v_flat = VERTEX;
	float d = flow - VERTEX.z;
	float lv = level_at(d);
	v_drop = clamp((level_at(d - 1.5) - level_at(d + 1.5)) / 3.0, 0.0, 1.0);
	VERTEX.y += lv;
	// gentle swell, rougher on the drops
	float z = VERTEX.z - flow;
	VERTEX.y += sin(z * 0.35 + VERTEX.x * 0.6 + TIME * 1.3) * 0.05 + sin(z * 0.9 - TIME * 2.0) * 0.025;
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec2 p = vec2(v_flat.x, v_flat.z - flow);
	if (art_style == 3) {
		p = floor(p * 2.0) / 2.0; // blocky water
	}
	float n = vnoise(p * vec2(0.6, 0.12)) * 0.6 + vnoise(p * vec2(1.7, 0.4) + TIME * 0.2) * 0.4;
	float k = smoothstep(pal_d + 1.0, pal_d + 4.0, flow - v_flat.z);
	vec3 col = mix(mix(deep, deep_b, k), mix(shallow, shallow_b, k), smoothstep(0.25, 0.85, n));
	// foam streaks stretched along the flow
	float streak = vnoise(p * vec2(2.2, 0.18));
	float foam = smoothstep(0.78, 0.92, streak) * 0.75;
	// white water at the banks
	float edge = smoothstep(half_width - 1.6, half_width - 0.2, abs(v_flat.x));
	float churn = vnoise(p * vec2(2.5, 1.2) + vec2(0.0, TIME * 1.5));
	foam = max(foam, edge * smoothstep(0.25, 0.7, churn));
	// waterfalls: fast white sheets going over, churned water under
	float sheet = vnoise(vec2(p.x * 3.0, p.y * 0.6 + TIME * 6.0));
	foam = max(foam, v_drop * mix(0.55, 1.0, sheet));
	if (art_style == 2 || art_style == 3) {
		foam = step(0.45, foam); // crisp foam
	}
	if (art_style == 4) {
		// brighter, cleaner blues, a gloss band and soft rounded foam with a blue shadow under it
		col = mix(col, vec3(0.2, 0.75, 1.0), 0.35);
		col = mix(col * 0.82, col * 1.15, smoothstep(0.3, 0.75, vnoise(p * vec2(0.35, 0.08) + TIME * 0.1)));
		float soft = smoothstep(0.35, 0.55, foam);
		float under = smoothstep(0.2, 0.4, foam) - soft;
		col = mix(col, col * vec3(0.55, 0.7, 0.95), under * 0.6);
		foam = soft;
		// sparkles drifting on the surface
		vec2 cell = floor(p * vec2(1.2, 0.5));
		float h = hash(cell + floor(TIME * 1.5));
		vec2 c = fract(p * vec2(1.2, 0.5)) - 0.5;
		float sp = step(0.93, h) * smoothstep(0.12, 0.0, length(c * vec2(1.0, 1.6)));
		col += vec3(sp) * 0.9;
		// a dark blue line where the water meets the bank, like an outline
		col = mix(col, vec3(0.05, 0.22, 0.45), smoothstep(half_width - 0.45, half_width - 0.1, abs(v_flat.x)) * 0.8);
	}
	col = mix(col, foam_col, foam);
	// a little sky glint at grazing angles
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	ALBEDO = col * (1.0 - f);
	EMISSION = mix(col * 0.1 + vec3(fres * 0.25), fog_color.rgb, f);
	ROUGHNESS = mix(0.1, 0.6, foam);
	SPECULAR = 0.65;
}
