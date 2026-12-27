shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled;

uniform vec3 tint : source_color = vec3(0.83, 0.91, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = dot(p, p);
	float halo = max(0.0, 1.0 - radius);
	ALBEDO = tint;
	ALPHA = 0.18 * halo * halo + 0.47 * (1.0 - smoothstep(0.0, 0.16, radius));
}
