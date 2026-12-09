// River banks: meadow / sand with patches and a rocky edge down to the water. Stepped at falls, curved.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, cull_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
global uniform int art_style;
global uniform int jungle_look;
global uniform vec3 sun_dir;
uniform float canopy_shade = 1.0; // per zone: 0 in open ground (cove sand, gorge)
uniform sampler2D ground_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;

uniform float water_edge = 6.5;
uniform vec3 grass_a : source_color = vec3(0.30, 0.58, 0.22);
uniform vec3 grass_b : source_color = vec3(0.50, 0.76, 0.30);
uniform vec3 dirt : source_color = vec3(0.55, 0.45, 0.30);
uniform vec3 stone_a : source_color = vec3(0.45, 0.43, 0.41);
uniform vec3 stone_b : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 grass_a2 : source_color = vec3(0.30, 0.58, 0.22);
uniform vec3 grass_b2 : source_color = vec3(0.50, 0.76, 0.30);
uniform vec3 dirt2 : source_color = vec3(0.55, 0.45, 0.30);
uniform vec3 stone_a2 : source_color = vec3(0.45, 0.43, 0.41);
uniform vec3 stone_b2 : source_color = vec3(0.62, 0.60, 0.57);
uniform float pal_d = 1e9;

varying vec3 v_flat;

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
	if (art_style == 3) {
		VERTEX.y = floor(VERTEX.y / 0.5 + 0.5) * 0.5; // terraces
	}
	VERTEX.y += level_at(flow - VERTEX.z);
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec2 p = vec2(v_flat.x, v_flat.z - flow);
	if (art_style == 3) {
		p = floor(p * 1.0);
	}
	float k = smoothstep(pal_d + 1.0, pal_d + 4.0, flow - v_flat.z);
	float n = vnoise(p * 0.25) * 0.6 + vnoise(p * 0.9) * 0.4;
	vec3 grass = mix(mix(grass_a, grass_a2, k), mix(grass_b, grass_b2, k), n);
	float patch = smoothstep(0.72, 0.85, vnoise(p * 0.12 + 7.0));
	grass = mix(grass, mix(dirt, dirt2, k), patch * 0.7);
	float ax = abs(v_flat.x);
	float rocky = 1.0 - smoothstep(water_edge + 0.2, water_edge + 1.4 + n * 0.8, ax);
	vec3 stone = mix(mix(stone_a, stone_a2, k), mix(stone_b, stone_b2, k), vnoise(p * 1.6));
	vec3 col = mix(grass, stone, rocky);
	if (jungle_look == 1) {
		// the pack's ground: grass with its texture's detail, a band of damp sand and sandstone down to the water
		vec3 gt = texture(ground_tex, p * 0.16).rgb;
		float gl = dot(gt, vec3(0.33));
		vec3 g2 = mix(mix(grass_a, grass_a2, k), mix(grass_b, grass_b2, k), smoothstep(0.3, 0.7, n)) * clamp(gl / 0.35, 0.65, 1.45);
		g2 = mix(g2, mix(dirt, dirt2, k) * (0.8 + gl), patch * 0.8);
		float sand = 1.0 - smoothstep(water_edge + 0.8, water_edge + 2.6 + n * 1.5, ax);
		vec3 sandc = mix(vec3(0.5, 0.41, 0.28), vec3(0.6, 0.5, 0.35), vnoise(p * 0.7));
		sandc *= mix(0.72, 1.0, smoothstep(water_edge, water_edge + 0.9, ax)); // damp at the water
		vec3 rt = texture(rock_tex, p * 0.2).rgb;
		vec3 rock = rt * vec3(1.05, 0.95, 0.82);
		col = mix(g2, sandc, sand);
		col = mix(col, rock, rocky * smoothstep(0.35, 0.6, vnoise(p * 0.45)));
		// forest shade (D-031): the canopy's dappled shadow on the ground, deeper away from the open water, with
		// a slow stir of leaves. Faked here: a shadow map that far out would cost a frame budget we don't have.
		float leaves = vnoise(p * 0.18 + vec2(TIME * 0.03, 0.0)) * 0.6 + vnoise(p * 0.55 - vec2(0.0, TIME * 0.05)) * 0.4;
		float under = smoothstep(water_edge + 0.5, water_edge + 4.0, ax) * canopy_shade;
		col *= 1.0 - under * smoothstep(0.35, 0.6, leaves) * 0.55;
	} else if (art_style == 4) {
		// painted grass: soft blobs of a lighter tone, a darker band near the water's edge
		float blob = smoothstep(0.5, 0.56, vnoise(p * 0.35));
		col = mix(col, col * 1.18, blob * (1.0 - rocky));
		float l = dot(col, vec3(0.3, 0.59, 0.11));
		col = clamp(mix(vec3(l), col, 1.3) * 1.05, 0.0, 1.0);
		col *= mix(0.6, 1.0, smoothstep(water_edge - 0.3, water_edge + 0.5, ax));
	}
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	ALBEDO = col * (1.0 - f);
	vec3 fc = fog_color.rgb;
	if (jungle_look == 1) {
		fc = haze_col(fc, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), sun_dir);
	}
	EMISSION = fc * f;
	ROUGHNESS = 0.95;
}
