shader_type canvas_item;
// Full-screen accessibility filter: brightness + colour-blind correction (daltonization).
// mode: 0 = none, 1 = protanopia, 2 = deuteranopia, 3 = tritanopia.
// The colour information a viewer cannot see is shifted into channels they can,
// so red/green (enemies vs allies, rarities) stay distinguishable.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int mode = 0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;

const mat3 RGB_TO_LMS = mat3(
	vec3(17.8824, 3.45565, 0.0299566),
	vec3(43.5161, 27.1554, 0.184309),
	vec3(4.11935, 3.86714, 1.46709));
const mat3 LMS_TO_RGB = mat3(
	vec3(0.0809444479, -0.0102485335, -0.000365296938),
	vec3(-0.130504409, 0.0540193266, -0.00412161469),
	vec3(0.116721066, -0.113614708, 0.693511405));

vec3 simulate(vec3 lms) {
	if (mode == 1) {
		return vec3(2.02344 * lms.y - 2.52581 * lms.z, lms.y, lms.z);
	} else if (mode == 2) {
		return vec3(lms.x, 0.494207 * lms.x + 1.24827 * lms.z, lms.z);
	}
	return vec3(lms.x, lms.y, -0.395913 * lms.x + 0.801109 * lms.y);
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * brightness;
	if (mode > 0) {
		vec3 sim = LMS_TO_RGB * simulate(RGB_TO_LMS * c);
		vec3 err = c - sim;
		vec3 shift = vec3(0.0, 0.7 * err.r + err.g, 0.7 * err.r + err.b);
		c = mix(c, clamp(c + shift, 0.0, 1.0), strength);
	}
	COLOR = vec4(c, 1.0);
}
