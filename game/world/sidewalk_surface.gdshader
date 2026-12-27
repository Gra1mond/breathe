shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float night = 0.0;
uniform float air_loss = 0.0;
uniform bool lamp_glass = false;

varying vec3 world_normal;
varying vec3 point;
uniform vec3 fog_color : source_color;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 normal = normalize(world_normal);
	float light = max(dot(normal, normalize(vec3(0.35, 0.82, -0.44))), 0.0);
	float palette_shade = 0.68 + 0.34 * light;
	vec3 daylight = COLOR.rgb * palette_shade;
	vec3 deep_blue = vec3(0.38, 0.49, 0.69);
	vec3 sky_tint = mix(vec3(0.70, 0.76, 0.77), vec3(0.23, 0.30, 0.47), night);
	float haze = 0.08 + 0.25 * smoothstep(13.0, 68.0, length(VERTEX)) + 0.17 * air_loss;
	vec3 lit = mix(daylight, daylight * deep_blue, night * 0.77);
	lit = mix(lit, COLOR.rgb * (0.65 + 0.52 * night), float(lamp_glass));
	float curb = min(abs(point.z - 14.5), min(abs(point.z + 18.5), abs(point.z + 41.5)));
	float bank = 0.32 * smoothstep(3.0,5.1,curb) * (1.0 - smoothstep(-23.7,-23.25,point.y));
	float portal = smoothstep(26.0,33.0,abs(point.x));
	ALBEDO = mix(mix(lit,sky_tint,haze), fog_color, max(bank,portal));
}
