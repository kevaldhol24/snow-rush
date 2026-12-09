// Spray rising from the foot of a waterfall: soft white puffs that face the camera, drift up and breathe.
// Alpha-blended, no depth write; fades out close to the camera so you ride through it, not into a wall.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/river_world.gdshaderinc"

uniform float strength = 0.9;

varying float v_fade;
varying float v_seed;

void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	v_seed = fract(c.x * 0.37 + c.z * 0.11);
	// slow rise and swell, looping
	float ph = fract(TIME * 0.18 + v_seed);
	c.y += ph * s * 0.6;
	s *= 0.8 + ph * 0.5;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 wp = c + right * (UV.x - 0.5) * s + up * (0.5 - UV.y) * s;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float dc = length(c - cam);
	v_fade = smoothstep(3.0, 14.0, dc) * (1.0 - smoothstep(70.0, 110.0, dc)) * sin(ph * 3.14159);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(bend(wp), 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = dot(p, p);
	float puff = exp(-r * 2.6);
	ALBEDO = vec3(0.95, 0.98, 1.0);
	ALPHA = puff * v_fade * strength;
}
