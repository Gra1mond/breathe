shader_type spatial;

uniform float snow_cover;
uniform int step_count;
uniform vec4 steps[48];
varying float imprint;
varying vec2 sole_uv;
varying float height;
varying vec2 ground;

float mound(vec2 p) {
	return 1.0 - smoothstep(0.0, 1.0, dot(p, p));
}

void vertex() {
	vec2 p = VERTEX.xz;
	ground = p;
	vec2 edge = vec2(8.0, 5.2) - abs(p);
	float rim = min(edge.x, edge.y);
	float bank = 1.0 - smoothstep(0.0, 1.25, rim + 0.16 * sin(p.x*3.0 + p.y*2.0));
	bank += mound((p - vec2(-2.7, -3.1)) / vec2(2.6, 1.4));
	bank += mound((p - vec2(-5.9, -3.1)) / vec2(2.1, 1.6));
	float wave = 0.028*sin(2.2*p.x + sin(p.y*3.0)) + 0.024*cos(3.0*p.y + p.x);
	wave += 0.012*sin(p.x*6.2 + 2.0*cos(p.y*4.1)) + 0.006*cos(10.3*p.y - p.x*5.2);
	float depth = 0.115 + wave + 0.15*bank;
	height = min(depth * snow_cover, depth - (1.0 - snow_cover)*0.27);
	imprint = 0.0;
	sole_uv = vec2(0.0);
	float nearest = 0.075;
	float lip = 0.0;
	for (int i = 0; i < step_count; i++) {
		vec4 mark = steps[i];
		vec2 delta = p + vec2(0.0, 0.4) - mark.xy;
		if (dot(delta, delta) >= nearest) { continue; }
		vec2 axis = vec2(cos(mark.z), sin(mark.z));
		vec2 q = vec2(dot(delta, axis), dot(delta, vec2(-axis.y, axis.x)));
		nearest = dot(delta, delta);
		sole_uv = q;
		float toe = length((q - vec2(0.068, 0.0)) / vec2(0.125, 0.088));
		float heel = length((q + vec2(0.114, 0.0)) / vec2(0.068, 0.074));
		float arch = length((q + vec2(0.025, 0.0)) / vec2(0.095, 0.055));
		float sole = min(min(toe, heel), arch);
		float weight = smoothstep(0.0, 0.9, mark.w);
		imprint = max(imprint, weight * (1.0 - smoothstep(0.56, 1.17, sole)));
		lip = max(lip, weight * (1.0 - smoothstep(0.0, 0.37, abs(sole - 1.25))));
	}
	height += (0.009 * lip - 0.044 * imprint) * smoothstep(0.0, 0.07, height);
	VERTEX.y = mix(-0.02, height, smoothstep(0.0, 0.15, rim));
}

void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = normalize(mix(NORMAL, faceforward(n, -VIEW, n), 0.58));
	float fine = fract(sin(dot(floor(ground * 170.0), vec2(13.13, 37.17))) * 17337.2);
	float grain = (fine - 0.5) * 0.045 * (1.0-smoothstep(0.005,0.015,length(fwidth(ground))));
	vec3 powder = mix(vec3(0.69,0.79,0.88), vec3(0.91,0.94,0.96), smoothstep(0.035,0.19,height));
	float groove = sole_uv.x + 0.45 * abs(sole_uv.y);
	float tread = smoothstep(0.15, 0.85, cos(groove * 146.0)) * (1.0 - smoothstep(0.006,0.022,fwidth(groove)));
	vec3 pressed_snow = vec3(0.33,0.48,0.63) + 0.095*tread;
	ALBEDO = mix(powder, pressed_snow, smoothstep(0.0, 0.96, imprint) * 0.76) + grain;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}
