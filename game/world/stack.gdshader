shader_type spatial;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform vec2 waves[8];
uniform int wave_count = 0;
varying float glow;

void vertex() {
	float swell = 0.0;
	float recoil = 0.0;
	glow = 0.0;
	for (int i = 0; i < wave_count; i++) {
		float d = UV.y - waves[i].x;
		swell = max(swell, waves[i].y * exp(-2.2*d*d));
		recoil = max(recoil, waves[i].y * exp(-3.4*(d+1.1)*(d+1.1)));
		glow = max(glow, waves[i].y * exp(-4.2*d*d));
	}
	VERTEX += NORMAL * (0.088*swell - 0.018*recoil);
}

void fragment() {
	vec2 uv = UV * vec2(1.0,0.84);
	float grain = texture(wear, uv * 5.0).r;
	float oxide = smoothstep(0.53,0.69,texture(wear, uv).r + (grain-0.5)*0.35);
	float seam = smoothstep(0.48,0.495,abs(fract(UV.y / 1.5 + grain*0.012)-0.5));
	vec3 paint = mix(vec3(0.088,0.165,0.165),vec3(0.32,0.092,0.024),oxide);
	ALBEDO = mix(paint * (0.64+grain*0.78),vec3(0.18,0.155,0.12),seam);
	METALLIC = mix(0.48,0.09,oxide);
	ROUGHNESS = 0.47 + 0.31*oxide + grain*0.14;
	EMISSION = vec3(0.10,0.92,1.0)*glow;
	ALPHA = 1.0 - smoothstep(10.0,21.0,UV.y);
}
