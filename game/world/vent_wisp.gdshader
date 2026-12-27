shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.91, 0.97, 0.96, 1.0);

void vertex() {
	// Keep the narrow trails readable from either side of the vent.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float height = 1.0 - UV.y;
	float phase = TIME * 1.05 - height * 4.0 + MODEL_MATRIX[3].x * 0.28;
	float wind = 0.06 * sin(TIME * 0.85 + MODEL_MATRIX[3].x);
	float lean = height * (0.22 + wind);
	float ripple = sin(phase * 2.6) * height * 0.045;
	float filament = UV.x - (0.31 + lean + ripple);
	float second = UV.x - (0.53 + lean + ripple * 0.72);
	float width = mix(0.013, 0.082, height);
	float strands = exp(-pow(filament / width, 2.0))
		+ 0.57 * exp(-pow(second / width, 2.0));
	float pulse = 0.52 + 0.48 * sin(phase);
	ALBEDO = tint.rgb;
	ALPHA = strands * pulse * smoothstep(0.0, 0.14, height)
		* (1.0 - smoothstep(0.35, 0.98, height)) * 0.20;
}
