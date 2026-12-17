shader_type spatial;
#include "res://art/cel.gdshaderinc"

uniform vec3 extent;
uniform vec3 interior : source_color = vec3(1.0, 0.83, 0.39);
uniform float rind_depth : hint_range(0.01, 0.2) = 0.055;
uniform vec3 ink : source_color = vec3(0.188, 0.169, 0.149);
uniform float lip_strength : hint_range(0,1) = 0.85;
uniform float quality = 1.0;
uniform vec3 contact;
uniform float impulse = 0.0;
uniform float glow = 0.0;

void fragment() {
	vec3 edge = min(local_pos, extent - local_pos);
	float depth = min(edge.x, min(edge.y, edge.z));
	float pulp = smoothstep(rind_depth * 0.6, rind_depth, depth);
	ALBEDO = pigment(mix(base_color, interior, pulp));
	EMISSION = shade(ALBEDO) * (1.0 - 0.18 * pulp) + base_color * (glow * 0.44 + impulse * (1.0-smoothstep(0.0,0.22,distance(local_pos,contact))));
	// A contour just inside the rind follows even very smooth excavations.
	float middle = max(min(edge.x,edge.y),min(max(edge.x,edge.y),edge.z));
	float pixel = max(fwidth(depth),0.00001);
	float line = 1.0-smoothstep(0.3,1.15,abs(depth-0.024)/pixel);
	line *= smoothstep(0.04,0.12,middle)*lip_strength*quality;
	ALBEDO = mix(ALBEDO,ink,line);
	EMISSION = mix(EMISSION,ink,line);
	ROUGHNESS = 1.0;
}
