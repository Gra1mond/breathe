shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_back;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float night = 0.0;
varying flat vec3 origin;
varying vec3 world_point;

void vertex() {
	origin = MODEL_MATRIX[3].xyz;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The proxy depth test clips the front surface against opaque geometry.
	float strength = night * (1.0 - smoothstep(32.0, 68.0, distance(CAMERA_POSITION_WORLD, origin)));
	if (strength < 0.002) discard;
	vec3 ray = normalize(world_point - CAMERA_POSITION_WORLD);
	vec3 start = world_point - origin;
	float path = (start.y + 1.83) / max(-ray.y, 0.001);
	float raw = texture(scene_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, raw));
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float available = length(view.xyz / max(view.w, 0.00001)) - length(VERTEX);
	float step_length = clamp(min(path,available), 0.0, 5.0) / 10.0;
	float light = 0.0;
	for (int i = 0; i < 10; i++) {
		vec3 sample_at = start + ray * (float(i) + 0.5) * step_length;
		float h = clamp((1.83 - sample_at.y) / 3.66, 0.0, 1.0);
		float radius = mix(0.21, 1.65, h);
		float distance_sq = dot(sample_at.xz, sample_at.xz) / (radius * radius);
		float density = 1.0 - smoothstep(0.12, 0.96, distance_sq);
		light += density * (1.0 - h * 0.81) * step_length;
	}
	ALBEDO = vec3(1.0, 0.73, 0.39);
	ALPHA = strength * (1.0 - exp(-0.47 * light));
}
