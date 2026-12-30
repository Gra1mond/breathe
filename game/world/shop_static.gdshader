shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec2 aim = vec2(-1.0);

float snow(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.11369,0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float limb(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 axis = b - a;
	float t = clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0);
	return length(p - a - t * axis) - radius;
}

float silhouette(vec2 uv) {
	vec2 q = vec2(abs(uv.x - 0.5) * 0.84, (1.0 - uv.y) * 1.80 - 0.023);
	float d = length((q - vec2(0.0,1.48)) * vec2(1.16,1.0)) - 0.175;
	d = min(d, limb(q, vec2(0.0,1.21), vec2(0.0,1.38), 0.078));
	d = min(d, limb(q, vec2(0.0,0.82), vec2(0.0,1.12), 0.193));
	d = min(d, limb(q, vec2(0.15,1.19), vec2(0.255,0.89), 0.071));
	d = min(d, limb(q, vec2(0.255,0.89), vec2(0.248,0.655), 0.059));
	d = min(d, limb(q, vec2(0.093,0.80), vec2(0.119,0.105), 0.080));
	d = min(d, limb(q, vec2(0.101,0.056), vec2(0.184,0.056), 0.056));
	return min(d, limb(q, vec2(0.0,1.595), vec2(0.119,1.595), 0.014));
}

void fragment() {
	vec2 p = UV - 0.5;
	float frame = floor(TIME * 19.0);
	float loss = smoothstep(0.85, 0.98, sin(TIME * 1.32) * sin(TIME * 2.71));
	float line = floor(UV.y * 190.0);
	float tear = 1.0 - smoothstep(0.01, 0.08, abs(fract(TIME * 0.26) - UV.y));
	p.x += (snow(vec2(line, frame)) - 0.5) * (0.002 + tear * 0.012 + loss * 0.018);
	vec2 pixel = floor(p * vec2(295.0,210.0));
	float grain = snow(pixel + vec2(frame, -frame));
	// Metres above the mat. Keep the pose still underneath the interference.
	vec2 q = vec2(abs(p.x) * 0.84, (1.0 - UV.y) * 1.80 - 0.023);
	float d = silhouette(vec2(p.x + 0.5, UV.y));
	float brim = limb(q, vec2(0.0,1.595), vec2(0.119,1.595), 0.014);
	float figure = 1.0 - smoothstep(-0.003,0.004,d);
	vec3 uniform_color = vec3(0.11,0.32,0.34);
	vec3 ink = vec3(0.026,0.075,0.12);
	vec3 gold = vec3(1.0,0.65,0.31);
	vec3 mint = vec3(0.42,1.0,0.86);
	vec3 paint = uniform_color;
	if (q.y > 1.3) {
		if (limb(q,vec2(0.0,1.478),vec2(0.063,1.478),0.069)<0.0) paint = ink;
		if (limb(q,vec2(0.058,1.469),vec2(0.058,1.495),0.011)<0.0) paint = mint;
		if (brim < 0.0 || length(q-vec2(0.0,1.622)) < 0.014) paint = gold;
	} else {
		if (q.x < 0.146 && q.y < 1.125) paint = ink;
		if (abs(q.x-0.105)<0.019 && q.y>1.10) paint = ink;
		if (p.x>0.0 && abs(q.x-0.076)<0.045 && abs(q.y-1.076)<0.019) paint = gold;
		if (abs(q.y-1.16)<0.018 && abs(q.x-0.105)<0.018) paint = gold;
	}
	paint = mix(paint,ink,smoothstep(-0.012,-0.005,d));
	float scan = 0.82 + 0.18 * sin(UV.y * 445.0);
	float interference = grain * grain * scan * (0.36 + 0.28 * tear);
	ALBEDO = paint * (0.84 + 0.19 * scan) + vec3(0.42,0.85,0.93) * interference * 0.21;
	ALPHA = figure * (1.0-loss*0.17) * (0.99 - tear * 0.12);
	if (silhouette(aim) <= 0.0) {
		float pixel_size = max(length(vec2(dFdx(d), dFdy(d))), 0.00001);
		float line_alpha = 1.0 - smoothstep(0.75, 1.75, abs(d / pixel_size - 1.0));
		ALBEDO = mix(ALBEDO, vec3(0.573, 0.965, 0.898), line_alpha);
		ALPHA = max(ALPHA, line_alpha);
	}
}
