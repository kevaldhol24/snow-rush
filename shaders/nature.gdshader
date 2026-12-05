// Stylized nature models (Quaternius Ultimate Stylized Nature): painted texture x tint, cut-out leaves that
// sway in the wind, curved with the world, fogged, lit by the art style's light.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
#include "res://shaders/style_light.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool cutout = false;
uniform float sway = 0.0; // metres of wind sway at 10 m up (leaves)
uniform float brightness = 1.0;

void vertex() {
	float h = max(0.0, VERTEX.y - NODE_POSITION_WORLD.y);
	if (sway > 0.0) {
		float t = TIME * 1.6 + NODE_POSITION_WORLD.x * 0.37 + NODE_POSITION_WORLD.z * 0.21;
		VERTEX.x += sin(t) * sway * h * 0.1;
		VERTEX.z += cos(t * 0.8) * sway * h * 0.05;
	}
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec4 c = texture(tex, UV) * tint;
	if (cutout && c.a < 0.5) {
		discard;
	}
	vec3 col = c.rgb * brightness;
	if (art_style == 4) {
		float l = dot(col, vec3(0.3, 0.59, 0.11));
		col = clamp(mix(vec3(l), col, 1.15), 0.0, 1.0);
	}
	float f = smoothstep(fog_start, fog_end, length(VERTEX));
	ALBEDO = col * (1.0 - f);
	EMISSION = fog_color.rgb * f;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	// leaves: light comes through a little, so the back side isn't dark
	if (cutout && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	DIFFUSE_LIGHT += style_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
