shader_type spatial;
// Shared stylized "hand-painted" surface used by every level asset.
// pattern: 0 painted (props), 1 brick, 2 plaster, 3 asphalt, 4 cobblestone, 5 concrete.
// Color variation comes from world-space noise; light is softly banded for a painted look.

uniform vec3 albedo : source_color = vec3(0.7);
uniform bool use_vertex_color = false;
uniform int pattern = 0;
uniform float pattern_scale = 1.0;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float variation = 0.12;
uniform float dirt = 0.25;
uniform float roughness_value = 0.85;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 surface_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.y > 0.6 ? p.xz : (a.x > a.z ? p.zy : p.xy);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Distance to the closest cell border (voronoi) for cobblestones.
float cell_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash2(i + g), hash2(i + g + 17.0)) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 uv = surface_uv(world_pos, world_normal) * pattern_scale;
	float n1 = texture(noise_tex, uv * 0.08).r;
	float n2 = texture(noise_tex, uv * 0.6).r;
	vec3 base = use_vertex_color ? albedo * COLOR.rgb : albedo;
	vec3 col = base * (1.0 + (n1 - 0.5) * 2.0 * variation + (n2 - 0.5) * variation * 0.6);
	if (pattern == 1) {
		// Bricks 0.5 x 0.25 m, offset rows, darker mortar
		vec2 b = uv / vec2(0.5, 0.25);
		b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
		vec2 f = fract(b);
		float mortar = step(f.x, 0.04) + step(f.y, 0.08);
		float tone = hash2(floor(b));
		col *= mix(0.85 + tone * 0.25, 0.6, clamp(mortar, 0.0, 1.0));
	} else if (pattern == 2) {
		// Plaster: soft blotches + exposed bricks where it chipped
		float chip = smoothstep(0.7, 0.73, texture(noise_tex, uv * 0.15 + 3.7).r) * 0.8;
		col = mix(col, albedo * vec3(0.75, 0.5, 0.38), chip);
	} else if (pattern == 3) {
		// Asphalt: grain + painted road lines along X
		col *= 0.9 + n2 * 0.2;
		float line_mark = step(abs(fract(world_pos.x * 0.1) - 0.5), 0.012) * step(0.5, fract(world_pos.z * 0.25));
		col = mix(col, vec3(0.85, 0.75, 0.45), line_mark * 0.7);
	} else if (pattern == 4) {
		float e = cell_edge(uv * 3.0);
		col *= mix(0.72, 1.0, smoothstep(0.02, 0.08, e)) * (0.93 + hash2(floor(uv * 3.0)) * 0.14);
	} else if (pattern == 5) {
		// Concrete panels 2 m
		vec2 f = fract(uv * 0.5);
		float seam = step(f.x, 0.01) + step(f.y, 0.01);
		col *= 1.0 - clamp(seam, 0.0, 1.0) * 0.25;
	}
	// Dirt / dust toward the ground
	float ground = 1.0 - smoothstep(0.0, 1.4, world_pos.y - floor(world_pos.y / 100.0) * 100.0);
	col = mix(col, col * vec3(0.72, 0.62, 0.5), ground * dirt * (abs(world_normal.y) < 0.5 ? 1.0 : 0.0));
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	SPECULAR = 0.2;
}

void light() {
	// Softly banded diffuse (painted look) + warm wrap.
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.25) / 1.25, 0.0, 1.0);
	float banded = smoothstep(0.0, 0.08, wrap) * 0.35 + smoothstep(0.35, 0.5, wrap) * 0.4 + smoothstep(0.75, 0.9, wrap) * 0.25;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * banded / PI * 1.25;
}
