shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "res://game/world/vapor.gdshaderinc"
varying float phase;

void vertex() {
	float scale = length(MODEL_MATRIX[0].xyz);
	vec4 at = MODEL_MATRIX[3];
	phase = INSTANCE_CUSTOM.y * 6.28 + at.x * 0.77;
	at.x += 0.12 * scale * sin(phase + TIME*1.1);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*scale,
		INV_VIEW_MATRIX[1]*scale, INV_VIEW_MATRIX[2], at);
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	ALBEDO = vec3(0.79,0.85,0.91);
	EMISSION = vec3(0.095,0.121,0.165);
	ALPHA = COLOR.a * vapor_density(p,phase) * (1.0-smoothstep(0.68,1.0,dot(p,p)));
}
