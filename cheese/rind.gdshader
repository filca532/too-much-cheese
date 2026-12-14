shader_type spatial;
uniform float glow = 0.0;
varying vec3 pos;
varying vec3 axis;
void vertex(){
	pos = VERTEX;
	axis = abs(NORMAL);
}
void fragment(){
	vec2 uv = (axis.x > 0.5 ? pos.zy : (axis.y > 0.5 ? pos.xz : pos.xy)) * 2.6;
	vec2 tile = floor(uv);
	float r = fract(sin(dot(tile, vec2(41.3,17.7))) * 1386.7);
	vec2 local = fract(uv) - vec2(0.28 + r*0.44, 0.28 + fract(r*17.0)*0.44);
	float d = length(local) - 0.055 - 0.17*r;
	float hole = 1.0 - smoothstep(-0.006,0.006,d);
	vec3 gold = mix(vec3(1.0,0.48,0.022),vec3(1.0,0.72,0.08),clamp(pos.y*0.55,0.0,1.0));
	ALBEDO = mix(gold,vec3(0.81,0.29,0.012) + local.y*0.42,hole);
	EMISSION = vec3(1.0,0.7,0.2)*glow;
	ROUGHNESS = 0.83;
}
