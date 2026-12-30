shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float strength;
varying float opacity;
varying float phase;

// Stable world-space paths keep the flakes independent of camera movement.
void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec4 seed = fract(sin(id * vec4(12.9898, 78.233, 37.719, 53.113)) * 43758.5453);
	float speed = 0.85 + 1.15 * seed.w;
	phase = seed.x * 31.0 + TIME * speed;
	const vec3 span = vec3(40.0, 32.0, 40.0);
	vec3 pos = seed.xyz * span;
	pos.y -= TIME * speed;
	pos.x += TIME * (0.32 + seed.z * 0.35) + 0.42 * sin(phase);
	pos.z += 0.36 * cos(phase * 0.79);
	pos = mod(pos, span) - span * 0.5;
	float d = distance(pos, CAMERA_POSITION_WORLD);
	opacity = strength * smoothstep(0.65, 1.8, d) * (1.0 - smoothstep(9.5, 12.0, d));
	float size = mix(0.052, 0.136, seed.w * seed.w);
	vec4 view = VIEW_MATRIX * vec4(pos, 1.0);
	// Keep distant flakes wider than a pixel and fade them instead of flashing.
	float pixel = 2.0 * abs(view.z) / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float diameter = max(size, 4.5 * pixel);
	opacity *= size / diameter;
	view.xy += VERTEX.xy * diameter * vec2(1.0, 0.82 + 0.28 * cos(phase));
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float detail = 1.0 - smoothstep(0.10, 0.29, fwidth(p.x));
	float edge = 0.70 + detail * 0.13 * cos(6.0 * atan(p.y, p.x + 0.0001) + phase);
	ALBEDO = vec3(0.93, 0.97, 1.0);
	ALPHA = opacity * (1.0 - smoothstep(edge - 0.52, edge + 0.22, r));
}
