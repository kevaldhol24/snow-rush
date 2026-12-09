// Toot Run river: stylized water flowing towards the camera. Stepped at waterfalls, curved with the world.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, specular_schlick_ggx, cull_disabled, blend_mix, depth_draw_never;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
global uniform int art_style;
global uniform int jungle_look;
global uniform vec3 sun_dir;

uniform float half_width = 6.5;
uniform vec3 deep : source_color = vec3(0.04, 0.42, 0.58);
uniform vec3 shallow : source_color = vec3(0.16, 0.72, 0.78);
uniform vec3 foam_col : source_color = vec3(0.93, 0.98, 1.0);
// the next biome's colours, from river distance pal_d on (the next waterfall)
uniform vec3 deep_b : source_color = vec3(0.04, 0.42, 0.58);
uniform vec3 shallow_b : source_color = vec3(0.16, 0.72, 0.78);
uniform float pal_d = 1e9;
uniform bool clear_water = true; // jungle: see-through, over river_bed.gdshader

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

// Clear jungle water (the Synty look): a sandy, pebbly bed seen through the shallows with caustics, deep teal in
// the middle and in pools, rapids streaks racing towards the camera, soft foam, sun glints.
float caustic(vec2 q) {
	float t = TIME * 0.7;
	vec2 a = q;
	a += vec2(sin(a.y * 1.3 + t), cos(a.x * 1.1 - t * 0.8)) * 0.55;
	a += vec2(sin(a.y * 2.1 - t * 1.2), cos(a.x * 1.7 + t)) * 0.3;
	float v = abs(sin(a.x * 1.6) + sin(a.y * 1.6)) * 0.5;
	return pow(1.0 - clamp(v, 0.0, 1.0), 5.0);
}

