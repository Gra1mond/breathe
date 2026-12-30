shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://game/world/room.gdshaderinc"
varying float parallax;

uniform int style;
uniform bool curved = false;
uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface_map : repeat_enable, filter_linear_mipmap;
varying vec2 stone_uv;

uniform vec3 brick : source_color;
uniform float night;
uniform float snow_cover;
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
	float spacing = style == 0 ? 1.65 : (style == 4 ? 3.2 : 2.45);
	float columns = max(1.0, floor(width / spacing + 0.5));
	vec3 position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - position);
	parallax = end_wall ? to_eye.z : to_eye.x;
	stone_uv = vec2(end_wall ? position.z : position.x, -position.y) / 3.15;
	grid = vec2((0.5 + (end_wall ? VERTEX.z : VERTEX.x)) * columns,
		(0.5 - VERTEX.y) * length(MODEL_MATRIX[1].xyz) / 2.6);
	if (curved) {
		float circumference = length(MODEL_MATRIX[0].xyz) * 2.9;
		grid.x = UV.x * round(circumference / spacing);
		stone_uv.x = UV.x * round(circumference / 3.15);
	}
	wall_face = 1.0 - abs(NORMAL.y);
	building_id = MODEL_MATRIX[3].xz + vec2(curved ? 0.0 : NORMAL.x + NORMAL.z * 2.0, 0.0);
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
	vec2 size = vec2(0.27, 0.27);
	if (style == 0) size = vec2(0.21, 0.345);
	if (style == 1) size = vec2(0.215, 0.32);
	if (style == 3) size = vec2(0.36, 0.23);
	if (style == 4) size = vec2(0.385, 0.296);
	if (style == 5) size = vec2(0.20, 0.25);
	if (style == 1 && point.y < -0.17) {
		point.y = -0.17 - length(vec2(point.x * 0.67, point.y + 0.17));
	}
	float recess = coverage(point, footprint, size + 0.045);
	float pane = coverage(point, footprint, size);
	float upright = coverage(point, footprint, vec2(0.020, size.y));
	float rail = coverage(point, footprint, vec2(size.x, 0.016));
	float center = coverage(point, footprint, vec2(0.020, 0.016));
	float glazing = max(pane - upright - rail + center, 0.0);

	vec3 orm = texture(surface_map, stone_uv).rgb;
	vec3 stone = brick * texture(color_map, stone_uv).rgb;
	float pilaster = 1.0 - smoothstep(0.037, 0.072, 0.5 - abs(point.x));
	stone *= 1.0 + (style == 0 ? 0.14 : 0.03) * readable * pilaster;
	vec3 pane_color = mix(brick, glass, window_contrast);
	pane_color *= 1.0 - 0.21 * (0.5 - point.y) * readable;
	// A light stone sill and an inset lintel share the same anti-aliased bay mask.
	float sill = coverage(point - vec2(0.0,size.y + 0.06), footprint, vec2(size.x + 0.062,0.023));
	stone = mix(stone, brick * 1.19, sill * readable);
	float frost = coverage(point - vec2(0.0, size.y + 0.035), footprint, vec2(size.x + 0.064, 0.035));
	stone = mix(stone, vec3(0.84,0.93,1.0), frost * readable * snow_cover);
	float streak = point.y + point.x*0.53 + parallax*0.18;
	float sheen = smoothstep(-0.19,-0.12,streak) - smoothstep(-0.08,-0.01,streak);
	pane_color += vec3(0.079,0.12,0.14) * sheen * (1.0-night) * readable;
	vec3 frame_color = pane_color * 0.63;
	vec3 facade = mix(stone, frame_color, recess) + (pane_color - frame_color) * glazing;
	vec3 average = mix(stone, frame_color, 4.0*(size.x+0.045)*(size.y+0.045))
		+ (pane_color - frame_color) * 4.0*(size.x-0.020)*(size.y-0.016);
	ALBEDO = mix(brick, mix(average, facade, readable), wall_face);

	// Stable per-bay color. Resolve lit panes only while the window spans several pixels.
	vec2 cell = floor(grid) + floor(building_id * 5.0) * vec2(17.0, 11.0);
	float chance = room_seed(cell);
	float occupancy = 0.048 * sin(TIME * 0.09 + chance * 319.0);
	float lamp = smoothstep(0.95 - night * 0.21, 0.99 - night * 0.21, chance + occupancy);
	vec3 glow = mix(amber, honey, smoothstep(0.87, 1.0, chance));
	float readable_lamp = 1.0 - smoothstep(0.13, 0.46, pixel_span);
	float lit = glazing * lamp * lamps * night * readable_lamp * wall_face;
	float detail = 1.0 - smoothstep(0.055,0.154,pixel_span);
	if (lit * detail > 0.001) {
		vec2 uv = (fract(grid) - 0.5) / (size * 2.0) + 0.5;
		vec3 room = apartment(uv,room_seed(cell+vec2(147.0,41.0)),max(0.009,pixel_span),parallax,TIME,fract(chance*36.7));
		glow = mix(glow, room * 1.24, detail);
	}
	ALBEDO *= 1.0 - 0.74 * lit;
	EMISSION = glow * lit * 0.87;
	float window = wall_face * glazing * readable;
	ROUGHNESS = mix(orm.g, 0.27, window);
	SPECULAR = mix(0.24, 0.53, window);
	METALLIC = orm.b;
	AO = mix(orm.r, 0.78, recess * readable);
	NORMAL_MAP = texture(normal_map, stone_uv).rgb;
	NORMAL_MAP_DEPTH = 0.36 * (1.0 - window) * readable * wall_face;
}
