extends Node3D

const GUARD_BRONZE := preload("res://game/world/guard_bronze.svg")
const GUARD_PEACH := preload("res://game/world/guard_peach.svg")
const VENT := preload("res://game/models/vent.glb")
const KIOSK := preload("res://game/models/kiosk.glb")
const BRIDGE := preload("res://game/models/bridge.glb")
const HOUSE := preload("res://game/models/house.glb")
const CLOUD_PUFF := preload("res://game/world/cloud_puff.svg")
const CLOUD_STREAK := preload("res://game/world/cloud_streak.svg")
const SUN_ART := preload("res://game/world/cartoon_sun.svg")

const ROOF_EDGE := -4.8
const BRIDGE_X := 4.2
const BRIDGE_WIDTH := 1.8
const LANDING_EDGE := -8.4
const BRIDGE_CENTER := (ROOF_EDGE + LANDING_EDGE) * 0.5
const BRIDGE_LENGTH := ROOF_EDGE - LANDING_EDGE + 0.08
const STREET_Y := -18.0
const HOUSE_BASE_DEPTH := 17.81
const SUN_DIRECTION := Vector3(0.60, 0.44, -1.0)
const HOUSE_FINISH := [&"Apricot stucco", &"Peach stonework", &"Baked clay stucco shadow", &"Warm amber rooftop"]

const INK := Color("29364c")
const CREAM := Color("fff2d9")
const MINT := Color("8be1ce")
const CORAL := Color("df7e71")
const DARK_TEAL := Color("326369")
const EDGE := Color("8ea4b0")

var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _cube := BoxMesh.new()
var _gate: StaticBody3D
var _gate_art: Node3D
var _bridge_art: Node3D
var _bridge_floor: StaticBody3D
var _opening := false
var _awning_hem: Node3D
var _air_readout: Label3D
var _wind_time := 0.0
var _air := 100.0
var _sky: ProceduralSkyMaterial
var _environment: Environment
var _sun: DirectionalLight3D
var _sun_art: Sprite3D
var _cloud_layers: Array[Node3D] = []
var _guards: Array[Sprite3D] = []
var _house_materials: Dictionary[StandardMaterial3D, Color] = {}


func _ready() -> void:
	_build_roof()
	_build_shop()
	_build_air_board()
	_build_bridge_panel()
	var crossing_house := _build_crossing()
	_build_city(crossing_house)
	_build_vents()
	_build_light()
	_build_sky_art()
	_apply_air()


func set_air(value: float) -> void:
	# At 60 Hz the world loses far less than one displayed hundredth per frame.
	# Do not invalidate the sky and all facade materials until that digit changes.
	var percent := snappedf(clampf(value, 10.0, 100.0), 0.01)
	if _air == percent:
		return
	_air = percent
	if is_node_ready():
		_apply_air()


func open_bridge() -> void:
	if _opening:
		return
	_opening = true
	var motion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(_bridge_art, "position:z", BRIDGE_CENTER, 0.63)
	motion.tween_property(_bridge_art, "position:y", 0.0, 0.16)
	motion.parallel().tween_property(_gate_art, "position:y", -1.16, 0.16)
	motion.tween_callback(_finish_crossing)


func _finish_crossing() -> void:
	_gate.hide()
	_gate.collision_layer = 0
	_bridge_floor.collision_layer = 1


