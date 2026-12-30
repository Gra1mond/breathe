shader_type spatial;
uniform float snow_cover;

void vertex() {
	float seed = float(INSTANCE_ID) * 2.37;
	float pile = 0.86 + 0.16*sin(seed + VERTEX.x*8.0) + 0.12*cos(seed*1.7);
	pile -= 0.28*smoothstep(0.31, 0.5, abs(VERTEX.x));
	VERTEX.y = (VERTEX.y + 0.5) * snow_cover * pile;
}

void fragment() {
	ALBEDO = vec3(0.82, 0.92, 1.0);
	ROUGHNESS = 0.96;
}
