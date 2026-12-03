// Far hills: flat silhouettes in the biome's hill colour, hazed towards the fog colour by band (vertex colour).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

global uniform vec4 fog_color : source_color;
uniform vec3 hill_col : source_color = vec3(0.45, 0.6, 0.55);

void fragment() {
	float k = COLOR.r; // 1 near band .. 0.64 far band
	ALBEDO = mix(fog_color.rgb, hill_col, smoothstep(0.55, 1.0, k) * 0.75);
}
