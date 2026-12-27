shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;

void fragment() {
	vec2 p = UV*2.0-1.0;
	float root = 1.0 - smoothstep(0.0,0.38,length(p + vec2(0.10,-0.03)));
	float shade = 1.0 - smoothstep(0.1,1.0,length(p));
	ALBEDO = vec3(0.07,0.10,0.13);
	ALPHA = 0.30 * shade + 0.24 * root;
}