func _apply_air() -> void:
	var loss := (100.0 - _air) / 90.0
	var displayed := "%.2f%%" % _air
	if _air_readout.text != displayed:
		_air_readout.text = displayed
	_sun.light_color = Color("f4dfbf").lerp(Color("adc3eb"), loss)
	_sun.light_energy = lerpf(0.59, 0.21, loss)
	_environment.ambient_light_color = Color("d6deef").lerp(Color("aab6cf"), loss)
	_environment.ambient_light_energy = lerpf(0.59, 0.30, loss)
	_sky.sky_top_color = Color("5289b4").lerp(Color("535f72"), loss)
	_sky.sky_horizon_color = Color("a4c2d1").lerp(Color("a1aab6"), loss)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = Color("82afc3").lerp(Color("5a6678"), loss)
	_environment.fog_light_color = _sky.sky_horizon_color
	_environment.fog_density = lerpf(0.004, 0.017, loss)
	_sun_art.modulate = Color("e8e0d4").lerp(Color(0.83, 0.88, 1.0, 0.32), loss)
	var cloud_tint := Color("e0e6f0").lerp(Color("a3acbf"), loss)
	for layer in _cloud_layers:
		for cloud: Sprite3D in layer.get_children():
			cloud.modulate = cloud_tint
	for material in _house_materials:
		var color := _house_materials[material]
		var gray := color.get_luminance()
		var dim := Color(gray * 0.86, gray * 0.95, gray)
		material.albedo_color = color.lerp(dim, loss * 0.84)


func _process(delta: float) -> void:
	_wind_time = fmod(_wind_time + delta, TAU * 10.0)
	var gust := 0.5 + 0.5 * sin(_wind_time * 0.7)
	_awning_hem.rotation.x = sin(_wind_time * 2.6) * (0.05 + 0.19 * gust)
	# Move entire layers around the skyline so no cloud pops on a wrap boundary.
	_cloud_layers[0].rotation.y = fposmod(_cloud_layers[0].rotation.y - delta * 0.013, TAU)
	_cloud_layers[1].rotation.y = fposmod(_cloud_layers[1].rotation.y - delta * 0.007, TAU)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		for guard in _guards:
			var offset := camera.global_position - guard.global_position
			if Vector2(offset.x, offset.z).length_squared() > 0.000001:
				guard.global_rotation.y = atan2(offset.x, offset.z)


func _build_roof() -> void:
	var roof := _group(self, "Roof", Vector3.ZERO)
	_solid(roof, "Floor", Vector3(0, -0.24, 0.4), Vector3(16, 0.48, 10.4), Color("e9aa91"))
	_box(roof, Vector3(0, -9.2, 0.4), Vector3(15.7, 17.5, 10.1), Color("ec9c81"))
	var ground := _box(roof, Vector3(0, STREET_Y - 0.20, 0), Vector3(800, 0.4, 800), Color("82a9b8"))
	var ground_material := ground.material_override as StandardMaterial3D
	ground_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-5.25, -2.63, 0.0, 2.63, 5.25]:
		_box(roof, Vector3(x, 0.001, 0.4), Vector3(0.022, 0.002, 10.12), Color("cb9d8b"))
	for z in [-2.2, 0.4, 3.0]:
		_box(roof, Vector3(0, 0.003, z), Vector3(15.65, 0.002, 0.023), Color("cb9d8b"))
	_rail(roof, Vector3(-7.9, 0, 0.4), 10.4, true)
	_rail(roof, Vector3(7.9, 0, 0.4), 10.4, true)
	_rail(roof, Vector3(0, 0, 5.5), 16)
	var left := BRIDGE_X - BRIDGE_WIDTH * 0.5
	var right := BRIDGE_X + BRIDGE_WIDTH * 0.5
	_rail(roof, Vector3((left - 8.0) * 0.5, 0, ROOF_EDGE + 0.1), left + 8.0)
	_rail(roof, Vector3((right + 8.0) * 0.5, 0, ROOF_EDGE + 0.1), 8.0 - right)
	_gate = _body(roof, "Gate", Vector3(BRIDGE_X, 0, ROOF_EDGE + 0.1))
	_shape(_gate, Vector3(0, 0.55, 0), Vector3(BRIDGE_WIDTH, 1.1, 0.15))
	_gate_art = _group(_gate, "GateArt", Vector3.ZERO)
	_box(_gate_art, Vector3(0, 0.53, 0), Vector3(BRIDGE_WIDTH, 0.42, 0.14), INK)
	_box(_gate_art, Vector3(0, 0.76, 0), Vector3(BRIDGE_WIDTH, 0.075, 0.19), CORAL)
	for i in 5:
		var stripe := _box(_gate_art, Vector3(-0.68 + i * 0.34, 0.53, 0.076),
			Vector3(0.105, 0.42, 0.012), CREAM)
		stripe.rotation.z = -0.35
	for side in [-1.0, 1.0]:
		_box(_gate_art, Vector3(side * 0.83, 0.45, 0), Vector3(0.12, 0.9, 0.15), INK)


