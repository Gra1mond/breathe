shader_type spatial;
render_mode unshaded, fog_disabled, depth_prepass_alpha;

uniform float night;
uniform float air_loss;

void vertex() {
	// Keep the base on the pavement and compensate for foreshortening from above.
	vec3 up = normalize(mix(vec3(0.0,1.0,0.0), INV_VIEW_MATRIX[1].xyz, 0.73));
	vec3 forward = normalize(cross(INV_VIEW_MATRIX[0].xyz, up));
	vec3 right = normalize(cross(up, forward));
	float scale = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right*scale,0.0),
		vec4(up*scale,0.0), vec4(forward*scale,0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(right,up,forward);
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.4);
	float key = max(dot(normalize(NORMAL), normalize(vec3(-0.65,0.75,0.22))), 0.0);
	vec3 charcoal = vec3(0.11,0.13,0.15) * (1.0 - 0.52 * night) + vec3(0.085,0.093,0.11) * key;
	ALBEDO = charcoal + vec3(0.28,0.36,0.44) * edge * (0.3 + 0.52 * night);
	ALPHA = 0.82 - 0.05 * air_loss;
}
