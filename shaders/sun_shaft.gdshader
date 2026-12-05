// Fake light shafts: a long soft beam leaning towards the sun, turned to face the camera round its own axis.
// Additive, no depth write; fades near the camera and far away so it never covers the screen.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec3 sun_dir;
global uniform vec4 fog_color : source_color;
#include "res://shaders/river_world.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.6);
uniform float strength = 0.16;

varying float v_fade;
varying float v_seed;

void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float w = length(MODEL_MATRIX[0].xyz);
	float len = length(MODEL_MATRIX[1].xyz);
	vec3 axis = normalize(sun_dir);
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 side = normalize(cross(axis, c - cam));
	vec3 wp = c + axis * (0.5 - UV.y) * len + side * (UV.x - 0.5) * w;
	v_seed = fract(c.x * 0.137 + c.z * 0.071);
	float dc = length(wp - cam);
	v_fade = smoothstep(6.0, 18.0, dc) * (1.0 - smoothstep(70.0, 110.0, dc));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(bend(wp), 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float beam = smoothstep(0.0, 0.7, across);
	float along = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	float stripes = 0.6 + 0.4 * sin(UV.x * 23.0 + v_seed * 40.0 + TIME * 0.3);
	float a = beam * along * stripes * v_fade * strength * (0.8 + 0.2 * sin(TIME * 0.5 + v_seed * 6.28));
	ALBEDO = tint * a;
}
