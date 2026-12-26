extends Node3D

const ROOF_EDGE := -4.8
const BRIDGE_X := 4.2
const BRIDGE_WIDTH := 1.8
const LANDING_EDGE := -8.4
const BRIDGE_CENTER := (ROOF_EDGE + LANDING_EDGE) * 0.5
const BRIDGE_LENGTH := ROOF_EDGE - LANDING_EDGE + 0.08

const INK := Color("293e55")
const CREAM := Color("fff2d9")
const MINT := Color("8be1ce")
const CORAL := Color("e77567")
const DARK_TEAL := Color("22565f")

var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _cube := BoxMesh.new()
var _oval := SphereMesh.new()
var _drum := CylinderMesh.new()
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
var _city_colors: Dictionary[Color, StandardMaterial3D] = {}


func _ready() -> void:
	_oval.radial_segments = 20
	_oval.rings = 10
	_drum.radial_segments = 20
	_drum.rings = 1
	_build_roof()
	_build_shop()
	_build_air_board()
	_build_bridge_panel()
	_build_crossing()
	_build_vents()
	_build_city()
	_build_light()
	_apply_air()


func set_air(value: float) -> void:
	var percent := clampf(value, 10.0, 100.0)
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
	_sun.light_color = Color("ffdfae").lerp(Color("adc3eb"), loss)
	_sun.light_energy = lerpf(0.96, 0.25, loss)
	_environment.ambient_light_color = Color("c9e7ff").lerp(Color("aab6cf"), loss)
	_environment.ambient_light_energy = lerpf(0.45, 0.32, loss)
	_sky.sky_top_color = Color("549ed4").lerp(Color("535f72"), loss)
	_sky.sky_horizon_color = Color("e1f3ed").lerp(Color("a1aab6"), loss)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = Color("aabec0").lerp(Color("5a6678"), loss)
	_environment.fog_light_color = _sky.sky_horizon_color
	_environment.fog_density = lerpf(0.005, 0.016, loss)
	for color in _city_colors:
		var gray := color.get_luminance()
		var dim := Color(gray * 0.86, gray * 0.95, gray)
		_city_colors[color].albedo_color = color.lerp(dim, loss * 0.84)


func _process(delta: float) -> void:
	_wind_time = fmod(_wind_time + delta, TAU * 10.0)
	var gust := 0.5 + 0.5 * sin(_wind_time * 0.7)
	_awning_hem.rotation.x = sin(_wind_time * 2.6) * (0.05 + 0.19 * gust)


func _build_roof() -> void:
	var roof := _group(self, "Roof", Vector3.ZERO)
	_solid(roof, "Floor", Vector3(0, -0.24, 0.4), Vector3(16, 0.48, 10.4), Color("e8b798"))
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
	_box(counter, Vector3(0, 0.47, 0.04), Vector3(3.15, 0.94, 0.72), DARK_TEAL)
	_box(counter, Vector3(0, 0.09, 0.41), Vector3(3.22, 0.16, 0.04), INK)
	_box(counter, Vector3(0, 1.13, 0.05), Vector3(3.28, 0.14, 0.82), CREAM)
	_box(counter, Vector3(0, 1.025, 0.47), Vector3(3.2, 0.055, 0.038), CORAL)
	for side in [-1.0, 1.0]:
		_box(counter, Vector3(side * 1.45, 0.55, 0.42), Vector3(0.15, 0.8, 0.07), Color("39757a"))
		_box(shop, Vector3(side * 1.52, 1.55, -0.95), Vector3(0.105, 3.1, 0.13), INK)
		_box(shop, Vector3(side * 1.52, 2.63, -0.3), Vector3(0.09, 0.075, 1.38), INK)
	_box(counter, Vector3(0, 0.62, 0.421), Vector3(2.49, 0.36, 0.08), INK)
	_letter(counter, "ПРИЁМ ВОЗДУХА", Vector3(0, 0.62, 0.466), 64, 0.0035, CREAM)
	_solid(shop, "KioskBack", Vector3(0, 0.47, -0.91), Vector3(3.15, 0.94, 0.14), DARK_TEAL)
	_vendor(shop, -0.69, 0.0, Color("cb885f"), Color("233348"), Color("5f473f"))
	_vendor(shop, 0.69, 0.08, Color("ebae82"), Color("354359"), Color("826052"))
	_build_awning(shop)


