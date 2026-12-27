shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec3 fog_color : source_color;
uniform float night;
uniform vec3 streets;
varying vec2 point;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	// One continuous surface under the avenue, carriageways and planting strips.
	vec3 across = abs(vec3(point.y) - streets);
	float street = min(across.x, min(across.y,across.z));
	float avenue = abs(point.x - 14.0);
	float shoulder = min(street, avenue);
	float sweep = sin(point.x * 0.51 + point.y * 0.23) * 0.43 + sin(point.y * 0.87) * 0.34;
	float bank = smoothstep(3.9,8.6,shoulder + sweep);
	float limit = max(smoothstep(25.0,34.0,abs(point.x)),smoothstep(17.2,22.4,point.y));
	limit = max(limit,1.0 - smoothstep(-48.4,-44.3,point.y));
	vec3 asphalt = mix(vec3(0.35,0.38,0.42), vec3(0.12,0.155,0.22), night);
	vec3 verge = mix(vec3(0.43,0.485,0.47),vec3(0.135,0.19,0.21),night);
	vec3 base = mix(asphalt,verge,smoothstep(2.6,4.35,shoulder));
	float haze = 0.14 + 0.16 * smoothstep(22.0,52.0,length(VERTEX));
	ALBEDO = mix(base, fog_color, mix(haze,1.0,max(bank,limit)));
}
