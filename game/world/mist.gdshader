shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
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
	// Fade in below the roofline without drawing a hard sheet across walls.
	float depth = texture(depth_map, SCREEN_UV).r;
	vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0, mix(CLIP_SPACE_FAR,1.0,depth), 1.0);
	float surface_y = (INV_VIEW_MATRIX * vec4(hit.xyz / max(hit.w, 0.00001), 1.0)).y;
	float thickness = 1.0 - smoothstep(-21.0, -11.5, surface_y);
	ALPHA = thickness * (0.17 + 0.45 * density * density + 0.21 * smoothstep(13.0, 31.0, length(VERTEX)));
}
