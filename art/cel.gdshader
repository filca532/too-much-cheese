shader_type spatial;
#include "res://art/cel.gdshaderinc"

void fragment() {
	ALBEDO = pigment(base_color);
	EMISSION = shade(ALBEDO);
	ROUGHNESS = 1.0;
}
