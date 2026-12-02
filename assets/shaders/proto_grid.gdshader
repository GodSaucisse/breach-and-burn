shader_type spatial;
// Prototype world-space grid (1 m minor lines, 4 m major lines).

uniform vec3 albedo : source_color = vec3(0.6);
uniform float line_width = 0.025;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grid_line(vec2 uv, float size, float width) {
	vec2 g = abs(fract(uv / size - 0.5) - 0.5) * size;
	return 1.0 - smoothstep(0.0, width, min(g.x, g.y));
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.5 ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	float minor = grid_line(uv, 1.0, line_width);
	float major = grid_line(uv, 4.0, line_width * 1.6);
	float shade = 1.0 - 0.14 * minor - 0.22 * major;
	ALBEDO = albedo * shade;
	ROUGHNESS = 0.85;
}
