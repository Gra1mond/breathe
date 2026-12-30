shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint : source_color;
uniform float loss;
uniform float snow_cover = 0.0;
uniform vec3 snow_tint : source_color;

// Keep drift edges anchored to the roofs as the camera turns.
float drift(vec2 p) {
	return 0.5 + 0.19*sin(p.x*1.7 + sin(p.y*2.7)) + 0.15*cos(p.y*3.1 + sin(p.x*3.2))
		+ 0.09*sin(dot(p, vec2(6.7, 5.3))) + 0.045*cos(dot(p, vec2(16.1, -8.7)));
}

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
	if (snow_cover > 0.0) {
		// Adjacent pixels across a silhouette don't belong to the same roof.
		float jump = fwidth(depth) / max(depth, 0.000001);
		float continuous = 1.0 - smoothstep(5.0, 12.0, jump * VIEWPORT_SIZE.y);
		vec3 n = normalize(cross(dFdy(world), dFdx(world)));
		float slope = smoothstep(0.52, 0.89, n.y) * continuous;
		// The playable slab has its own displaced snow mesh.
		if (world.y > -0.02 && world.y < 0.45 && abs(world.x) < 8.0 && abs(world.z - 0.4) < 5.2) {
			slope = 0.0;
		}
		float roofs = smoothstep(-16.0, -11.0, world.y) * smoothstep(0.9, 1.3, length(p.xyz/p.w));
		float patch = drift(world.xz);
		float coat = smoothstep(patch - 0.12, patch + 0.12, snow_cover * 1.2 - 0.1);
		float snow = 0.84 * slope * roofs * coat * (1.0 - ALPHA);
		vec3 ice = snow_tint * (1.01 - 0.14 * patch);
		ice += vec3(0.01, 0.03, 0.06) * (1.0 - patch);
		ALBEDO = (ice * snow + tint * ALPHA) / max(0.0001, snow + ALPHA);
		ALPHA += snow;
	}
}
