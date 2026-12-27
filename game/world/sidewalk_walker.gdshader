shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_prepass_alpha;

uniform float night = 0.0;
uniform float air_loss = 0.0;

varying float stride;
varying float side;
varying float style;
varying float phase;

void vertex() {
	mat3 camera = mat3(normalize(INV_VIEW_MATRIX[0].xyz), normalize(INV_VIEW_MATRIX[1].xyz),
		normalize(INV_VIEW_MATRIX[2].xyz));
	vec3 position = MODEL_MATRIX[3].xyz;
	float height = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(camera[0] * height, 0.0),
		vec4(camera[1] * height, 0.0), vec4(camera[2] * height, 0.0), vec4(position, 1.0));
	stride = INSTANCE_CUSTOM.b * 0.15;
	side = mix(-1.0, 1.0, INSTANCE_CUSTOM.r) * (INV_VIEW_MATRIX[0].x >= 0.0 ? 1.0 : -1.0);
	style = INSTANCE_CUSTOM.a;
	phase = INSTANCE_CUSTOM.g * TAU;
}

float capsule(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 segment = b - a;
	vec2 offset = p - a;
	float ratio = clamp(dot(offset, segment) / dot(segment, segment), 0.0, 1.0);
	return length(offset - ratio * segment) - radius;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * side, 1.0 - UV.y);
	float swing = sin(phase) * stride;
	float bob = abs(cos(phase)) * stride * 0.13;
	vec2 hip = vec2(-0.02, 0.42 + bob);
	vec2 shoulder = vec2(0.032, 0.73 + bob);
	vec2 head = vec2(0.065, 0.868 + bob);
	float thickness = mix(0.081, 0.105, style);
	float coat = length((p - vec2(0.005, 0.55 + bob)) * vec2(1.0, 0.57)) - thickness;
	float body = min(coat, capsule(p, shoulder, hip, 0.079));
	float neck = capsule(p, shoulder, head, 0.044);
	float skull = length((p - head) * vec2(1.0, 1.26)) - mix(0.087, 0.072, style);
	float nose = length((p - head - vec2(0.071, -0.013)) * vec2(1.0, 1.45)) - 0.023;
	float figure = min(min(body, neck), min(skull, nose));

	// Opposed arm swings, alternating knees, and feet that lift on the forward step.
	for (int leg = 0; leg < 2; leg++) {
		float offset = leg == 0 ? 1.0 : -1.0;
		float step = swing * offset;
		vec2 foot = vec2(step * 1.35 - 0.032, 0.044 + max(0.0, cos(phase) * offset) * stride * 0.21);
		vec2 knee = vec2(step * 0.70 + 0.02, 0.235);
		figure = min(figure, capsule(p, hip + vec2(offset * 0.035, 0.021), knee, 0.048));
		figure = min(figure, capsule(p, knee, foot, 0.036));
		figure = min(figure, capsule(p, foot, foot + vec2(0.066, -0.009), 0.031));
		vec2 elbow = vec2(-step * 0.47 - 0.018, 0.585 + bob);
		vec2 hand = vec2(-step + 0.035, 0.457 + bob + abs(step) * 0.26);
		figure = min(figure, capsule(p, shoulder - vec2(0.021, 0.048), elbow, 0.039));
		figure = min(figure, capsule(p, elbow, hand, 0.029));
	}
	if (style > 0.7) {
		float bag = length((p - vec2(-0.101, 0.597 + bob)) * vec2(1.0, 0.63)) - 0.065;
		figure = min(figure, bag);
	}

	float haze = 0.07 + 0.27 * smoothstep(13.0, 65.0, length(VERTEX)) + 0.16 * air_loss;
	vec3 air = mix(vec3(0.63, 0.70, 0.73), vec3(0.28, 0.34, 0.48), night);
	ALBEDO = mix(vec3(0.045, 0.053, 0.066), air, haze);
	ALPHA = 1.0 - smoothstep(-0.009, 0.009, figure);
}
