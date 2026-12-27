shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled;

uniform float night = 0.0;
varying float distance_fade;

void vertex() {
	// Keep the top anchored to the lamp and the base on the road from every azimuth.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - center;
	vec3 right = normalize(vec3(eye.z, 0.0, -eye.x) + vec3(0.0001, 0.0, 0.0));
	vec3 point = center + right * VERTEX.x * mix(0.14, 1.0, UV.y);
	point.y += VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.0);
	distance_fade = 1.0 - smoothstep(32.0, 65.0, length(eye));
}

void fragment() {
	float x = abs(2.0 * UV.x - 1.0);
	float edge = 1.0 - smoothstep(0.45, 1.0, x);
	float falloff = (1.0 - smoothstep(0.72, 1.0, UV.y)) * (1.0 - 0.68 * UV.y);
	ALBEDO = vec3(1.0, 0.79, 0.48);
	ALPHA = night * distance_fade * edge * falloff * (0.32 + 0.13 * (1.0 - x));
}
