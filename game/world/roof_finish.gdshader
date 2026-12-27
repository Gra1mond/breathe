shader_type spatial;

uniform vec4 concrete : source_color = vec4(0.79, 0.66, 0.58, 1.0);
varying vec2 world_xz;

float grain(vec2 xy) {
	return fract(sin(dot(xy, vec2(127.1, 311.7))) * 43758.5453);
}

float wash(vec2 xy) {
	vec2 cell = floor(xy);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(xy));
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), blend.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), blend.x), blend.y);
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Broad washes break up the large slab. Fine grain fades before it aliases at a distance.
	float mottling = (wash(world_xz * 1.35) - 0.5) * 0.075;
	vec2 footprint = fwidth(world_xz * 95.0);
	float detail = 1.0 - smoothstep(0.3, 1.4, max(footprint.x, footprint.y));
	float flecks = (grain(floor(world_xz * 95.0)) - 0.5) * detail * 0.08;
	ALBEDO = concrete.rgb * (1.0 + mottling + flecks);
	ROUGHNESS = 0.91;
	SPECULAR = 0.23;
}
