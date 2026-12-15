render_mode ambient_light_disabled;

uniform vec3 base_color : source_color = vec3(1.0);
uniform vec3 shadow_color : source_color = vec3(0.5);
uniform int levels : hint_range(2, 3) = 3;
uniform float low : hint_range(-1, 1) = 0.10;
uniform float high : hint_range(-1, 1) = 0.38;
uniform float ambient : hint_range(0, 1.5) = 1.0;
uniform float shadow_strength : hint_range(0, 1) = 1.0;
uniform float variation : hint_range(0, 0.15) = 0.0;
uniform float glint : hint_range(0, 0.2) = 0.0;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

vec3 pigment(vec3 tint) {
	float grain = sin(dot(local_pos, vec3(7.,4.,5.))) * sin(dot(local_pos, vec3(-6.,11.,3.)));
	return tint * (1.0 + variation * step(0.32, grain));
}

vec3 shade(vec3 tint) {
	return mix(tint, shadow_color, shadow_strength) * ambient;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float band = step(low, facing);
	if (levels == 3) {
		band *= mix(0.53, 1.0, step(high, facing));
	}
	float lit = band * step(0.48, ATTENUATION);
	// Godot multiplies LIGHT_COLOR by PI and diffuse by ALBEDO.
	vec3 delta = max(vec3(0.), ALBEDO - shade(ALBEDO));
	DIFFUSE_LIGHT += delta / max(ALBEDO, vec3(0.001)) * lit * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += glint * lit * step(0.96, dot(NORMAL, normalize(LIGHT + VIEW))) * LIGHT_COLOR / PI;
}
