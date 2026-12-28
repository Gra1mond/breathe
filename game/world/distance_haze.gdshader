shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint : source_color;
uniform float loss;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0,mix(CLIP_SPACE_FAR,1.0,depth),1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(p.xyz / max(p.w,0.00001),1.0)).xyz;
	float distance_xz = length(world.xz - CAMERA_POSITION_WORLD.xz);
	float bank = 3.0*sin(world.x*0.135 + TIME*0.037) + 2.1*cos(world.z*0.18 + TIME*0.042);
	float level = 1.0 - smoothstep(-8.0,25.0,world.y + bank);
	float fog = smoothstep(42.0 - 6.0*loss,102.0,distance_xz + level*11.0 + bank);
	ALBEDO = tint;
	ALPHA = depth > 0.000001 ? fog * (0.66 + level*0.23) : 0.0;
}
