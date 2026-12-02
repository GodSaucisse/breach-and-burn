shader_type spatial;
// Billboard health bar. `fill` is set per instance (0..1).
render_mode unshaded, cull_disabled, depth_draw_never;

instance uniform float fill = 1.0;
uniform vec4 fill_color : source_color = vec4(1.0, 0.25, 0.15, 1.0);
uniform vec4 back_color : source_color = vec4(0.05, 0.05, 0.05, 0.75);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	bool border = UV.y < 0.12 || UV.y > 0.88 || UV.x < 0.015 || UV.x > 0.985;
	vec4 c = (UV.x < fill && !border) ? fill_color : back_color;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
