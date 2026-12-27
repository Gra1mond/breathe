shader_type spatial;
uniform vec3 brick : source_color;
uniform float night;
varying vec2 wall;
varying float seed;

void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wall = vec2(abs(NORMAL.x) > 0.5 ? pos.z : pos.x, pos.y);
	seed = MODEL_MATRIX[3].x;
}

void fragment() {
	float style = fract(abs(seed * 0.37));
	vec2 grid = wall / vec2(1.32 + style * 0.65, 2.35 + style * 0.6);
	vec2 edge = abs(fract(grid) - 0.5);
	vec2 aa = min(fwidth(grid), vec2(0.14));
	vec2 panes = 1.0 - smoothstep(vec2(0.19 + style * 0.13, 0.28) - aa, vec2(0.19 + style * 0.13, 0.28) + aa, edge);
	float window = panes.x * panes.y;
	float lit = fract(sin(dot(floor(grid), vec2(17.23, 91.78)) + seed) * 4512.73);
	float course = floor(wall.y * 4.0);
	float mortar = step(0.92, fract(wall.y * 4.0)) + step(0.95, fract(wall.x * 1.8 + course * 0.5));
	vec3 masonry = brick * (1.0 + mortar * 0.09 * (1.0 - smoothstep(0.04, 0.22, fwidth(wall.y))));
	ALBEDO = mix(masonry, vec3(0.10, 0.17, 0.22), window);
	vec3 interior = mix(vec3(1.0, 0.48, 0.19), vec3(1.0, 0.87, 0.60), smoothstep(0.67, 1.0, lit));
	EMISSION = interior * (0.44 + 0.48 * lit) * window * smoothstep(0.97 - night * 0.42, 1.0 - night * 0.42, lit) * (0.18 + night);
	ROUGHNESS = 0.92;
}
