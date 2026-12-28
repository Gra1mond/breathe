shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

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
	p.x += (snow(vec2(line, frame)) - 0.5) * (0.008 + tear * 0.048 + loss * 0.045);
	vec2 pixel = floor(p * vec2(295.0,210.0));
	float grain = snow(pixel + vec2(frame, -frame));
	float head = length((p - vec2(0.0,-0.102)) / vec2(0.132,0.157));
	float shoulders = length((p - vec2(0.0,0.395)) / vec2(0.267,0.32));
	float neck = length((p - vec2(-0.01,0.122)) / vec2(0.07,0.145));
	float figure = 1.0 - smoothstep(0.89,1.1,min(head,min(neck,shoulders)));
	float scan = 0.82 + 0.18 * sin(UV.y * 445.0);
	float interference = grain * grain * scan * (0.54 + 0.36 * tear);
	ALBEDO = vec3(0.027,0.04,0.065) + vec3(0.67,0.85,0.93) * interference;
	ALPHA = figure * (1.0-loss*0.38) * (0.96 - tear * 0.2);
}
