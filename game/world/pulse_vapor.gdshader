shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

#include "res://game/world/vapor.gdshaderinc"
uniform float opacity;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*scale.x,
		INV_VIEW_MATRIX[1]*scale.y,INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = dot(p,p);
	ALBEDO = mix(vec3(0.96,1.0,1.0),vec3(0.34,0.88,0.98),smoothstep(0.0,1.0,r));
	ALPHA = opacity * 0.91 * vapor_density(p,TIME*2.6 + MODEL_MATRIX[3].y) * (1.0 - smoothstep(0.76,1.0,r));
}
