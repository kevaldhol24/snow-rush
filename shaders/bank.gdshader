// River banks: grassy meadow with dirt patches and a rocky edge down to the water. Scrolls with `flow`.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert, cull_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;

uniform float flow = 0.0;
uniform float water_edge = 6.5;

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
}

void fragment() {
	vec2 p = vec2(v_world.x, v_world.z - flow);
	float n = vnoise(p * 0.25) * 0.6 + vnoise(p * 0.9) * 0.4;
	vec3 grass = mix(vec3(0.30, 0.58, 0.22), vec3(0.50, 0.76, 0.30), n);
	float dirt = smoothstep(0.72, 0.85, vnoise(p * 0.12 + 7.0));
	grass = mix(grass, vec3(0.55, 0.45, 0.30), dirt * 0.7);
	float ax = abs(v_world.x);
	float rocky = 1.0 - smoothstep(water_edge + 0.2, water_edge + 1.4 + n * 0.8, ax);
	vec3 stone = mix(vec3(0.45, 0.43, 0.41), vec3(0.62, 0.6, 0.57), vnoise(p * 1.6));
	vec3 col = mix(grass, stone, rocky);
	float dist = length(VERTEX);
	float f = smoothstep(fog_start, fog_end, dist);
	ALBEDO = col * (1.0 - f);
	EMISSION = fog_color.rgb * f;
	ROUGHNESS = 0.95;
}
