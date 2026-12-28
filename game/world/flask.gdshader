shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform float level = 0.0;
uniform float surge = 0.0;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float h = local.y + 0.5;
	vec2 uv = vec2(UV.x * 2.0, h);
	float grain = texture(frost, uv * 3.0).r;
	float cloud = texture(frost, uv + vec2(TIME * 0.039, -TIME * 0.061)).r;
	float swirl = texture(frost, uv * 1.8 + vec2(-TIME * 0.052, cloud * 0.44 - TIME * 0.05)).r;
	float fill = smoothstep(0.0, 0.065, level) * (1.0 - smoothstep(level - 0.05, level + 0.06, h + 0.075 * (cloud - 0.5)));
	float vapor = fill * (0.25 + 0.7 * swirl) + surge * cloud;
	float reflection = smoothstep(0.985, 0.996, cos(UV.x * 18.84956 + 0.08 * grain));
	float band = 1.0 - smoothstep(0.017, 0.043, min(h, 1.0 - h));
	ALBEDO = vec3(0.20, 0.58, 0.64) + grain * 0.07;
	ROUGHNESS = 0.11 + 0.13 * grain;
	SPECULAR = 0.72;
	EMISSION = vec3(0.14, 0.75, 0.92) * (vapor + 0.34 * edge) + vec3(0.52,0.87,0.95) * (reflection * 0.6 + band * 0.36);
	ALPHA = clamp(0.17 + edge * 0.70 + reflection * 0.39 + grain * 0.11 + vapor * 0.65 + band * 0.44, 0.0, 0.97);
}
