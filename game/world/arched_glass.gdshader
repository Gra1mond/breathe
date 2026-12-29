shader_type spatial;
#include "res://game/world/room.gdshaderinc"

uniform float night;
uniform float snow_cover;
uniform bool occupied;
varying vec2 room_uv;
varying flat float seed;
varying flat float furnishing;
varying float angle;
varying flat float residential;

void vertex() {
	// Bay centers and floor pitch match tools/baku/props.js, in house-local units.
	bool side = abs(NORMAL.x) > 0.5;
	float pitch = (side ? 4.68 : 6.30) * 0.253;
	float lateral = side ? VERTEX.z : VERTEX.x;
	float bay = round(lateral / pitch - (side ? 0.5 : 0.0)) + (side ? 0.5 : 0.0);
	float floor_id = round((-VERTEX.y - 1.867) / 2.25);
	vec2 span = floor_id == 0.0 ? vec2(0.97,1.25) : vec2(0.83,1.12);
	room_uv = vec2(lateral - bay*pitch, -VERTEX.y - 1.867 - floor_id*2.25) / span + 0.5;
	residential = float(floor_id >= 0.0 && floor_id <= 5.0);
	seed = room_seed(vec2(bay*17.0,floor_id*9.0) + floor(MODEL_MATRIX[3].xz*7.0) + round(NORMAL.xz)*3.0);
	furnishing = fract((bay + 1.0 + floor_id) / 3.0 + MODEL_MATRIX[3].x * 0.079 + 0.18);
	vec3 eye = normalize((CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz) * mat3(MODEL_MATRIX));
	angle = side ? eye.z : eye.x;
}

void fragment() {
	float aa = clamp(0.58*length(fwidth(room_uv)),0.008,0.19);
	float on = occupied ? 1.0 : smoothstep(0.70,0.76,seed + 0.05*sin(TIME*0.17+seed*80.0));
	float lit = on * night * residential;
	ALBEDO = mix(occupied ? vec3(0.71,0.60,0.45) : vec3(0.39,0.52,0.56),vec3(0.07,0.11,0.16),night);
	float diagonal = room_uv.y + 0.53*room_uv.x + 0.19*angle;
	float sheen = smoothstep(0.38,0.42,diagonal) - smoothstep(0.54,0.58,diagonal);
	ALBEDO *= 1.11 - 0.29*room_uv.y;
	ALBEDO += vec3(0.105,0.155,0.18)*sheen*(1.0-night)*residential;
	ROUGHNESS = 0.27;
	SPECULAR = 0.34;
	EMISSION = vec3(0.0);
	if (lit > 0.001) {
		EMISSION = apartment(room_uv,seed,aa,angle,TIME,furnishing) * lit * 1.22;
	}
	float edge = 1.0 - snow_cover * (0.105 + 0.035*sin(room_uv.x*8.0 + seed*16.0));
	float frost = smoothstep(edge-aa, edge+aa, room_uv.y) * residential * snow_cover;
	ALBEDO = mix(ALBEDO, vec3(0.84,0.93,1.0), frost);
	EMISSION *= 1.0 - frost;
}
