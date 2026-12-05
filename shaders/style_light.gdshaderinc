// Lighting per art style (global art_style): used from each lit shader's light().
global uniform int art_style;

vec3 style_diffuse(vec3 n, vec3 l, float att, vec3 lc) {
	float ndl = dot(n, l);
	float k;
	if (art_style == 1) {
		// toy: wrapped, soft, never black
		k = pow(clamp(ndl * 0.5 + 0.5, 0.0, 1.0), 1.6) * mix(0.55, 1.0, att);
	} else if (art_style == 4) {
		// cartoon: a soft two-tone ramp; the dark side is filled by the (lavender) ambient light
		float lit = smoothstep(-0.05, 0.3, ndl) * mix(0.25, 1.0, smoothstep(0.2, 0.8, att));
		k = 0.08 + lit * 0.85;
	} else if (art_style == 2) {
		// cel: three hard bands, shadows as a band
		float x = min(ndl, mix(-0.2, 1.0, att));
		k = x > 0.45 ? 1.0 : (x > 0.0 ? 0.62 : 0.32);
	} else {
		k = clamp(ndl, 0.0, 1.0) * att;
	}
	return lc * k / PI;
}

vec3 style_specular(vec3 n, vec3 l, vec3 v, vec3 lc, float att) {
	if (art_style == 1) {
		float s = pow(clamp(dot(n, normalize(l + v)), 0.0, 1.0), 40.0);
		return lc * s * 0.25 * att;
	} else if (art_style == 4) {
		// a broad glossy candy highlight with a crisp hot spot
		float h = clamp(dot(n, normalize(l + v)), 0.0, 1.0);
		float s = smoothstep(0.88, 0.94, h) * 0.22 + smoothstep(0.975, 0.985, h) * 0.45;
		return lc * s * mix(0.3, 1.0, att);
	} else if (art_style == 2) {
		float s = step(0.97, dot(n, normalize(l + v)));
		return lc * s * 0.35 * att;
	}
	return vec3(0.0);
}