func _build_awning(shop: Node3D) -> void:
	_awning_hem = _group(shop, "CanvasHem", Vector3(0, 2.64, 0.63))
	const STRIPE := 0.34
	# Canvas profile in (depth, height), from back beam to the free edge.
	const PROFILE := [Vector2(-1.04, 3.06), Vector2(-0.49, 3.0),
		Vector2(0.08, 2.85), Vector2(0.63, 2.64)]
	for i in 10:
		var x := (i - 4.5) * STRIPE
		var color := CORAL if i % 2 == 0 else CREAM
		for section in PROFILE.size() - 1:
			var from: Vector2 = PROFILE[section]
			var to: Vector2 = PROFILE[section + 1]
			var center := (from + to) * 0.5
			var canvas := _box(shop, Vector3(x, center.y, center.x),
				Vector3(STRIPE, 0.035, from.distance_to(to) + 0.01), color)
			canvas.rotation.x = (from - to).angle() - PI
		_box(_awning_hem, Vector3(x, -0.041, 0), Vector3(STRIPE, 0.10, 0.034), color)
		_mesh(_awning_hem, _oval, Vector3(x, -0.085, 0), Vector3(STRIPE, 0.15, 0.034), color)
		_box(_awning_hem, Vector3(x, -0.089, 0.018), Vector3(STRIPE, 0.014, 0.008), color.darkened(0.13))


func _vendor(shop: Node3D, x: float, lift: float, skin: Color, coat: Color, hair: Color) -> void:
	var body := _body(shop, "Vendor", Vector3(x, 0, -0.3), "sell")
	_shape(body, Vector3(0, 1.43 + lift, 0), Vector3(1.19, 0.7, 0.54))
	_shape(body, Vector3(0, 1.94 + lift, 0.12), Vector3(0.52, 0.56, 0.48))
	_mesh(body, _oval, Vector3(0, 1.26 + lift, -0.02), Vector3(1.19, 0.97, 0.61), coat)
	_mesh(body, _oval, Vector3(0, 1.68 + lift, 0.07), Vector3(0.36, 0.28, 0.32), skin.darkened(0.14))
	_mesh(body, _oval, Vector3(0, 1.92 + lift, 0.118), Vector3(0.54, 0.57, 0.5), skin)
	_mesh(body, _oval, Vector3(0, 1.82 + lift, 0.246), Vector3(0.47, 0.28, 0.31), skin)
	_mesh(body, _oval, Vector3(0, 1.969 + lift, 0.358), Vector3(0.14, 0.12, 0.14), skin.lightened(0.09))
	_box(body, Vector3(0, 1.828 + lift, 0.4), Vector3(0.15, 0.013, 0.013), skin.darkened(0.45))
	_box(body, Vector3(0, 2.007 + lift, 0.369), Vector3(0.31, 0.02, 0.032), INK.darkened(0.4))
	for side in [-1.0, 1.0]:
		_mesh(body, _oval, Vector3(side * 0.261, 1.93 + lift, 0.135), Vector3(0.105, 0.15, 0.14), skin)
		_mesh(body, _oval, Vector3(side * 0.137, 2.004 + lift, 0.346), Vector3(0.194, 0.109, 0.078), INK.darkened(0.55))
		_box(body, Vector3(side * 0.153, 2.026 + lift, 0.384), Vector3(0.073, 0.013, 0.008), Color("5c7784"))
		_mesh(body, _oval, Vector3(side * 0.205, 2.048 + lift, 0.045), Vector3(0.142, 0.24, 0.26), hair)
		var collar := _box(body, Vector3(side * 0.084, 1.627 + lift, 0.265), Vector3(0.14, 0.19, 0.04), CREAM)
		collar.rotation.z = side * 0.52
		var lapel := _box(body, Vector3(side * 0.205, 1.484 + lift, 0.267), Vector3(0.16, 0.33, 0.055), coat.lightened(0.15))
		lapel.rotation.z = side * -0.69
	var tie := _box(body, Vector3(0, 1.494 + lift, 0.316), Vector3(0.083, 0.22, 0.032), DARK_TEAL)
	tie.rotation.z = 0.08 if lift > 0 else -0.06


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


