shader_type spatial;
render_mode unshaded;

float snow(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.11369,0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = UV - 0.5;
	float frame = floor(TIME * 19.0);
	float loss = smoothstep(0.85, 0.98, sin(TIME * 1.32) * sin(TIME * 2.71));
	float line = floor(UV.y * 190.0);
	float tear = 1.0 - smoothstep(0.01, 0.08, abs(fract(TIME * 0.26) - UV.y));
	p.x += (snow(vec2(line, frame)) - 0.5) * (0.008 + tear * 0.048 + loss * 0.15);
	vec2 pixel = floor(p * vec2(295.0,210.0));
	float grain = snow(pixel + vec2(frame, -frame));
	float head = length((p - vec2(-0.02,-0.085)) / vec2(0.102,0.18));
	float shoulders = length((p - vec2(0.0,0.414)) / vec2(0.31,0.292));
	float neck = length((p - vec2(-0.01,0.122)) / vec2(0.07,0.145));
	float figure = 1.0 - smoothstep(0.89,1.1,min(head,min(neck,shoulders)));
	float vignette = max(0.0, 1.0 - dot(p,p)*2.1);
	float scan = 0.88 + 0.12 * sin(UV.y * 520.0);
	float signal = (0.47 - figure * 0.44) * (1.0 - loss);
	float noise = (grain - 0.42) * (0.46 + loss) + tear * 0.1;
	ALBEDO = vec3(0.035,0.055,0.078) + vec3(0.74,0.94,1.0) * max(0.0,signal + noise) * vignette * scan;
}
