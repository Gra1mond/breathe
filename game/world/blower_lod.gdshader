shader_type spatial;
render_mode cull_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform bool close_mesh;
varying flat float blend;

void vertex() {
	blend = smoothstep(1.6, 2.4, distance(NODE_POSITION_WORLD, CAMERA_POSITION_WORLD));
}

void fragment() {
	// Complementary pixel masks keep both opaque surfaces depth-tested.
	float threshold = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
	if ((threshold < blend) == close_mesh) {
		discard;
	}
	ALBEDO = texture(paint, UV).rgb;
	ROUGHNESS = 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
