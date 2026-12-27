shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;

uniform vec4 cars[30]; // Position xz and forward xz in the reflection coordinate space.
uniform int car_count;
uniform float night;
uniform float junction;
uniform bool avenue;
uniform vec3 signal_color : source_color;
uniform float dimming;
uniform vec3 lamp_layout; // Positive-side reach, spacing, lateral offset.
uniform vec3 asphalt : source_color = vec3(0.25, 0.29, 0.34);
uniform vec3 paint : source_color = vec3(0.76, 0.73, 0.64);
uniform vec3 lamp_color : source_color;
uniform vec3 headlight_color : source_color = vec3(0.83, 0.91, 1.0);

varying vec2 street_position;
varying vec2 world_position;

void vertex() {
	street_position = VERTEX.xz;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float lamp_pool(vec2 p, float side) {
	float reach = lamp_layout.x - (side > 0.0 ? 0.0 : 0.5 * lamp_layout.y);
	float lamp_x = clamp(lamp_layout.y * round((p.x + reach) / lamp_layout.y) - reach, -reach, reach);
	vec2 offset = vec2(p.x - lamp_x, p.y - side * lamp_layout.z) / vec2(5.0, 3.0);
	float pool = max(0.0, 1.0 - dot(offset, offset));
	return pool * pool;
}

void fragment() {
	vec2 p = street_position;
	float dx = abs(p.x - junction);
	float lamps = max(lamp_pool(p, 1.0), lamp_pool(p, -1.0));
	float beams = 0.0;
	float tail = 0.0;
	vec2 light_position = avenue ? world_position : p;
	for (int i = 0; i < car_count; i++) {
		vec2 offset = light_position - cars[i].xy;
		vec2 forward = cars[i].zw;
		float along = dot(offset, forward);
		float side = abs(abs(dot(offset, vec2(-forward.y, forward.x))) - 0.61);
		beams = max(beams, smoothstep(0.9, 1.35, along) * (1.0 - smoothstep(1.3, 5.8, along))
			* (1.0 - smoothstep(0.04, max(0.1, 0.23 * along), side)));
		tail = max(tail, 1.0 - smoothstep(0.0, 1.0, length(vec2(along + 1.25, side * 2.8))));
	}
	float outer = avenue ? 1.0 : smoothstep(3.9, 4.0, dx);
	float stripe = (1.0 - smoothstep(0.035, 0.08, abs(abs(p.y) - 0.11))) * outer;
	float edge = (1.0 - smoothstep(0.035, 0.09, abs(abs(p.y) - 2.5))) * outer;
	float crossing = avenue ? 0.0 : (1.0 - smoothstep(0.32, 0.4, abs(dx - 3.35)))
		* (1.0 - smoothstep(0.13, 0.19, abs(mod(p.y + 0.3, 0.6) - 0.3)));
	float grain = fract(sin(dot(floor(p * vec2(16.0, 43.0)), vec2(3.7, 37.2))) * 364.4);
	float gloss = 0.78 + 0.22 * grain;
	vec3 road = mix(asphalt * gloss, vec3(0.09, 0.14, 0.23) * gloss, night);
	road = mix(road, paint * (1.0 - 0.58 * night), max(edge, crossing) * 0.78);
	road = mix(road, vec3(0.88, 0.56, 0.17), stripe * 0.8);
	float reflection = avenue ? 0.0 : 1.0 - smoothstep(0.0, 1.0, length(vec2((dx - 3.3) * 0.5, (p.y - sign(p.x - junction) * 2.4) * 1.3)));
	vec3 light = lamp_color * (0.53 * lamps) + headlight_color * beams + vec3(0.94,0.07,0.03) * tail;
	ALBEDO = (road + (light + signal_color * reflection) * gloss * (0.32 + night)) * mix(1.0, 0.78, dimming);
	float fade = 1.0 - smoothstep(2.0, 2.73, abs(p.y)) * 0.58;
	if (avenue) {
		fade *= smoothstep(-48.4, -44.2, world_position.y) * (1.0 - smoothstep(17.2, 22.4, world_position.y));
	}
	ALPHA = fade * (0.45 + 0.36 * night + 0.18 * max(beams, lamps)) * (avenue ? 1.0 : 1.0 - smoothstep(27.0, 34.0, abs(p.x)));
}