func _build_shop() -> void:
	var shop := _group(self, "AirKiosk", Vector3(-2.65, 0, -2.75))
	var counter := _body(shop, "Counter", Vector3.ZERO, "sell")
	_shape(counter, Vector3(0, 0.6, 0.05), Vector3(3.28, 1.2, 0.82))
	var model := KIOSK.instantiate() as Node3D
	shop.add_child(model)
	_awning_hem = model.get_node("CanvasHem") as Node3D
	_letter(counter, "ПРИЁМ ВОЗДУХА", Vector3(0, 0.62, 0.458), 64, 0.0035, CREAM)
	var back := _body(shop, "KioskBack", Vector3(0, 0.47, -0.91))
	_shape(back, Vector3.ZERO, Vector3(3.15, 0.94, 0.14))
	_add_guard(shop, -0.69, 0.0, GUARD_BRONZE, 2.26)
	_add_guard(shop, 0.69, 0.08, GUARD_PEACH, 2.32)


func _add_guard(shop: Node3D, x: float, lift: float, texture: Texture2D, height: float) -> void:
	var body := _body(shop, "Vendor", Vector3(x, 0, -0.3), "sell")
	_shape(body, Vector3(0, 1.43 + lift, 0), Vector3(1.19, 0.7, 0.54))
	_shape(body, Vector3(0, 1.94 + lift, 0.12), Vector3(0.52, 0.56, 0.48))
	var guard := Sprite3D.new()
	guard.name = "Illustration"
	guard.texture = texture
	guard.pixel_size = height / texture.get_height()
	guard.position.y = height * 0.5 - 0.025
	guard.double_sided = false
	guard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	guard.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	guard.alpha_scissor_threshold = 0.42
	guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(guard)
	_guards.append(guard)


func _build_air_board() -> void:
	var board := _body(self, "AirBoard", Vector3(0.85, 0, -3.23))
	_shape(board, Vector3(0, 1.73, -0.06), Vector3(1.61, 1.11, 0.25))
	_shape(board, Vector3(0, 0.62, -0.06), Vector3(0.22, 1.24, 0.31))
	_box(board, Vector3(0, 0.09, -0.06), Vector3(0.58, 0.18, 0.48), INK)
	_box(board, Vector3(0, 0.65, -0.06), Vector3(0.21, 1.18, 0.24), DARK_TEAL)
	_box(board, Vector3(0, 1.73, -0.06), Vector3(1.61, 1.11, 0.21), CREAM)
	_box(board, Vector3(0, 1.73, 0.05), Vector3(1.49, 0.99, 0.04), INK)
	_letter(board, "ВОЗДУХ В МИРЕ", Vector3(0, 2.035, 0.076), 56, 0.00245, CREAM)
	_air_readout = _letter(board, "100.00%", Vector3(0, 1.708, 0.076), 96, 0.0031, MINT)
	_box(board, Vector3(0, 1.373, 0.076), Vector3(1.14, 0.023, 0.015), DARK_TEAL)
	for tick in 5:
		_box(board, Vector3(-0.52 + tick * 0.26, 1.373, 0.086), Vector3(0.035, 0.04, 0.013), MINT)


