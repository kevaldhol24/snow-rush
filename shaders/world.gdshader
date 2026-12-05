// Shared shader for terrain + props: vertex-coloured, distance fog (Compatibility-safe), snow glitter, rim.
// Phase 2 replaces this with dedicated snow/prop shaders (see docs/ART_DIRECTION.md).
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, specular_schlick_ggx;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
#include "res://shaders/style_light.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = true;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength = 0.0;
uniform float sparkle = 0.0; // snow glitter
uniform bool terrain = false; // subtle large-scale snow tint variation
uniform bool curved = true; // Toot Run: follow the curved world

varying vec3 v_world;

void vertex() {
	v_world = VERTEX;
	if (curved) {
		VERTEX = bend(VERTEX);
	}
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(vec3(i, 0.0));
	float b = hash(vec3(i + vec2(1.0, 0.0), 0.0));
	float c = hash(vec3(i + vec2(0.0, 1.0), 0.0));
	float d = hash(vec3(i + vec2(1.0, 1.0), 0.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec3 col = albedo.rgb;
	if (use_vertex_color) {
		col *= COLOR.rgb;
	}
	if (terrain) {
		// soft wind-blown patches so the snow is not one flat colour
		float n = vnoise(UV * vec2(0.15, 0.1)) * 0.6 + vnoise(UV * vec2(0.6, 0.4)) * 0.4;
		col *= mix(vec3(0.80, 0.86, 0.98), vec3(1.0), smoothstep(0.2, 0.8, n));
		// faint wind/groomer streaks along the fall line (UV = lateral m, along-path m):
		// converging lines give the eye a perspective cue for the slope's direction and pitch
		float streak = vnoise(vec2(UV.x * 1.3, UV.y * 0.035)) * 0.65 + vnoise(vec2(UV.x * 3.1, UV.y * 0.08)) * 0.35;
		col *= mix(1.0, 0.93, smoothstep(0.55, 0.85, streak));
	}
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	vec3 em = emission * emission_energy;
	if (sparkle > 0.0) {
		vec3 cell = floor(v_world * 7.0);
		float s = step(0.992, hash(cell));
		float facing = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		em += vec3(s * sparkle * facing) * (1.0 - smoothstep(0.0, 45.0, dist));
	}
	if (rim_strength > 0.0) {
		float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		em += vec3(1.0) * r * rim_strength;
	}
	if (art_style == 4) {
		// richer colours, painterly light-to-dark from top to bottom, a warm rim
		float l = dot(col, vec3(0.3, 0.59, 0.11));
		col = clamp(mix(vec3(l), col, 1.3), 0.0, 1.0);
		col *= mix(0.78, 1.02, smoothstep(-0.6, 0.9, NORMAL.y));
		float mot = vnoise(v_world.xz * 0.9 + v_world.y * 0.7);
		col *= mix(0.94, 1.05, mot);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		em += vec3(1.0, 0.88, 0.7) * rim * 0.14 * (0.4 + 0.6 * smoothstep(-0.2, 0.6, NORMAL.y));
	} else if (art_style == 1) {
		col = mix(col, vec3(1.0), 0.12); // pastel
	} else if (art_style == 2) {
		float l = dot(col, vec3(0.3, 0.59, 0.11));
		col = clamp(mix(vec3(l), col, 1.25), 0.0, 1.0); // punchier
	}
	ALBEDO = col * (1.0 - f);
	EMISSION = mix(em, fog_color.rgb, f);
	ROUGHNESS = roughness;
	METALLIC = metallic;
	if (art_style == 4) {
		ROUGHNESS = min(roughness, 0.55);
	}
}

void light() {
	DIFFUSE_LIGHT += style_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
	SPECULAR_LIGHT += style_specular(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION) * (art_style == 4 ? 0.7 : (1.0 - roughness));
}
