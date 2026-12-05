// Soft light beams through canopy gaps: a long, wide, static glow leaning towards the sun, turned to face the
// camera round its own axis. Only shows when you look towards the sun (that's when real shafts show), fades near
// the camera and with distance. Additive, no depth write.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec3 sun_dir;
#include "res://shaders/river_world.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.55);
uniform float strength = 0.1;

varying float v_fade;

void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float w = length(MODEL_MATRIX[0].xyz);
	float len = length(MODEL_MATRIX[1].xyz);
	vec3 axis = normalize(sun_dir);
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 side = normalize(cross(axis, c - cam));
	vec3 wp = c + axis * (0.5 - UV.y) * len + side * (UV.x - 0.5) * w;
	float dc = length(c - cam);
	float toward = max(dot(normalize(c - cam), sun_dir), 0.0);
	v_fade = smoothstep(8.0, 22.0, dc) * (1.0 - smoothstep(60.0, 100.0, dc)) * (0.25 + 0.75 * toward * toward);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(bend(wp), 1.0);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float beam = exp(-x * x * 3.5);
	float along = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.7, 1.0, UV.y));
	ALBEDO = tint * beam * along * v_fade * strength;
}
