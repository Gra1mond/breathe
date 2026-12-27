shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
uniform vec3 tint : source_color;

float cell(vec2 p) {
	return fract(sin(dot(p, vec2(33.9, 77.3))) * 4217.0);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(cell(i), cell(i + vec2(1,0)), f.x),
		mix(cell(i + vec2(0,1)), cell(i + vec2(1,1)), f.x), f.y);
}

void fragment() {
	vec2 drift = vec2(0.027, 0.013) * TIME;
	float density = cloud(UV * 11.0 + drift) * 0.68 + cloud(UV * 27.0 + drift.yx) * 0.32;
	ALBEDO = tint * (0.85 + density * 0.37);
	ALPHA = 0.20 + 0.38 * density * density + 0.22 * smoothstep(13.0, 31.0, length(VERTEX));
}