func _build_crossing() -> void:
	var crossing := _group(self, "Crossing", Vector3.ZERO)
	_bridge_floor = _body(crossing, "BridgeFloor", Vector3(BRIDGE_X, -0.10, BRIDGE_CENTER))
	_shape(_bridge_floor, Vector3.ZERO, Vector3(BRIDGE_WIDTH, 0.2, BRIDGE_LENGTH))
	_bridge_floor.collision_layer = 0
	_bridge_art = _group(crossing, "RetractableDeck", Vector3(BRIDGE_X, -0.51, -2.93))
	_box(_bridge_art, Vector3(0, -0.115, 0), Vector3(BRIDGE_WIDTH, 0.19, BRIDGE_LENGTH), DARK_TEAL)
	for slat in 12:
		var step := BRIDGE_LENGTH / 12.0
		_box(_bridge_art, Vector3(0, -0.026, (slat - 5.5) * step),
			Vector3(BRIDGE_WIDTH - 0.13, 0.052, step - 0.022), CREAM if slat % 2 == 0 else Color("d9c4a6"))
	for side in [-1.0, 1.0]:
		_box(_bridge_art, Vector3(side * 0.865, -0.03, 0), Vector3(0.07, 0.085, BRIDGE_LENGTH), MINT)
		_box(crossing, Vector3(BRIDGE_X + side * 0.98, -0.12, ROOF_EDGE - 0.11),
			Vector3(0.17, 0.25, 0.55), INK)
	var neighbor := _group(crossing, "Neighbor", Vector3(5.0, 0, LANDING_EDGE - 2.5))
	_solid(neighbor, "Landing", Vector3(0, -0.22, 0), Vector3(6.6, 0.44, 5), Color("d8b5a1"))
	_box(neighbor, Vector3(0, -9.2, 0), Vector3(6.35, 17.52, 4.76), Color("649ea9"))
	_box(neighbor, Vector3(0, -0.49, 0), Vector3(6.5, 0.2, 4.92), Color("a6cdc5"))
	for level in 5:
		for bay in 4:
			var x := (bay - 1.5) * 1.44
			var y := -1.34 - level * 1.7
			_box(neighbor, Vector3(x, y, 2.39), Vector3(0.87, 0.93, 0.05), INK)
			_box(neighbor, Vector3(x, y, 2.423), Vector3(0.71, 0.77, 0.044), Color("a9d4cf"))
			_box(neighbor, Vector3(x, y - 0.43, 2.46), Vector3(0.95, 0.08, 0.18), CREAM)
	_rail(neighbor, Vector3(-3.2, 0, 0), 5.0, true)
	_rail(neighbor, Vector3(3.2, 0, 0), 5.0, true)
	_rail(neighbor, Vector3(0, 0, -2.4), 6.4)
	_rail(neighbor, Vector3(-2.45, 0, 2.4), 1.5)
	_rail(neighbor, Vector3(1.65, 0, 2.4), 3.1)
	var service := _group(neighbor, "VentSilhouette", Vector3(1.6, 0, -1.38))
	_box(service, Vector3(0, 0.39, 0), Vector3(1.35, 0.78, 0.9), DARK_TEAL)
	_mesh(service, _drum, Vector3(0.28, 0.98, 0), Vector3(0.45, 0.5, 0.45), Color("8eaeaf"))
	_mesh(service, _drum, Vector3(0.28, 1.27, 0), Vector3(0.59, 0.11, 0.59), INK)


func _build_light() -> void:
	var node := WorldEnvironment.new()
	node.name = "CityEnvironment"
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = Sky.new()
	_environment.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 10.0
	_sky.sun_curve = 0.09
	_environment.sky.sky_material = _sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	_environment.fog_sky_affect = 0.0
	node.environment = _environment
	add_child(node)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-49, -32, 0)
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.5
	_sun.light_angular_distance = 2.5
	_sun.directional_shadow_max_distance = 48.0
	add_child(_sun)


func _build_vents() -> void:
	var vents := _group(self, "Ventilation", Vector3.ZERO)
	for at in [Vector3(-5.6, 0, 0.15), Vector3(6.6, 0, 1.7)]:
		var vent := _body(vents, "Vent", at)
		_shape(vent, Vector3(0, 0.62, 0), Vector3(1.22, 1.24, 0.98))
		_box(vent, Vector3(0, 0.13, 0), Vector3(1.22, 0.26, 0.98), Color("ae837c"))
		_box(vent, Vector3(0, 0.44, 0), Vector3(1.06, 0.61, 0.83), Color("758d91"))
		_box(vent, Vector3(0, 0.43, 0.427), Vector3(0.87, 0.43, 0.035), INK)
		for j in 5:
			var slat := _box(vent, Vector3(0, 0.274 + j * 0.078, 0.455), Vector3(0.8, 0.039, 0.039), Color("aabfba"))
			slat.rotation.x = -0.3
		for side in [-1.0, 1.0]:
			var pipe := _mesh(vent, _drum, Vector3(side * 0.24, 0.86, -0.11), Vector3(0.26, 0.48, 0.26), Color("849b9d"))
			pipe.material_override.metallic = 0.38
			_mesh(vent, _drum, Vector3(side * 0.24, 1.132, -0.11), Vector3(0.34, 0.068, 0.34), INK)


