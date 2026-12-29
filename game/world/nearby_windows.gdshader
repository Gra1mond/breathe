shader_type spatial;
render_mode unshaded;
#include "res://game/world/room.gdshaderinc"
uniform float night;
varying flat float seed;
void vertex(){
	vec3 pos = MODEL_MATRIX[3].xyz;
	seed = room_seed(pos.xy * vec2(15.1,7.33) + pos.z*11.54);
}
void fragment(){
	float angle = dot(VIEW,normalize((VIEW_MATRIX*MODEL_MATRIX)[0].xyz));
	vec3 glass = mix(vec3(0.19,0.36,0.43),vec3(0.56,0.72,0.73),seed*0.52+0.38*(1.-UV.y));
	float diagonal = UV.y + UV.x*0.52 + angle*0.22;
	glass += (smoothstep(0.34,0.37,diagonal)-smoothstep(0.54,0.57,diagonal))*vec3(0.14,0.16,0.15);
	if(seed > 0.83) glass = mix(glass,vec3(0.99,0.76,0.47),0.74);
	vec3 dark = vec3(0.055,0.098,0.18)+seed*vec3(0.09,0.12,0.16);
	float aa=clamp(0.58*length(fwidth(UV)),0.008,0.19);
	if(seed > 0.43) dark = apartment(UV, seed, aa, angle, TIME, fract(seed*31.4))*1.28;
	ALBEDO=mix(glass,dark,night);
}
