shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;

uniform sampler2D portrait : filter_linear_mipmap, repeat_disable;
uniform vec2 aim = vec2(-1.0);

void fragment() {
	if (textureLod(portrait, aim, 0.0).a < 0.42) {
		discard;
	}
	vec2 dx = dFdx(UV) * 2.5;
	vec2 dy = dFdy(UV) * 2.5;
	float coverage = 0.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.78539816;
		vec2 offset = dx * cos(angle) + dy * sin(angle);
		coverage = max(coverage, texture(portrait, UV + offset).a);
	}
	ALBEDO = vec3(0.573, 0.965, 0.898);
	ALPHA = smoothstep(0.1, 0.85, coverage) * (1.0 - step(0.42, texture(portrait, UV).a));
}
