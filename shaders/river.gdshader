// Toot Run river: turquoise water flowing towards the camera, foam streaks, white water at the banks.
// `flow` = metres travelled (Game.dist); the plane itself stays put round the player.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, specular_schlick_ggx;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;

uniform float flow = 0.0;
uniform float half_width = 6.5;

varying vec3 v_world;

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
	v_world = VERTEX;
	// gentle swell
	float z = VERTEX.z - flow;
	VERTEX.y += sin(z * 0.35 + VERTEX.x * 0.6 + TIME * 1.3) * 0.05 + sin(z * 0.9 - TIME * 2.0) * 0.025;
}

void fragment() {
	vec2 p = vec2(v_world.x, v_world.z - flow);
	float n = vnoise(p * vec2(0.6, 0.12)) * 0.6 + vnoise(p * vec2(1.7, 0.4) + TIME * 0.2) * 0.4;
	vec3 deep = vec3(0.04, 0.42, 0.58);
	vec3 shallow = vec3(0.16, 0.72, 0.78);
	vec3 col = mix(deep, shallow, smoothstep(0.25, 0.85, n));
	// foam streaks stretched along the flow
	float streak = vnoise(p * vec2(2.2, 0.18));
	float foam = smoothstep(0.78, 0.92, streak) * 0.75;
	// white water at the banks
	float edge = smoothstep(half_width - 1.6, half_width - 0.2, abs(v_world.x));
	float churn = vnoise(p * vec2(2.5, 1.2) + vec2(0.0, TIME * 1.5));
	foam = max(foam, edge * smoothstep(0.25, 0.7, churn));
	col = mix(col, vec3(0.93, 0.98, 1.0), foam);
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	ALBEDO = col * (1.0 - f);
	EMISSION = mix(col * 0.08, fog_color.rgb, f);
	ROUGHNESS = mix(0.12, 0.6, foam);
	SPECULAR = 0.6;
}
