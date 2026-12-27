shader_type spatial;
render_mode depth_prepass_alpha;
varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float band = step(0.5, fract((height + 0.2) / 6.0));
	ALBEDO = mix(vec3(0.66,0.275,0.20), vec3(0.87,0.83,0.72), band);
	ROUGHNESS = 0.85;
	ALPHA = 1.0 - smoothstep(18.0, 61.0, height);
}
