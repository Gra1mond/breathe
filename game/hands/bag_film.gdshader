shader_type spatial;
render_mode cull_back;

uniform sampler2D film : source_color;
uniform float pressure;
uniform float intake;
uniform float opening;
varying vec3 local;

void vertex() {
	local = VERTEX;
	float mouth = smoothstep(0.32, 0.45, local.y) * (1.0 - smoothstep(0.08, 0.42, abs(local.x)));
	float spread = smoothstep(0.0, 1.0, opening);
	VERTEX.z *= mix(1.0, mix(0.045, 1.0, spread), mouth);
	VERTEX.y -= mouth * spread * max(local.z, 0.0) * 0.19;
}

void fragment() {
	ALBEDO = texture(film, UV).rgb;
	float swirl = sin(11.0 * local.x + 5.0 * local.y + TIME * 1.6)
		+ 0.5 * sin(18.0 * local.y - 7.0 * local.x - TIME * 2.2);
	float level = pressure * 1.36 - 0.68 + 0.04 * swirl * intake;
	float air = smoothstep(-0.15, 0.15, level - local.y);
	float depth = smoothstep(0.015, 0.16, abs(local.z));
	float volume = air * depth;
	float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO *= mix(vec3(1.0), vec3(0.52, 0.92, 1.0), volume);
	EMISSION = volume * (vec3(0.035, 0.14, 0.17) + 0.035 * swirl + 0.38 * sheen);
	ALPHA = mix(0.44, 0.87, pressure);
	ROUGHNESS = mix(0.52, 0.25, volume);
}
