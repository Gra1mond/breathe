shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_prepass_alpha;

uniform float night = 0.0;
uniform float air_loss = 0.0;

void vertex() {
	mat3 camera = mat3(normalize(INV_VIEW_MATRIX[0].xyz), normalize(INV_VIEW_MATRIX[1].xyz),
		normalize(INV_VIEW_MATRIX[2].xyz));
	vec3 position = MODEL_MATRIX[3].xyz;
	float height = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(camera[0] * height, 0.0),
		vec4(camera[1] * height, 0.0), vec4(camera[2] * height, 0.0), vec4(position, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	// One solid cutout: a large round head over a flat-bottomed trapezoid.
	p.x *= 1.03 / 1.75;
	float head = length(p - vec2(0.0,0.736)) - 0.232;
	float torso = max(abs(p.x) - (0.25 - 0.157 * p.y), abs(p.y-0.34)-0.30);
	float aa = max(fwidth(p.x),0.008) * 0.63;
	float silhouette = min(head,torso);
	ALBEDO = vec3(0.007,0.009,0.012);
	ALPHA = (1.0 - smoothstep(-aa,aa,silhouette)) * (0.92 + night * 0.08 - air_loss * 0.12);
}
