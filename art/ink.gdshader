shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normals : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.188, 0.169, 0.149);
uniform float thickness : hint_range(1, 3, 1) = 1.0;
uniform float strength : hint_range(0, 1) = 0.96;
uniform float sensitivity : hint_range(0.25, 2) = 1.0;
uniform float quality = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Perspective, reverse Z. Opposing samples cancel the slope of a flat surface.
vec4 sample_at(vec2 uv) {
	return vec4(texture(normals, uv).xyz * 2.0 - 1.0, texture(depth_map, uv).r);
}

float edge(vec4 a, vec4 b, vec4 c) {
	float jump = (2.0*c.w - a.w - b.w) / max(c.w, 0.000001);
	float crease = max(1.0-dot(c.xyz,a.xyz), 1.0-dot(c.xyz,b.xyz));
	return max(smoothstep(0.012,0.038,jump*sensitivity),
		0.80*smoothstep(0.22,0.48,crease*sensitivity)*step(0.0,jump));
}

void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	vec4 c = sample_at(SCREEN_UV);
	float x = edge(sample_at(SCREEN_UV+vec2(px.x,0)),sample_at(SCREEN_UV-vec2(px.x,0)),c);
	float y = edge(sample_at(SCREEN_UV+vec2(0,px.y)),sample_at(SCREEN_UV-vec2(0,px.y)),c);
	float distance_m = 1.0 / max(0.00001, INV_PROJECTION_MATRIX[2].w*c.w + INV_PROJECTION_MATRIX[3].w);
	ALBEDO = ink;
	ALPHA = max(x,y)*strength*quality*(1.0-smoothstep(8.,45.,distance_m));
}
