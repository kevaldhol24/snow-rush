// Painted tropical sky (the Synty look): deep blue overhead fading to a pale haze at the horizon, a warm glow round
// the sun, long wind-swept streaks of cloud and soft puffs low down.
shader_type sky;

uniform vec3 top_col : source_color = vec3(0.13, 0.42, 0.86);
uniform vec3 mid_col : source_color = vec3(0.38, 0.66, 0.94);
uniform vec3 horizon_col : source_color = vec3(0.8, 0.9, 0.94);
uniform vec3 sun_col : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 cloud_col : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.72, 0.8, 0.92);
uniform float clouds = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon_col, mid_col, smoothstep(0.0, 0.22, h));
	col = mix(col, top_col, smoothstep(0.2, 0.75, h));
	if (h < 0.0) {
		col = horizon_col;
	}
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	col += sun_col * (pow(s, 6.0) * 0.28 + pow(s, 60.0) * 0.35 + smoothstep(0.9993, 0.9996, s) * 1.2);
	if (h > 0.0 && clouds > 0.0) {
		vec2 uv = d.xz / (h + 0.12);
		float a = 0.5;
		uv = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * uv;
		uv.x += TIME * 0.004;
		// streaks: long thin bands with ragged ends
		float n1 = vnoise(uv * vec2(0.35, 4.2));
		float n2 = vnoise(uv * vec2(1.3, 9.0) + 7.0);
		float streak = smoothstep(0.6, 0.66, n1 * 0.75 + n2 * 0.35) * smoothstep(0.03, 0.18, h);
		// puffs near the horizon
		float p1 = vnoise(uv * 1.6) * 0.65 + vnoise(uv * 4.0) * 0.35;
		float puff = smoothstep(0.58, 0.64, p1) * (1.0 - smoothstep(0.08, 0.3, h)) * smoothstep(0.0, 0.03, h);
		float c = max(streak * 0.95, puff);
		vec3 cc = mix(cloud_shade, cloud_col, smoothstep(0.4, 0.9, n2 + s * 0.3));
		cc += sun_col * pow(s, 8.0) * 0.4;
		col = mix(col, cc, c * clouds);
	}
	COLOR = col;
}
