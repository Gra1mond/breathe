shader_type spatial;
render_mode unshaded;
void vertex() {
	vec2 p = UV * 2.0 - 1.0;
	VERTEX.z += 0.045 * (1.0 - p.x*p.x) * (1.0 - p.y*p.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (length(max(abs(p) - vec2(0.91,0.84),vec2(0.0))*vec2(1.8,1.0)) > 0.16) discard;
	float scan = sin(UV.y * 365.0) * (1.0 - smoothstep(0.003,0.008,fwidth(UV.y)));
	float glare = smoothstep(0.48,0.97,-p.y - p.x * 0.24);
	ALBEDO = vec3(0.055,0.175,0.19) * (1.08 - dot(p,p)*0.34 + 0.07*scan) + glare*vec3(0.06,0.08,0.09);
}
