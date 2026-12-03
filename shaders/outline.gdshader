// Ink outline (inverted hull) for the toy and cel art styles: the mesh pushed out along its normals,
// back faces only, in a darkened copy of its own colour. Curved with the world like everything else.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_front, fog_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"

uniform float width = 0.04;
uniform float tint = 0.2; // how much of the surface colour is kept (0 = black ink)
uniform bool curved = true;

varying vec3 v_col;

void vertex() {
	VERTEX += normalize(NORMAL) * width;
	if (curved) {
		VERTEX = bend(VERTEX);
	}
	v_col = COLOR.rgb;
}

void fragment() {
	float f = smoothstep(fog_start, fog_end, length(VERTEX));
	ALBEDO = mix(v_col * tint * vec3(0.55, 0.5, 0.65), fog_color.rgb, f);
}
