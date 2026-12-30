shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

uniform sampler2D finish : source_color;
uniform bool lid = false;
uniform float pressure;
uniform float intake;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float h = local.z;
	if ((h >= 0.881) != lid || (!FRONT_FACING && !lid && h < 0.79)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float glass = smoothstep(0.045, 0.095, h) * (1.0 - smoothstep(0.81, 0.86, h));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	// Broad, overlapping currents keep the edge of the mist diffuse.
	float x = local.x;
	float drift = sin(8.0 * x + TIME * 0.8 + h * 6.0);
	float curl = sin(12.0 * h - TIME * 1.5 + 2.1 * drift + 4.0 * x);
	float wisps = sin(21.0 * x + 3.0 * curl + 9.0 * h + TIME * 0.7);
	float density = 0.67 + 0.17 * curl + 0.09 * wisps + 0.07 * drift;
	float level = mix(-0.06, 1.02, pressure) + (0.055 + 0.04 * intake) * drift;
	float air = glass * smoothstep(-0.23, 0.23, level - h) * smoothstep(0.0, 0.12, pressure);
	float haze = air * density * (1.0 - 0.7 * rim);
	float streak = smoothstep(0.955, 1.0, cos(local.x * 13.0 + 2.9));
	vec3 base = texture(finish, UV).rgb;
	ALBEDO = mix(base, vec3(0.48, 0.84, 0.97), air * 0.85);
	EMISSION = vec3(0.09, 0.15, 0.18) * haze + glass * streak * 0.16;
	ROUGHNESS = mix(0.45, 0.22, glass);
	ALPHA = mix(1.0, min(0.98, 0.31 + 0.5 * rim + 0.17 * streak + 0.54 * haze), glass);
}
