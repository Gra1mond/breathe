extends RefCounted
## Seamless painted masonry. All materials share the same mipmapped maps.
const SIZE := 128
var albedo: ImageTexture
var normal: ImageTexture
var surface: ImageTexture


func _init() -> void:
	var color := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_L8)
	var orm := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11719
	var tones := PackedFloat32Array()
	for i in 32:
		tones.append(rng.randf_range(-0.035, 0.035))
	for y in SIZE:
		var row := y >> 4
		for x in SIZE:
			var u := (x + (row % 2) * 16) % SIZE
			var edge := mini(mini(u % 32, 31 - u % 32), mini(y % 16, 15 - y % 16))
			var face := smoothstep(0.0, 2.0, edge)
			var grain := rng.randf_range(-0.023, 0.023)
			var tone := tones[row * 4 + (u >> 5)]
			var value := 0.86 + face * (0.09 + tone) + grain
			color.set_pixel(x, y, Color(value, value, value))
			height.set_pixel(x, y, Color(0.32 + face*0.32 + grain*1.6, 0, 0))
			# Ambient occlusion, roughness, metallic.
			orm.set_pixel(x, y, Color(0.79 + 0.21*face, 0.93 - 0.17*face + 2.0*grain + tone, 0.0))
	height.bump_map_to_normal_map(1.35)
	for map in [color, height, orm]:
		map.generate_mipmaps(map == height)
	albedo = ImageTexture.create_from_image(color)
	normal = ImageTexture.create_from_image(height)
	surface = ImageTexture.create_from_image(orm)


func apply(paint: StandardMaterial3D) -> void:
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE * 0.32
	paint.albedo_texture = albedo
	paint.normal_enabled = true
	paint.normal_texture = normal
	paint.normal_scale = 0.46
	paint.roughness_texture = surface
	paint.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	paint.roughness = 1.0
	paint.ao_enabled = true
	paint.ao_texture = surface
	paint.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	paint.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	paint.metallic_specular = 0.26