func _build_bridge_panel() -> void:
	var panel := _body(self, "BridgePanel", Vector3(5.35, 0, -4.12), "bridge")
	_shape(panel, Vector3(0, 1.49, 0), Vector3(1.22, 0.93, 0.22))
	_shape(panel, Vector3(0, 0.55, 0), Vector3(0.38, 1.10, 0.34))
	_box(panel, Vector3(0, 0.06, 0), Vector3(0.64, 0.12, 0.5), INK)
	_box(panel, Vector3(0, 0.61, 0), Vector3(0.23, 1.13, 0.24), DARK_TEAL)
	_box(panel, Vector3(0, 1.49, 0), Vector3(1.22, 0.93, 0.22), INK)
	_box(panel, Vector3(0, 1.49, 0.112), Vector3(1.1, 0.8, 0.034), CORAL)
	_box(panel, Vector3(0, 1.637, 0.136), Vector3(0.83, 0.4, 0.021), INK)
	_box(panel, Vector3(0, 1.566, 0.153), Vector3(0.66, 0.042, 0.014), CREAM)
	for side in [-1.0, 1.0]:
		_box(panel, Vector3(side * 0.184, 1.65, 0.153), Vector3(0.032, 0.24, 0.014), CREAM)
		_beam(panel, Vector3(side * 0.3, 1.566, 0.153), Vector3(side * 0.184, 1.765, 0.153), 0.021, CREAM)
		_beam(panel, Vector3(side * 0.184, 1.765, 0.153), Vector3(0, 1.637, 0.153), 0.021, CREAM)
	_letter(panel, "МОСТ", Vector3(0, 1.249, 0.135), 72, 0.0026, INK)


func _build_crossing() -> Node3D:
	var crossing := _group(self, "Crossing", Vector3.ZERO)
	_bridge_floor = _body(crossing, "BridgeFloor", Vector3(BRIDGE_X, -0.10, BRIDGE_CENTER))
	_shape(_bridge_floor, Vector3.ZERO, Vector3(BRIDGE_WIDTH, 0.2, BRIDGE_LENGTH))
	_bridge_floor.collision_layer = 0
	_bridge_art = _group(crossing, "RetractableDeck", Vector3(BRIDGE_X, -0.51, -2.93))
	_bridge_art.add_child(BRIDGE.instantiate())
	for side in [-1.0, 1.0]:
		_box(crossing, Vector3(BRIDGE_X + side * 0.98, -0.12, ROOF_EDGE - 0.11),
			Vector3(0.17, 0.25, 0.55), INK)
	var neighbor := _group(crossing, "Neighbor", Vector3(5.0, 0, LANDING_EDGE - 2.5))
	var landing := _body(neighbor, "Landing", Vector3.ZERO)
	_shape(landing, Vector3(0, -0.22, 0), Vector3(6.6, 0.44, 5))
	var house := HOUSE.instantiate() as Node3D
	house.name = "ReferenceHouse"
	neighbor.add_child(house)
	_rail(neighbor, Vector3(-3.2, 0, 0), 5.0, true)
	_rail(neighbor, Vector3(3.2, 0, 0), 5.0, true)
	_rail(neighbor, Vector3(0, 0, -2.4), 6.4)
	_rail(neighbor, Vector3(-2.45, 0, 2.4), 1.5)
	_rail(neighbor, Vector3(1.65, 0, 2.4), 3.1)
	return house


func _build_city(crossing_house: Node3D) -> void:
	var backdrop := _group(self, "CityBackdrop", Vector3.ZERO)
	_build_backdrop_wall(backdrop)
	var shared: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
	_paint_house(crossing_house, [], shared)
	_backdrop_house(backdrop, "RoseHouse", Vector3(-23.0, 2.0, -24.5), Vector2(1.41, 1.16), -0.20,
		[Color("ed9188"), Color("ffc0a4"), Color("c16768"), Color("d58a91")], shared)
	_backdrop_house(backdrop, "SageHouse", Vector3(-1.3, 7.8, -29.7), Vector2(1.09, 1.12), 0.20,
		[Color("88c9ae"), Color("c8dfbf"), Color("63958c"), Color("88afb4")], shared)
	_backdrop_house(backdrop, "PeachHouse", Vector3(20.0, 5.0, -28.0), Vector2(1.40, 1.21), 0.16,
		[Color("f1b485"), Color("ffe0b7"), Color("c68978"), Color("d9a98d")], shared)


