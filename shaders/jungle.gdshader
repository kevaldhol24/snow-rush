// Synty POLYGON Tropical Jungle models, mobile cut: one texture lookup per pixel (two at most), no normal maps.
// mode 0: the pack's colour atlas (props, ruins, wrecks, bridge).
// mode 1: foliage: vertex colour blue > 0.5 = leaf (cut-out leaf texture), else trunk (bark). Red = wind weight.
// mode 2: cut-out leaves only (grass, leaf clumps, tree cards).
// mode 3: rock: the rock texture projected along the face's main axis (Synty's triplanar, one sample), with moss on
//         faces looking up.
// mode 4: the hero (raft, vertex-colour animals): vertex colour, wrapped light.
// mode 5: a textured hero (the Meshy pig): its own texture, wrapped light.
// Curved with the world, fogged, lit by the art style's light.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled;

global uniform vec4 fog_color : source_color;
global uniform float fog_start;
global uniform float fog_end;
#include "res://shaders/river_world.gdshaderinc"
#include "res://shaders/style_light.gdshaderinc"
global uniform int jungle_look;
global uniform vec3 sun_dir;

uniform int mode = 0;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;      // atlas / leaf / rock
uniform sampler2D trunk_tex : source_color, filter_linear_mipmap, repeat_enable; // bark (mode 1)
uniform vec4 tint : source_color = vec4(1.0);       // leaves / atlas / rock
uniform vec4 trunk_tint : source_color = vec4(1.0);
uniform vec4 moss : source_color = vec4(0.22, 0.42, 0.12, 1.0);
uniform float moss_amount = 0.0;
uniform float rock_scale = 0.22; // texture repeats per metre
uniform float sway = 0.0;        // metres of wind at full weight
uniform float brightness = 1.0;
uniform float translucency = 0.5; // light through leaves lit from behind
uniform float saturation = 1.1;
// the hero and the obstacles: a studio key light fixed to the camera (up and to the left), so their form always
// reads whatever the sun is doing (the sun is mostly behind the camera: flat front light), plus a cool rim.
// 0 = off (scenery); the hero uses 1, obstacles a little less (LowPolyStyle, ObstacleKit)
uniform vec3 hero_key = vec3(-0.55, 0.65, 0.5);
uniform float hero_shade = 0.0;

varying vec3 v_world;
varying vec3 v_n;
varying float v_leaf;
varying vec3 v_col;

void vertex() {
	v_leaf = mode == 2 ? 1.0 : (mode == 1 ? step(0.5, COLOR.b) : 0.0);
	if (sway > 0.0 && mode != 0 && mode != 3) {
		float w = mode == 2 ? clamp(1.0 - UV.y, 0.0, 1.0) : COLOR.r;
		float t = TIME * 1.7 + VERTEX.x * 0.31 + VERTEX.z * 0.17;
		VERTEX.x += sin(t) * sway * w;
		VERTEX.z += cos(t * 0.83) * sway * w * 0.6;
		VERTEX.y += sin(t * 1.3) * sway * w * 0.25;
	}
	v_world = VERTEX;
	v_col = COLOR.rgb;
	v_n = NORMAL;
	VERTEX = bend(VERTEX);
}

void fragment() {
	vec4 c;
	if (mode == 4) {
		c = vec4(v_col, 1.0) * tint;
	} else if (mode == 3) {
		vec3 an = abs(v_n);
		vec2 p = an.y > max(an.x, an.z) ? v_world.xz : (an.x > an.z ? v_world.zy : v_world.xy);
		c = texture(tex, p * rock_scale) * tint;
		float up = smoothstep(0.55, 0.85, v_n.y);
		c.rgb = mix(c.rgb, moss.rgb * (0.8 + c.rgb * 0.5), up * moss_amount);
	} else if (mode == 1 && v_leaf < 0.5) {
		c = texture(trunk_tex, UV) * trunk_tint;
	} else {
		c = texture(tex, UV) * tint;
	}
	if (v_leaf > 0.5 && c.a < 0.45) {
		discard;
	}
	vec3 col = c.rgb * brightness;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = clamp(mix(vec3(l), col, saturation), 0.0, 1.0);
	if (hero_shade > 0.0) {
		float k = dot(NORMAL, normalize(hero_key));
		float shade = mix(0.5, 1.15, smoothstep(-0.5, 0.75, k));
		col *= mix(1.0, shade, hero_shade);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		col += vec3(0.25, 0.3, 0.35) * rim * 0.35 * hero_shade;
	}
	float f = smoothstep(fog_start, fog_end, length(VERTEX));
	ALBEDO = col * (1.0 - f);
	vec3 fc = fog_color.rgb;
	if (jungle_look == 1) {
		fc = haze_col(fc, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), sun_dir);
	}
	EMISSION = fc * f;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	if (v_leaf > 0.5 && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	if (jungle_look == 1) {
		// soft wrapped key light; shadows keep a little light so the shade reads as cool, not black
		float ndl = dot(NORMAL, LIGHT);
		float lit = smoothstep(-0.2, 0.6, ndl) * mix(0.12, 1.0, ATTENUATION);
		if (mode == 4 || mode == 5) {
			// the hero (raft and animal): wrapped light, so its shaded side still reads against the river
			lit = mix(0.55, 1.0, clamp(ndl * 0.5 + 0.5, 0.0, 1.0)) * mix(0.3, 1.0, ATTENUATION); // the rider's shadow on the deck shows
		}
		DIFFUSE_LIGHT += LIGHT_COLOR * lit / PI;
		if (v_leaf > 0.5) {
			// warm light through the leaves
			DIFFUSE_LIGHT += LIGHT_COLOR * vec3(1.0, 0.92, 0.45) * mix(0.35, 1.0, ATTENUATION) * translucency * clamp(-ndl, 0.0, 1.0);
		}
	} else {
	DIFFUSE_LIGHT += style_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
	if (v_leaf > 0.5) {
		// light through the leaves: their dark side isn't black
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.12 * clamp(-dot(NORMAL, LIGHT), 0.0, 1.0);
	}
	}
}
