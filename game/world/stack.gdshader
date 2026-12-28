shader_type spatial;

uniform float length_m;

uniform vec2 waves[8];
uniform int wave_count = 0;
varying float height;

void vertex() {
	height = VERTEX.y + length_m * 0.5;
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
	vec2 radial = VERTEX.xz;
	float base = smoothstep(0.0, 0.6, min(height, length_m-height));
	VERTEX.xz += radial * (swell - recoil) * base;
	NORMAL.y -= dot(NORMAL.xz, radial) * slope * base;
	NORMAL = normalize(NORMAL);
}
void fragment() {
	EMISSION = vec3(0.0);
	float seam = smoothstep(0.46, 0.49, abs(fract(height * 0.84) - 0.5));
	float stripe = smoothstep(0.96, 0.99, cos(UV.x * 12.56637));
	ALBEDO = mix(vec3(0.038,0.19,0.20), vec3(0.84,0.62,0.28), stripe);
	ALBEDO *= 1.0 - 0.46 * seam;
	METALLIC = 0.37;
	ROUGHNESS = 0.32 + seam * 0.25;
	for (int i = 0; i < wave_count; i++) {
		float d = height - waves[i].x;
		EMISSION += vec3(0.12,0.95,1.0) * waves[i].y * exp(-4.2*d*d);
	}
}