func _build_backdrop_wall(parent: Node3D) -> void:
	# A painted band of masonry at street level, not another playable barrier.
	var wall := _group(parent, "BackdropWall", Vector3(0, 0, -49.0))
	_backdrop_box(wall, Vector3(0, -6.5, 0), Vector3(142, 23, 1.2), Color("788698"))
	_backdrop_box(wall, Vector3(0, 5.05, 0), Vector3(142.4, 0.70, 1.65), Color("9ba5af"))
	_backdrop_box(wall, Vector3(0, 4.19, 0.37), Vector3(142.1, 0.34, 0.60), Color("627586"))
	_backdrop_box(wall, Vector3(0, -0.1, 0.40), Vector3(142.1, 0.24, 0.60), Color("8995a1"))
	for x in [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0, 60.0]:
		_backdrop_box(wall, Vector3(x, -6.5, 0.53), Vector3(0.82, 23, 0.55), Color("8e98a5"))


func _backdrop_box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var box := _box(parent, at, size, color)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _backdrop_house(parent: Node3D, title: String, at: Vector3, footprint: Vector2, yaw: float,
		palette: Array[Color], shared: Dictionary[StandardMaterial3D, StandardMaterial3D]) -> void:
	var house := HOUSE.instantiate() as Node3D
	house.name = title
	house.position = at
	house.scale = Vector3(footprint.x, (at.y - STREET_Y) / HOUSE_BASE_DEPTH, footprint.y)
	house.rotation.y = yaw
	parent.add_child(house)
	_paint_house(house, palette, shared)
	for model: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paint_house(house: Node3D, palette: Array[Color], shared: Dictionary[StandardMaterial3D, StandardMaterial3D]) -> void:
	for model: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		for surface in model.mesh.get_surface_count():
			var source := model.mesh.surface_get_material(surface) as StandardMaterial3D
			var base := source.albedo_color
			var paint: StandardMaterial3D
			var index := -1 if palette.is_empty() else HOUSE_FINISH.find(source.resource_name)
			if index >= 0:
				base = palette[index]
				paint = source.duplicate() as StandardMaterial3D
			else:
				if not shared.has(source):
					shared[source] = source.duplicate() as StandardMaterial3D
				paint = shared[source]
			if not _house_materials.has(paint):
				_house_materials[paint] = base
				paint.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				paint.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			model.set_surface_override_material(surface, paint)


func _build_sky_art() -> void:
	var sky_art := _group(self, "SkyIllustrations", Vector3.ZERO)
	_sun_art = _sky_sprite(sky_art, "CartoonSun", SUN_ART, SUN_DIRECTION.normalized() * 105.0, 18.0)
	_sun_art.render_priority = -1
	# Two distances and angular speeds give the sky subtle parallax without crossing the playable roof.
	var near_clouds := _group(sky_art, "NearClouds", Vector3.ZERO)
	var far_clouds := _group(sky_art, "FarClouds", Vector3.ZERO)
	_cloud_layers.assign([near_clouds, far_clouds])
	_sky_sprite(near_clouds, "WestPuff", CLOUD_PUFF, Vector3(-43, 23, -72), 28.0)
	_sky_sprite(near_clouds, "EastStreak", CLOUD_STREAK, Vector3(32, 16, -80), 23.0)
	_sky_sprite(near_clouds, "BackPuff", CLOUD_PUFF, Vector3(28, 25, 81), 30.0).flip_h = true
	_sky_sprite(far_clouds, "HighStreak", CLOUD_STREAK, Vector3(-18, 64, -129), 31.0)
	_sky_sprite(far_clouds, "EastPuff", CLOUD_PUFF, Vector3(105, 31, -107), 36.0).flip_h = true
	_sky_sprite(far_clouds, "WestStreak", CLOUD_STREAK, Vector3(-125, 45, 24), 38.0).flip_h = true
	_sky_sprite(far_clouds, "SouthStreak", CLOUD_STREAK, Vector3(51, 20, 116), 27.0)
	_sky_sprite(far_clouds, "LowWestStreak", CLOUD_STREAK, Vector3(-85, 29, -81), 22.0)
	_sky_sprite(far_clouds, "CenterPuff", CLOUD_PUFF, Vector3(4, 35, -109), 19.0).flip_h = true
	_sky_sprite(far_clouds, "HighEastStreak", CLOUD_STREAK, Vector3(71, 76, -120), 26.0)
	_sky_sprite(far_clouds, "FarWestPuff", CLOUD_PUFF, Vector3(-106, 54, -111), 33.0)
	_sky_sprite(near_clouds, "NorthwestStreak", CLOUD_STREAK, Vector3(-86, 24, 45), 24.0)
	_sky_sprite(near_clouds, "SoutheastPuff", CLOUD_PUFF, Vector3(90, 29, 38), 29.0)