vec4 jungle_water(vec2 p, float foam_in) {
	float ax = abs(v_flat.x);
	float shore = smoothstep(half_width - 3.6, half_width - 0.2, ax); // 1 at the banks
	float pool = vnoise(p * vec2(0.12, 0.035));
	float depth = clamp(1.0 - shore * 1.15 + (pool - 0.5) * 0.55, 0.0, 1.0);
	// the bed: sand with pebbles, darker in the deep
	float pb = vnoise(p * 2.3);
	vec3 bed = mix(vec3(0.62, 0.55, 0.38), vec3(0.78, 0.7, 0.5), vnoise(p * 0.5));
	bed = mix(bed, vec3(0.48, 0.44, 0.36), smoothstep(0.62, 0.7, pb) * 0.7);
	float c = caustic(p * 0.85) * (1.0 - depth * 0.85);
	float k = smoothstep(pal_d + 1.0, pal_d + 4.0, flow - v_flat.z);
	vec3 dc = mix(deep, deep_b, k);
	vec3 sc = mix(shallow, shallow_b, k);
	vec3 shallow_c = bed * sc * 0.9 + vec3(1.0, 0.98, 0.85) * c * 0.35;
	vec3 col = mix(shallow_c, dc, smoothstep(0.05, 0.85, depth));
	// clear water: the bed (its own mesh) shows through; the surface is a teal tint, thin in the shallows
	float alpha = 1.0;
	if (clear_water) {
		col = mix(sc * 0.85, dc, smoothstep(0.0, 0.9, depth));
		alpha = mix(0.06, 0.38, smoothstep(0.2, 1.0, depth));
	}
	// rapids: streaks moving towards the camera, faster in the middle
	vec2 q = p + vec2(0.0, -TIME * mix(9.0, 6.0, shore));
	float s1 = vnoise(q * vec2(1.2, 0.3));
	float s2 = vnoise(q * vec2(2.6, 0.7) + 13.0);
	float streak = smoothstep(0.62, 0.8, s1 * 0.7 + s2 * 0.4) * 0.8;
	col = mix(col, mix(col * 1.5, vec3(0.85, 0.97, 1.0), 0.35), streak * (0.35 + depth * 0.3));
	alpha = mix(alpha, 0.9, streak * 0.45);
	// a lighter band of the surface catching the sky, broken up
	col += vec3(0.08, 0.12, 0.12) * smoothstep(0.55, 0.75, vnoise(q * vec2(0.4, 0.06))) * depth;
	// soft white water: at the banks, over the drops, and the noise foam
	float churn = vnoise(q * vec2(2.2, 0.9));
	float edge = smoothstep(half_width - 1.1, half_width - 0.1, ax) * smoothstep(0.3, 0.65, churn);
	float f = max(max(edge, foam_in * 0.45), v_drop * 0.9);
	col = mix(col, vec3(0.95, 0.99, 1.0), smoothstep(0.35, 0.6, f));
	alpha = mix(alpha, 1.0, smoothstep(0.35, 0.6, f));
	// sun glints
	vec2 g = p * vec2(1.4, 0.7) + vec2(0.0, -TIME * 4.0);
	vec2 cell = floor(g);
	float h = hash(cell + floor(TIME * 3.0));
	float sp = step(0.9, h) * smoothstep(0.2, 0.0, length(fract(g) - 0.5)) * depth;
	col += vec3(1.0, 0.95, 0.8) * sp * 0.3;
	alpha = max(alpha, sp * 0.6);
	return vec4(col, alpha);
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
	float alpha = 1.0;
	if (jungle_look == 1) {
		vec4 jw = jungle_water(p, foam);
		col = jw.rgb;
		alpha = jw.a;
		foam = 0.0;
	} else if (art_style == 4) {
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
	if (jungle_look == 1) {
		col = mix(col, fog_color.rgb * 0.8, fres * 0.12);
		fres = 0.0;
	}
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	// far away and at grazing angles water reads as a surface, not glass
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	alpha = mix(alpha, 1.0, max(smoothstep(30.0, 75.0, dist), grazing * 0.25));
	float falls_glow = 0.0;
	if (jungle_look == 1) {
		// waterfalls: the water speeds up, whitens and goes opaque over the last metres to the lip, down the face
		// and in the churned pool under it (clear water there showed the bed's step as a grey band)
		vec4 rel = vec4(flow - v_flat.z) - falls_d;
		vec4 a4 = smoothstep(vec4(-10.0), vec4(-0.5), rel) * step(rel, vec4(0.0)); // rushing to the lip
		vec4 p4 = step(vec4(0.0), rel) * (1.0 - smoothstep(vec4(FALL_LEN + 5.0), vec4(FALL_LEN + 16.0), rel)); // face + pool
		float appr = max(max(a4.x, a4.y), max(a4.z, a4.w));
		float pool = max(max(p4.x, p4.y), max(p4.z, p4.w));
		float rush = vnoise(vec2(v_flat.x * 1.7, (flow - v_flat.z) * 0.8 + TIME * 7.0));
		vec3 fast = mix(vec3(0.25, 0.7, 0.72), vec3(0.85, 0.97, 1.0), smoothstep(0.45, 0.8, rush) * appr);
		vec3 white = mix(vec3(0.7, 0.9, 0.92), vec3(0.97, 1.0, 1.0), smoothstep(0.25, 0.65, rush));
		col = mix(col, fast, appr * 0.6);
		col = mix(col, white, pool * 0.85);
		alpha = mix(alpha, 1.0, max(appr, pool));
		falls_glow = pool * (0.35 + 0.25 * rush); // white water stays bright: the face is in its own shade
	}
	ALPHA = alpha;
	ALBEDO = col * (1.0 - f);
	vec3 fc = fog_color.rgb;
	if (jungle_look == 1) {
		fc = haze_col(fc, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), sun_dir);
	}
	float self_lit = jungle_look == 1 ? 0.42 : 0.1; // clear water keeps its turquoise in the shade
	EMISSION = mix(col * (self_lit + falls_glow) + vec3(fres * 0.25), fc, f);
	ROUGHNESS = jungle_look == 1 ? 1.0 : mix(0.1, 0.6, foam);
	SPECULAR = jungle_look == 1 ? 0.0 : 0.65;
}
