shader_type spatial;
render_mode fog_disabled;

uniform bool roof;
varying vec3 enamel;

void vertex() {
	int style = INSTANCE_ID % 5;
	enamel = vec3(0.82, 0.29, 0.21);
	if (style == 1) enamel = vec3(0.19, 0.59, 0.58);
	if (style == 2) enamel = vec3(0.98, 0.66, 0.15);
	if (style == 3) enamel = vec3(0.33, 0.46, 0.68);
	if (style == 4) enamel = vec3(0.68, 0.74, 0.73);
	if (roof && (style == 0 || style == 3)) enamel = vec3(0.95, 0.88, 0.76);
}

void fragment() {
	ALBEDO = enamel;
	EMISSION = enamel * 0.065;
	ROUGHNESS = 0.34;
}