func _build_city() -> void:
	var city := _group(self, "CityBackdrop", Vector3.ZERO)
	var batches: Dictionary[Color, Array] = {}
	const PALETTE := [Color("5eacb1"), Color("7fabc5"), Color("e8a68c"),
		Color("efc59f"), Color("71a7a4"), Color("c18f96")]
	# Staggered blocks: nearer roofs stay below the kiosk; taller silhouettes frame it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31129
	# Each side faces the roof. Wider outer rows fill the corners without overlapping.
	for side in 4:
		var facing := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var street: Dictionary[Color, Array] = {}
		for row in 4:
			var radius := 19.0 + row * 12.0
			var count := floori((radius - 4.0) / 7.2)
			for column in range(-count, count + 1):
				var x := column * 7.2 + rng.randf_range(-0.4, 0.4)
				var z := -radius + rng.randf_range(-0.6, 0.6)
				var w := rng.randf_range(4.4, 6.4)
				var d := rng.randf_range(5.0, 8.0)
				var top := rng.randf_range(-3.0, 5.0) + row * 2.5
				if side == 0 and row == 0 and absf(x) < 14.0:
					top = minf(top, -0.8)
				var color: Color = PALETTE[posmod(column + row * 2 + side, PALETTE.size())]
				_batch_building(street, x, z, w, d, top, color, row, (column + row) % 3 == 0)
		for color in street:
			if not batches.has(color):
				batches[color] = []
			for transform_in_street in street[color]:
				batches[color].append(facing * transform_in_street)
	for color in batches:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _cube
		var transforms: Array = batches[color]
		instances.instance_count = transforms.size()
		for i in transforms.size():
			instances.set_instance_transform(i, transforms[i])
		var model := MultiMeshInstance3D.new()
		model.multimesh = instances
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_city_colors[color] = material
		model.material_override = material
		city.add_child(model)
	_box(city, Vector3(0, -18.2, 0), Vector3(150, 0.4, 150), Color("687a80"))
	_box(city, Vector3(0, -9.2, 0.4), Vector3(15.7, 17.5, 10.1), Color("ce907b"))


func _batch_building(batches: Dictionary[Color, Array], x: float, z: float, w: float,
		d: float, top: float, color: Color, row: int, stepped: bool) -> void:
	var center_y := (top - 18.0) * 0.5
	var front := z + d * 0.5
	_batch_box(batches, Vector3(x, center_y, z), Vector3(w, top + 18.0, d), color)
	_batch_box(batches, Vector3(x, top - 0.1, z), Vector3(w + 0.27, 0.3, d + 0.24), Color("d6bfac"))
	var service_height := 0.9 if stepped else 0.44
	_batch_box(batches, Vector3(x + w * 0.17, top + service_height * 0.5, z - d * 0.11),
		Vector3(w * 0.43, service_height, d * 0.44), color)
	if stepped:
		_batch_box(batches, Vector3(x + w * 0.17, top + 1.67, z - d * 0.11),
			Vector3(0.09, 1.55, 0.09), Color("708395"))
		_batch_box(batches, Vector3(x + w * 0.17, top + 2.22, z - d * 0.11),
			Vector3(0.84, 0.055, 0.06), Color("708395"))
	for floor_index in (4 if row < 2 else 3):
		var y := top - 1.34 - floor_index * 1.61
		for bay in 3:
			var at_x := x + (bay - 1) * w * 0.285
			var glass := Color("dfc49d") if bay == (floor_index + row) % 3 else Color("607e92")
			_batch_box(batches, Vector3(at_x, y, front + 0.025), Vector3(w * 0.123, 0.78, 0.075), glass)
			if row == 0:
				_batch_box(batches, Vector3(at_x, y - 0.41, front + 0.09), Vector3(w * 0.15, 0.105, 0.23), Color("d6bfac"))


func _batch_box(batches: Dictionary[Color, Array], at: Vector3, size: Vector3, color: Color) -> void:
	if not batches.has(color):
		batches[color] = []
	batches[color].append(Transform3D(Basis.from_scale(size), at))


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
