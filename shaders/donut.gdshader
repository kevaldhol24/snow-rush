// The donut raft: icing on top with a drippy edge, dough underneath (Fart Rafting's look).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/style_light.gdshaderinc"

uniform vec3 icing : source_color = vec3(1.0, 0.55, 0.72);
uniform vec3 dough : source_color = vec3(0.93, 0.68, 0.38);

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float ang = atan(v_local.z, v_local.x);
	// the drip line wanders round the ring
	float drip = 0.02 + 0.06 * sin(ang * 9.0) + 0.04 * sin(ang * 23.0 + 1.3);
	float top = smoothstep(drip - 0.02, drip + 0.02, v_local.y);
	vec3 col = mix(dough, icing, top);
	ALBEDO = col;
	ROUGHNESS = mix(0.75, 0.35, top);
	SPECULAR = mix(0.3, 0.6, top);
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.95, 0.85) * r * 0.2;
	if (art_style == 4) {
		ALBEDO = col * mix(0.8, 1.0, smoothstep(-0.6, 0.9, NORMAL.y));
		EMISSION = vec3(1.0, 0.88, 0.7) * pow(r, 0.8) * 0.15;
	}
}

void light() {
	DIFFUSE_LIGHT += style_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
	SPECULAR_LIGHT += style_specular(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION) * 0.8;
}
