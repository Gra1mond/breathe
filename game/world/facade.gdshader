shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 brick : source_color;
uniform float night;
uniform float window_contrast = 0.62;
uniform float lamps = 0.85;
uniform vec3 glass : source_color = vec3(0.32, 0.37, 0.40);
uniform vec3 amber : source_color = vec3(1.0, 0.68, 0.39);
uniform vec3 honey : source_color = vec3(0.94, 0.79, 0.59);
varying vec2 grid;
varying flat vec2 building_id;
varying flat float wall_face;

void vertex() {
	bool end_wall = abs(NORMAL.x) > 0.5;
	float width = end_wall ? length(MODEL_MATRIX[2].xyz) : length(MODEL_MATRIX[0].xyz);
	float columns = max(1.0, floor(width / 2.45 + 0.5));
	grid = vec2((0.5 + (end_wall ? VERTEX.z : VERTEX.x)) * columns,
		(0.5 - VERTEX.y) * length(MODEL_MATRIX[1].xyz) / 2.6);
	wall_face = 1.0 - abs(NORMAL.y);
	building_id = MODEL_MATRIX[3].xz + vec2(NORMAL.x + NORMAL.z * 2.0, 0.0);
}

// Intersect the pixel footprint with a rectangle in the current window bay.
float coverage(vec2 point, vec2 footprint, vec2 half_size) {
	vec2 lo = max(point - footprint * 0.5, -half_size);
	vec2 hi = min(point + footprint * 0.5, half_size);
	vec2 area = clamp((hi - lo) / footprint, vec2(0.0), vec2(1.0));
	return area.x * area.y;
}

void fragment() {
	vec2 footprint = max(fwidth(grid), vec2(0.001));
	float pixel_span = max(footprint.x, footprint.y);
	float readable = 1.0 - smoothstep(0.24, 0.70, pixel_span);
	vec2 point = fract(grid) - 0.5;
	float recess = coverage(point, footprint, vec2(0.32, 0.32));
	float pane = coverage(point, footprint, vec2(0.27, 0.27));
	float upright = coverage(point, footprint, vec2(0.020, 0.27));
	float rail = coverage(point, footprint, vec2(0.27, 0.016));
	float center = coverage(point, footprint, vec2(0.020, 0.016));
	float glazing = max(pane - upright - rail + center, 0.0);

	vec3 pane_color = mix(brick, glass, window_contrast);
	vec3 frame_color = pane_color * 0.70;
	vec3 facade = mix(brick, frame_color, recess) + (pane_color - frame_color) * glazing;
	vec3 average = mix(brick, frame_color, 0.4096) + (pane_color - frame_color) * 0.254;
	ALBEDO = mix(brick, mix(average, facade, readable), wall_face);

	// Stable per-bay color. Resolve lit panes only while the window spans several pixels.
	vec2 cell = floor(grid) + floor(building_id * 5.0) * vec2(17.0, 11.0);
	vec3 hash = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	hash += dot(hash, hash.yzx + 33.33);
	float chance = fract((hash.x + hash.y) * hash.z);
	float lamp = smoothstep(0.94 - night * 0.08, 0.97 - night * 0.08, chance);
	vec3 glow = mix(amber, honey, smoothstep(0.87, 1.0, chance));
	float readable_lamp = 1.0 - smoothstep(0.13, 0.46, pixel_span);
	EMISSION = glow * glazing * lamp * lamps * night * 0.32 * readable_lamp * wall_face;
	ROUGHNESS = 0.95;
}
