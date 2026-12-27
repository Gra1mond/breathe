shader_type spatial;
render_mode depth_prepass_alpha, world_vertex_coords;
uniform vec2 axis;
uniform vec4 tint : source_color;
uniform vec2 waves[8];
uniform int wave_count = 0;
varying float height;

void vertex() {
	height = VERTEX.y;
	float swell = 0.0;
	float recoil = 0.0;
	float slope = 0.0;
	for (int i = 0; i < wave_count; i++) {
		float d = height - waves[i].x;
		float bulge = waves[i].y * 0.49 * exp(-1.36*d*d);
		float tail = waves[i].y * 0.10 * exp(-3.4*(d+1.67)*(d+1.67));
		if (bulge > swell) {
			swell = bulge;
			slope = -2.72*d*bulge;
		}
		recoil = max(recoil, tail);
	}
	vec2 radial = VERTEX.xz - axis;
	float base = smoothstep(0.5, 1.3, height);
	VERTEX.xz += radial * (swell - recoil) * base;
	NORMAL.y -= dot(NORMAL.xz, radial) * slope * base;
	NORMAL = normalize(NORMAL);
}
void fragment() {
	float band = step(0.5, fract((height + 0.2) / 6.0));
	ALBEDO = mix(vec3(0.66,0.275,0.20), vec3(0.87,0.83,0.72), band);
	ALBEDO = mix(ALBEDO, tint.rgb, tint.a);
	ROUGHNESS = 0.85;
	ALPHA = 1.0 - smoothstep(18.0, 61.0, height);
}
