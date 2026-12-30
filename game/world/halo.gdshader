shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform float night;
varying float pulse;
void vertex() {
	vec4 center = VIEW_MATRIX * MODEL_MATRIX[3];
	pulse = sin(TIME * 2.5 + MODEL_MATRIX[3].x * 3.0);
	center.z += length(VERTEX.xy) * 0.2;
	POSITION = PROJECTION_MATRIX * vec4(center.xyz + VERTEX, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float flare = exp(-abs(p.y)*42.0) * exp(-abs(p.x)*3.5);
	ALBEDO = tint;
	ALPHA = (exp(-r*r*5.0)*0.46 + flare*0.49) * (0.12 + 0.88*night) * (0.94 + 0.06*pulse);
}