func _sky_sprite(parent: Node3D, title: String, art: Texture2D, at: Vector3, width: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = title
	sprite.texture = art
	sprite.pixel_size = width / art.get_width()
	sprite.position = at
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.double_sided = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)
	return sprite


func _build_light() -> void:
	var node := WorldEnvironment.new()
	node.name = "CityEnvironment"
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = Sky.new()
	_environment.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	_environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 0.0
	_sky.sky_curve = 0.38
	_environment.sky.sky_material = _sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	_environment.fog_sky_affect = 0.0
	node.environment = _environment
	add_child(node)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.basis = Basis.looking_at(-SUN_DIRECTION)
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_sun.shadow_enabled = true
	_sun.shadow_opacity = 0.82
	_sun.shadow_blur = 1.4
	_sun.light_angular_distance = 1.6
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 24.0
	add_child(_sun)


func _build_vents() -> void:
	var vents := _group(self, "Ventilation", Vector3.ZERO)
	for at in [Vector3(-5.6, 0, 0.15), Vector3(6.6, 0, 1.7)]:
		var vent := _body(vents, "Vent", at)
		_shape(vent, Vector3(0, 0.62, 0), Vector3(1.22, 1.24, 0.98))
		vent.add_child(VENT.instantiate())


func _letter(parent: Node3D, text: String, at: Vector3, size: int, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.position = at
	parent.add_child(label)
	return label


func _beam(parent: Node3D, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var segment := _box(parent, (from + to) * 0.5, Vector3(width, from.distance_to(to), width), color)
	segment.quaternion = Quaternion(Vector3.UP, from.direction_to(to))


func _rail(parent: Node3D, at: Vector3, length: float, sideways := false) -> StaticBody3D:
	var body := _body(parent, "Guardrail", at)
	if sideways:
		body.rotation.y = PI * 0.5
	_shape(body, Vector3(0, 0.56, 0), Vector3(length, 1.12, 0.13))
	_box(body, Vector3(0, 1.08, 0), Vector3(length, 0.09, 0.12), INK)
	_box(body, Vector3(0, 1.126, 0), Vector3(length, 0.014, 0.085), EDGE)
	_box(body, Vector3(0, 0.57, 0), Vector3(length, 0.05, 0.055), INK)
	_box(body, Vector3(0, 0.075, 0), Vector3(length, 0.15, 0.22), Color("c48979"))
	var spans := ceili(length / 2.1)
	for index in range(spans + 1):
		var x := lerpf(-length * 0.5 + 0.04, length * 0.5 - 0.04, float(index) / spans)
		_box(body, Vector3(x, 0.55, 0), Vector3(0.075, 1.08, 0.095), INK)
	return body


func _group(parent: Node3D, title: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = at
	parent.add_child(node)
	return node


func _body(parent: Node3D, title: String, at: Vector3, interaction := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	body.position = at
	body.collision_layer = 1 if interaction.is_empty() else 2
	body.collision_mask = 0
	if not interaction.is_empty():
		body.set_meta("interaction", interaction)
	parent.add_child(body)
	return body


func _shape(parent: CollisionObject3D, at: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = at
	parent.add_child(collider)


func _solid(parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color) -> void:
	var body := _body(parent, title, at)
	_shape(body, Vector3.ZERO, size)
	_box(body, Vector3.ZERO, size, color)


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.83
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_materials[color] = material
	return _materials[color]


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return _mesh(parent, _cube, at, size, color)


func _mesh(parent: Node3D, geometry: Mesh, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = geometry
	model.position = at
	model.scale = size
	model.material_override = _material(color)
	parent.add_child(model)
	return model
