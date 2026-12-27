shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform float travel;
uniform float dimming;
uniform vec3 lamp_layout; // Positive-side reach, spacing, lateral offset.
uniform vec4 lanes; // Lateral offset, forward spacing, reverse spacing, reverse phase.
uniform vec3 headlight_origin; // Lens X, lens Z, loop end.
uniform vec3 asphalt : source_color = vec3(0.25, 0.29, 0.34);
uniform vec3 paint : source_color = vec3(0.76, 0.73, 0.64);
uniform vec3 lamp_color : source_color;
uniform vec3 headlight_color : source_color = vec3(0.83, 0.91, 1.0);

varying vec2 street_position;

void vertex() {
	street_position = VERTEX.xz;
}

float lamp_pool(vec2 p, float side) {
	float reach = lamp_layout.x - (side > 0.0 ? 0.0 : 0.5 * lamp_layout.y);
	float lamp_x = clamp(lamp_layout.y * round((p.x + reach) / lamp_layout.y) - reach, -reach, reach);
	vec2 offset = vec2(p.x - lamp_x, p.y - side * lamp_layout.z) / vec2(5.0, 3.0);
	float pool = max(0.0, 1.0 - dot(offset, offset));
	return pool * pool;
}

float headlight_pool(vec2 p, float direction, float spacing, float lane_phase) {
	// Find the preceding car on the same cyclic spacing as the transform buffer.
	float x = p.x * direction;
	float along = mod(x + headlight_origin.z - headlight_origin.x - travel - lane_phase, spacing);
	float car_x = x - along - headlight_origin.x;
	float inside = step(-headlight_origin.z, car_x) * (1.0 - step(headlight_origin.z, car_x));
	float across = abs(p.y - direction * lanes.x);
	float fade = 1.0 - smoothstep(0.0, 5.0, along);
	float beam = 1.0 - smoothstep(0.08, 0.55 + along * 0.23, abs(across - headlight_origin.y));
	return inside * fade * beam * smoothstep(0.0, 0.35, along);
}

void fragment() {
	vec2 p = street_position;
	float lamps = max(lamp_pool(p, 1.0), lamp_pool(p, -1.0));
	float headlights = max(headlight_pool(p, 1.0, lanes.y, 0.0),
		headlight_pool(p, -1.0, lanes.z, lanes.w));
	// Fade reflected beams before either end of the hidden vehicle loop.
	headlights *= 1.0 - smoothstep(34.6, 40.0, abs(p.x));
	float stripe = (1.0 - smoothstep(0.055, 0.09, abs(p.y)))
		* (1.0 - smoothstep(0.85, 0.95, abs(mod(p.x + 2.5, 5.0) - 2.5)))
		* (1.0 - step(31.0, abs(p.x)));
	float edge = 1.0 - smoothstep(0.045, 0.10, abs(abs(p.y) - 2.50));
	float tire_tracks = 1.0 - smoothstep(0.0, 0.19, abs(abs(abs(p.y) - lanes.x) - 0.55));
	vec3 road = mix(asphalt * (1.0 - 0.12 * tire_tracks), paint, max(stripe, edge * 0.7));
	vec3 light = lamp_color * (0.48 * lamps) + headlight_color * (0.46 * headlights);
	ALBEDO = (road * 0.83 + light) * mix(1.0, 0.78, dimming);
	float marking = max(stripe, edge * 0.7);
	ALPHA = min(0.90, 0.25 + marking * 0.46 + lamps * 0.38 + headlights * 0.32);
}
