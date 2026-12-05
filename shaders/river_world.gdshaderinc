// Toot Run's world frame, shared by every world shader.
// - Curved world: past CURVE_START metres ahead of the camera the world drops away (and drifts sideways),
//   so the horizon rolls over like Subway Surfers'. Visual only: gameplay stays flat.
// - Waterfalls: the river's level steps down falls_h at each falls (absolute distance in falls_d). Water and
//   banks are stepped per vertex here; props get the same offset on the CPU (River.level_at).
// Every value is a global shader parameter set by Game each frame.

global uniform float flow;        // metres travelled; a world point at z is at river distance d = flow - z
global uniform float curve_down;  // drop per m² past CURVE_START
global uniform float curve_side;  // sideways drift per m² (sign = bend direction)
global uniform vec4 falls_d;      // absolute distances of the 4 nearest falls (1e9 = none)
global uniform float falls_h;     // height of one falls
global uniform float level_base;  // level before falls_d.x, minus the render reference

const float CURVE_START = 14.0;
const float FALL_LEN = 2.5;       // metres the water takes to go over a lip

float level_at(float d) {
	vec4 t = clamp((vec4(d) - falls_d) / FALL_LEN, 0.0, 1.0);
	// a lip that rolls over (ease in), not a straight ramp
	t = t * t * (3.0 - 2.0 * t);
	return level_base - falls_h * (t.x + t.y + t.z + t.w);
}

vec3 bend(vec3 w) {
	float a = max(0.0, -w.z - CURVE_START);
	w.y -= curve_down * a * a;
	w.x += curve_side * a * a;
	return w;
}

// Sunlit haze: the fog glows warm towards the sun (fake in-scattering). vdir: world view direction.
vec3 haze_col(vec3 fogc, vec3 vdir, vec3 sdir) {
	float s = max(dot(vdir, sdir), 0.0);
	return fogc + vec3(1.0, 0.82, 0.5) * (pow(s, 4.0) * 0.35 + pow(s, 24.0) * 0.4);
}
