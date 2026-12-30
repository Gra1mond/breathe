extends Node3D

signal lighting_changed(tint: Color)

const GUARD_BRONZE := preload("res://game/world/guard_bronze.svg")
const GUARD_PEACH := preload("res://game/world/guard_peach.svg")
const VENT := preload("res://game/models/vent.glb")
const KIOSK := preload("res://game/models/kiosk.glb")
const LAMP := preload("res://game/models/quay_lamp.glb")
const BULB := preload("res://game/models/festoon_bulb.glb")
const PETROL := Color("297781")
const BRASS := Color("c99152")
const SHOP_FACADE := preload("res://game/models/shop_facade.glb")
const BRIDGE := preload("res://game/models/bridge.glb")
const TANK := preload("res://game/models/water_tower.glb")
const FACADE := preload("res://game/world/facade.gdshader")
const DAY_LENGTH := 1200.0
const HOUSE := preload("res://game/models/house.glb")
const LED_TV := preload("res://game/models/led_tv.glb")
const SCREEN_PEDESTAL := preload("res://game/models/screen_pedestal.glb")
const CLOUD_PUFF := preload("res://game/world/cloud_puff.svg")
const CLOUD_STREAK := preload("res://game/world/cloud_streak.svg")
const SUN_ART := preload("res://game/world/cartoon_sun.svg")
const LETTER_FONT := preload("res://game/ui/fonts/semibold.tres")
const STREET_LIGHT := preload("res://game/world/street_light.gdshader")
const ROOF_FINISH := preload("res://game/world/roof_finish.gdshader")
const VENT_WISP := preload("res://game/world/vent_wisp.gdshader")
const STREET_GLOW := preload("res://game/world/street_glow.gdshader")
const BRIDGE_OPEN_TEXT := "ПРОХОД ОТКРЫТ"

const ROOF_EDGE := -4.8
const BRIDGE_X := 4.2
const BRIDGE_WIDTH := 1.8
const LANDING_EDGE := -8.4
const BRIDGE_CENTER := (ROOF_EDGE + LANDING_EDGE) * 0.5
const BRIDGE_LENGTH := ROOF_EDGE - LANDING_EDGE + 0.08
const STREET_Y := -24.0
const STREET_ZS := [-41.5, -18.5, 14.5]
const STREET_HALF_LENGTH := 51.0
const ROAD_SURFACE := STREET_Y + 0.03
const ROAD_HALF_WIDTH := 2.7
const PORTAL_HALF_WIDTH := 3.2
const PORTAL_CEILING := ROAD_SURFACE + 3.4
const TUNNEL_START := 34.6
const HOUSE_BASE_DEPTH := 17.81
const SUN_DIRECTION := Vector3(0.60, 0.44, -1.0)
const HOUSE_FINISH := [&"Apricot stucco", &"Peach stonework", &"Baked clay stucco shadow", &"Warm amber rooftop"]
const HOUSE_LIT_GLASS := &"Amber window glass"

const INK := Color("3e4b5a")
const CREAM := Color("f4e9d4")
const MINT := Color("b1ded0")
const CORAL := Color("c48f86")
const EDGE := Color("94a5ae")
const STREET_LAMP_COLOR := Color("ffc778")
const STREET_LAMP_LAYOUT := Vector3(30.0, 12.0, 1.65)
const TV_FACE_Z := 0.315

var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _cube := BoxMesh.new()
var _gate: StaticBody3D
var _gate_art: Node3D
var _bridge_art: Node3D
var _bridge_floor: StaticBody3D
var _opening := false
var _awning_hem: Node3D
var _air_readout: Label3D
var _bridge_readout: Label3D
var _wind_time := 0.0
var _seconds := 0.0
var _light_tick := 0.0
var _pipe_material: ShaderMaterial
var _pulses: Array[Node3D] = []
var _snowing := false
var _storm := 0.0
var _snow_cover := 0.0
var _flakes: MultiMeshInstance3D
var _snow_bed: MeshInstance3D
var _steps := PackedVector4Array()
var _last_step := Vector2.INF
var _foot := 1.0
var _night := 0.0
var _twilight := 0.0
var _roadbed := ShaderMaterial.new()
var _mist := ShaderMaterial.new()
var _masonry := preload("res://game/world/masonry.gd").new()
var _grade := GradientTexture1D.new()
var _rounded_facades: Dictionary[ShaderMaterial, ShaderMaterial] = {}
var _drum_tower := CylinderMesh.new()
var _distance_haze := ShaderMaterial.new()
var _glass_paints: Dictionary[bool, ShaderMaterial] = {}
var _facades: Array[ShaderMaterial] = []
var _halos: Dictionary[Color, ShaderMaterial] = {}
var _shop_blower: Node3D
var blower_running := false:
	set(value):
		blower_running = value
		_shop_blower.set_process(value)
var _blower_test: Node3D
var _warm_lights: Array[OmniLight3D] = []
var _air := 100.0
var _sky: ProceduralSkyMaterial
var _environment: Environment
var _sun: DirectionalLight3D
var _sun_art: Sprite3D
var _moon: Sprite3D
var _cloud_layers: Array[Node3D] = []
var _register: Label3D
var _needle: Node3D
var _delivery_line: Path3D
var _gauge_motion: Tween
var _guards: Array[Sprite3D] = []
var _guard_outlines: Array[ShaderMaterial] = []
var _shop_clerk: MeshInstance3D
var _vent_wisp: ShaderMaterial
var _house_materials: Dictionary[StandardMaterial3D, Color] = {}
var _walk := preload("res://game/world/sidewalks.gd").new()
var _nearby := preload("res://game/world/nearby_houses.gd").new()
var _street_lights: Array[ShaderMaterial] = []


func _ready() -> void:
	_build_roof()
	_build_shop()
	_build_shop_facade()
	_fit_counters()
	_build_air_board()
	_build_bridge_panel()
	var crossing_house := _build_crossing()
	_build_city(crossing_house)
	_build_vents()
	_build_delivery_line()
	_build_light()
	_build_sky_art()
	for point in [Vector3(-2.65, 2.45, -2.5), Vector3(5, 2.2, -3.4), Vector3(-5.4, 2.6, -1.5)]:
		var lamp := OmniLight3D.new()
		lamp.position = point
		lamp.light_color = Color("ffbe77")
		lamp.omni_range = 5.0
		add_child(lamp)
		_warm_lights.append(lamp)
	set_day_seconds(0.0)


func set_air(value: float) -> void:
	var percent := clampf(value, 10.0, 100.0)
	if _air == percent:
		return
	var previous := _air
	_air = percent
	if not is_node_ready():
		return
	# Let direct light respond before the readout changes, without rebuilding the sky each tick.
	if snappedf(previous, 0.001) != snappedf(percent, 0.001):
		_apply_sun_energy()
	if snappedf(previous, 0.01) != snappedf(percent, 0.01):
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
	_gate.get_node("JumpGuard").collision_layer = 0
	_bridge_floor.collision_layer = 1
	_bridge_readout.text = BRIDGE_OPEN_TEXT
	_bridge_readout.modulate = MINT


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_F9 and _blower_test:
		for fan in _blower_test.get_children():
			if fan.has_method("toggle_lod"):
				fan.toggle_lod()
		get_viewport().set_input_as_handled()
		return
	if event.pressed and not event.echo and event.physical_keycode == KEY_F8 and "--unlimited-money" in OS.get_cmdline_user_args():
		toggle_blower_test()
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_F:
		_snowing = not _snowing
		if _flakes == null:
			_build_snowfall()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode in [KEY_N, KEY_T]:
		# Match progress along the arc, including the unequal twilight intervals.
		if _seconds < 540.0:
			set_day_seconds(remap(_seconds, 0.0, 540.0, 720.0, 1080.0))
		elif _seconds < 720.0:
			set_day_seconds(remap(_seconds, 540.0, 720.0, 1080.0, DAY_LENGTH))
		elif _seconds < 1080.0:
			set_day_seconds(remap(_seconds, 720.0, 1080.0, 0.0, 540.0))
		else:
			set_day_seconds(remap(_seconds, 1080.0, DAY_LENGTH, 540.0, 720.0))
		get_viewport().set_input_as_handled()


func _build_snowfall() -> void:
	_flakes = MultiMeshInstance3D.new()
	_flakes.name = "Snowfall"
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flakes.custom_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 32, 40))
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = QuadMesh.new()
	field.instance_count = 44000
	_flakes.multimesh = field
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/world/snowfall.gdshader")
	material.render_priority = 4
	_flakes.material_override = material
	add_child(_flakes)

	_snow_bed = MeshInstance3D.new()
	_snow_bed.name = "SnowBed"
	_snow_bed.position.z = 0.4
	_snow_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bed := PlaneMesh.new()
	bed.size = Vector2(16.0, 10.4)
	bed.subdivide_width = 399
	bed.subdivide_depth = 259
	_snow_bed.mesh = bed
	var powder := ShaderMaterial.new()
	powder.shader = preload("res://game/world/snow_bed.gdshader")
	_snow_bed.material_override = powder
	$Roof.add_child(_snow_bed)


func track_steps(at: Vector3, grounded: bool) -> void:
	if not grounded or _snow_cover < 0.1 or absf(at.x) > 8.0 or absf(at.z - 0.4) > 5.2:
		_last_step = Vector2.INF
		return
	var point := Vector2(at.x, at.z)
	if not _last_step.is_finite() or point.distance_to(_last_step) > 1.5:
		_last_step = point
		return
	var stride := point - _last_step
	if stride.length() < 0.55:
		return
	_last_step = point
	_foot = -_foot
	var boot := point + stride.normalized().orthogonal() * (0.12 * _foot)
	# Limit the vertex shader work to the most recent trail (steps[48]).
	if _steps.size() == 48:
		_steps.remove_at(0)
	_steps.append(Vector4(boot.x, boot.y, stride.angle(), 1.0))
	_snow_bed.material_override.set_shader_parameter("step_count", _steps.size())
	_snow_bed.material_override.set_shader_parameter("steps", _steps)


func _fade_steps(delta: float) -> void:
	for i in range(_steps.size() - 1, -1, -1):
		_steps[i].w -= delta / 7.0
		if _steps[i].w <= 0.0 or _snow_cover <= 0.0:
			_steps.remove_at(i)
	_snow_bed.material_override.set_shader_parameter("step_count", _steps.size())
	if not _steps.is_empty():
		_snow_bed.material_override.set_shader_parameter("steps", _steps)


func _sky_arc(progress: float) -> Vector3:
	var angle := (progress - 0.5) * 2.1
	return Vector3(0.85 * sin(angle), 0.81 * cos(angle), -1.0).normalized() * 110.0


func set_day_seconds(seconds: float) -> void:
	_light_tick = 0.0
	_seconds = fposmod(seconds, DAY_LENGTH)
	_night = smoothstep(540.0, 720.0, _seconds) - smoothstep(1080.0, DAY_LENGTH, _seconds)
	_nearby.update_time(_seconds / DAY_LENGTH, _night)
	_twilight = 4.0 * _night * (1.0 - _night)
	var sun_phase := _seconds / 540.0
	var moon_phase := (_seconds - 720.0) / 360.0
	# At dusk the sun descends on the right while the moon rises on the left.
	if _seconds >= 1080.0:
		var dawn := inverse_lerp(1080.0, DAY_LENGTH, _seconds)
		sun_phase = (dawn - 1.0) * 0.32
		moon_phase = 1.0 + dawn * 0.32
	elif _seconds >= 540.0 and _seconds < 720.0:
		var dusk := inverse_lerp(540.0, 720.0, _seconds)
		sun_phase = 1.0 + dusk * 0.32
		moon_phase = (dusk - 1.0) * 0.32
	_sun_art.position = _sky_arc(sun_phase)
	_moon.position = _sky_arc(moon_phase)
	_sun_art.visible = _night < 1.0
	_moon.visible = _night > 0.0
	_moon.modulate.a = _night * (1.0 - _storm)
	_environment.adjustment_contrast = lerpf(1.075, 1.025, _night)
	_environment.adjustment_saturation = 1.025 - _twilight * 0.09
	_grade.gradient.set_color(1, Color("2c343e").lerp(Color("2e3948"), _night))
	_grade.gradient.set_color(2, Color("848789").lerp(Color("828992"), _night))
	_grade.gradient.set_color(3, Color("dcd6cc").lerp(Color("e5c7b5"), _twilight))
	var direction := _sun_art.position.lerp(_moon.position, _night).normalized()
	direction.y = maxf(direction.y, 0.18)
	_sun.basis = Basis.looking_at(-direction)
	_apply_sun_energy()
	_apply_air()


func _apply_sun_energy() -> void:
	var loss := (100.0 - snappedf(_air, 0.001)) / 90.0
	_sun.light_energy = lerpf(0.47, 0.20, loss) * lerpf(1.0, 0.19, _night) * (1.0 - 0.52 * _storm)


func _apply_air() -> void:
	var percent := snappedf(_air, 0.01)
	var loss := (100.0 - percent) / 90.0
	_air_readout.text = "%.2f%%" % percent
	_sun.light_color = Color("f8efe2").lerp(Color("bed0f0"), loss)
	_environment.ambient_light_color = Color("e0e5ed").lerp(Color("b2c2d5"), loss)
	_environment.ambient_light_energy = lerpf(0.65, 0.43, loss)
	_sky.sky_top_color = Color("708cad").lerp(Color("576476"), loss)
	_sky.sky_horizon_color = Color("cbd4df").lerp(Color("a3acb7"), loss)
	_sun.light_color = _sun.light_color.lerp(Color("99b8ff"), _night).lerp(Color("ff9960"), _twilight)
	_environment.ambient_light_color = _environment.ambient_light_color.lerp(Color("91a3c2"), _night)
	_environment.ambient_light_energy *= lerpf(1.0, 0.52, _night)
	_sky.sky_top_color = _sky.sky_top_color.lerp(Color("121b32"), _night).lerp(Color("584c86"), _twilight)
	_sky.sky_horizon_color = _sky.sky_horizon_color.lerp(Color("394861"), _night).lerp(Color("e8ab85"), _twilight)
	_sky.sky_top_color = _sky.sky_top_color.lerp(Color("98a9c1").lerp(Color("253452"), _night), _storm)
	_sky.sky_horizon_color = _sky.sky_horizon_color.lerp(Color("b8cbdc").lerp(Color("495d78"), _night), _storm)
	for lamp in _warm_lights:
		lamp.light_energy = _night * 1.45
	_distance_haze.set_shader_parameter("snow_tint", Color("ecf6ff").lerp(Color("879ec4"), _night).darkened(loss * 0.28))
	_distance_haze.set_shader_parameter("tint", _sky.sky_horizon_color)
	_distance_haze.set_shader_parameter("loss", loss)
	for glass in _glass_paints.values():
		glass.set_shader_parameter("snow_cover", _snow_cover)
		glass.set_shader_parameter("night", _night)
	for cylinder in _rounded_facades.values():
		cylinder.set_shader_parameter("snow_cover", _snow_cover)
		cylinder.set_shader_parameter("night", _night)
	for facade in _facades:
		facade.set_shader_parameter("snow_cover", _snow_cover)
		facade.set_shader_parameter("night", _night)
	_sky.ground_horizon_color = _sky.sky_horizon_color
	_sky.ground_bottom_color = _sky.sky_horizon_color.darkened(0.08)
	_mist.set_shader_parameter("tint", _sky.sky_horizon_color)
	_roadbed.set_shader_parameter("fog_color", _sky.sky_horizon_color)
	_roadbed.set_shader_parameter("night", _night)
	_environment.fog_light_color = _sky.sky_horizon_color
	_environment.fog_density = lerpf(0.0048, 0.015, loss) + 0.007 * _storm
	_walk.set_lighting(_night, loss, _sky.sky_horizon_color)
	for lights in _street_lights:
		lights.set_shader_parameter(&"dimming", loss)
		lights.set_shader_parameter("night", _night)
	_sun_art.modulate = Color(0.87, 0.85, 0.80, 0.74).lerp(Color(0.83, 0.88, 1.0, 0.32), loss)
	_sun_art.modulate.a *= (1.0 - _night) * (1.0 - _storm)
	$SkyIllustrations/StackBank.modulate = Color.WHITE.lerp(Color("445373"), _night)
	var cloud_tint := Color(0.99, 0.99, 1.0, 0.98).lerp(Color(0.69, 0.74, 0.81, 0.71), loss)
	cloud_tint = cloud_tint.lerp(Color(0.29, 0.35, 0.46, 0.48), _night).lerp(Color("ffc295"), _twilight * 0.7)
	cloud_tint = cloud_tint.lerp(Color("b5c5d9").lerp(Color("506080"), _night), _storm)
	for layer in _cloud_layers:
		for cloud: Sprite3D in layer.get_children():
			cloud.modulate = cloud_tint * (0.90 if layer == _cloud_layers[1] else 1.0)
	lighting_changed.emit(Color.WHITE.lerp(Color("96ace0"), _night).lerp(Color("ffd1b6"), _twilight * 0.6))
	for guard in _guards:
		guard.modulate = Color(1.0, 0.98, 0.95).lerp(Color(0.85, 0.89, 0.96), loss)
	_vent_wisp.set_shader_parameter("tint", Color("ecfaf6").lerp(Color("afbed1"), loss))
	for material in _house_materials:
		if material.emission_enabled:
			material.emission_energy_multiplier = 0.25 + 1.35 * _night
		var color := _house_materials[material]
		var gray := color.get_luminance()
		var dim := Color(gray * 0.86, gray * 0.95, gray)
		material.albedo_color = color.lerp(dim, loss * 0.84)


func _process(delta: float) -> void:
	if not _pulses.is_empty():
		_update_pressure()
	if _storm != float(_snowing):
		_storm = move_toward(_storm, float(_snowing), delta / 1.5)
		for layer in _cloud_layers:
			for cloud: Sprite3D in layer.get_children():
				cloud.scale.x = 1.0 + 1.25 * _storm
				cloud.scale.y = cloud.get_meta(&"clear_height") * (1.0 + 0.85 * _storm)
		_flakes.visible = _storm > 0.0
		_flakes.material_override.set_shader_parameter("strength", _storm)
	if _snow_cover != float(_snowing):
		_snow_cover = move_toward(_snow_cover, float(_snowing), delta / (24.0 if _snowing else 12.0))
		_distance_haze.set_shader_parameter("snow_cover", _snow_cover)
		_nearby.set_snow(_snow_cover)
		_snow_bed.visible = _snow_cover > 0.0
		_snow_bed.material_override.set_shader_parameter("snow_cover", _snow_cover)
	if not _steps.is_empty():
		_fade_steps(delta)
	_light_tick += delta
	if _light_tick >= 0.1:
		set_day_seconds(_seconds + _light_tick)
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
	var floor := _solid(roof, "Floor", Vector3(0, -0.24, 0.4), Vector3(16, 0.48, 10.4), Color("b9ad9c"))
	var finish := ShaderMaterial.new()
	finish.shader = ROOF_FINISH
	floor.material_override = finish
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(roof, Vector3(0, -9.2, 0.4), Vector3(15.7, 17.5, 10.1), Color("d1a391"))
	var ground := _box(roof, Vector3(0, STREET_Y - 0.20, 0), Vector3(800, 0.4, 800), Color("82a9b8"))
	_roadbed.shader = preload("res://game/world/roadbed.gdshader")
	_roadbed.set_shader_parameter("streets", Vector3(STREET_ZS[0], STREET_ZS[1], STREET_ZS[2]))
	ground.material_override = _roadbed
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-5.25, -2.63, 0.0, 2.63, 5.25]:
		_box(roof, Vector3(x, 0.004, 0.4), Vector3(0.022, 0.008, 10.12), Color("a99682"))
	for z in [-2.2, 0.4, 3.0]:
		_box(roof, Vector3(0, 0.003, z), Vector3(15.65, 0.002, 0.023), Color("b2a28e"))
	_rail(roof, Vector3(-7.9, 0, 0.4), 10.4, true)
	_rail(roof, Vector3(7.9, 0, 0.4), 10.4, true)
	_rail(roof, Vector3(0, 0, 5.5), 16)
	const CORNER_LAMP_X := 7.65
	const REAR_LAMP_Z := 5.25
	for side: float in [-1, 1]:
		_lantern(roof, Vector3(side * CORNER_LAMP_X, 0, ROOF_EDGE + 0.35))
		_lantern(roof, Vector3(side * CORNER_LAMP_X, 0, REAR_LAMP_Z))
	_festoon(roof, Vector3(0, 2.08, REAR_LAMP_Z), CORNER_LAMP_X * 2.0, 24)
	var left := BRIDGE_X - BRIDGE_WIDTH * 0.5
	var right := BRIDGE_X + BRIDGE_WIDTH * 0.5
	_rail(roof, Vector3((left - 8.0) * 0.5, 0, ROOF_EDGE + 0.1), left + 8.0)
	_rail(roof, Vector3((right + 8.0) * 0.5, 0, ROOF_EDGE + 0.1), 8.0 - right)
	for side: float in [-1.0, 1.0]:
		var edge := BRIDGE_X + side * (BRIDGE_WIDTH * 0.5 + 0.08)
		_box(roof, Vector3(edge, 0.006, ROOF_EDGE + 0.72), Vector3(0.055, 0.006, 1.18), CREAM)
	for side: float in [-1.0, 1.0]:
		var chevron := _box(roof, Vector3(BRIDGE_X + side * 0.19, 0.008, ROOF_EDGE + 0.84),
			Vector3(0.46, 0.006, 0.073), CREAM)
		chevron.rotation.y = -side * 0.48
	_gate = _body(roof, "Gate", Vector3(BRIDGE_X, 0, ROOF_EDGE + 0.1))
	_shape(_gate, Vector3(0, 0.55, 0), Vector3(BRIDGE_WIDTH, 1.1, 0.22))
	_jump_guard(_gate, BRIDGE_WIDTH)
	_gate_art = _group(_gate, "GateArt", Vector3.ZERO)
	_box(_gate_art, Vector3(0, 0.53, 0), Vector3(BRIDGE_WIDTH, 0.42, 0.14), INK)
	_box(_gate_art, Vector3(0, 0.76, 0), Vector3(BRIDGE_WIDTH, 0.075, 0.19), CORAL)
	for i in 5:
		var stripe := _box(_gate_art, Vector3(-0.68 + i * 0.34, 0.53, 0.076),
			Vector3(0.105, 0.42, 0.012), CREAM)
		stripe.rotation.z = -0.35
	for side in [-1.0, 1.0]:
		_box(_gate_art, Vector3(side * 0.83, 0.45, 0), Vector3(0.12, 0.9, 0.15), INK)


func _fit_counters() -> void:
	var stall := get_node("AirKiosk") as Node3D
	var shop := get_node("ShopFacade") as Node3D
	var wood := Color("a97450")
	var steel := Color("506371")
	# The wall, shallow shelves and stock sit behind the two cutout vendors.
	_box(stall, Vector3(0, 1.76, -0.98), Vector3(3.0, 1.83, 0.095), Color("334958"))
	for x: float in [-1.46, 1.46]:
		_box(stall, Vector3(x, 1.79, -0.5), Vector3(0.083, 1.71, 0.86), steel)
		_box(stall, Vector3(x, 2.19, 0.30), Vector3(0.055, 0.93, 0.055), INK)
	_fit_intake_storage(stall, wood, steel)
	_box(stall, Vector3(0, 2.54, -0.36), Vector3(2.26, 0.068, 0.10), INK)
	_box(stall, Vector3(0, 2.513, -0.30), Vector3(2.17, 0.035, 0.048), CREAM)
	# Mechanical gauge between the two workstations.
	var gauge := _group(stall, "PressureGauge", Vector3(0,1.49,0.12))
	_box(gauge,Vector3(0,-0.25,0),Vector3(0.39,0.08,0.26),INK)
	_box(gauge,Vector3(0,-0.15,0),Vector3(0.16,0.22,0.12),steel)
	var disc := CylinderMesh.new()
	disc.radial_segments = 36
	disc.rings = 0
	_mesh(gauge,disc,Vector3.ZERO,Vector3(0.41,0.065,0.41),INK).rotation.x = PI/2
	_mesh(gauge,disc,Vector3(0,0,0.068),Vector3(0.35,0.008,0.35),CREAM).rotation.x = PI/2
	_mesh(gauge, disc, Vector3(0,0,0.064), Vector3(0.389,0.009,0.389), Color("c48c4e")).rotation.x = PI/2
	for i in 41:
		var angle := lerpf(-1.85, 1.85, i / 40.0)
		var major := i % 4 == 0
		var axis := Vector3(sin(angle), cos(angle), 0)
		if i % 8 == 0:
			_letter(gauge, str(i / 4), axis * 0.104 + Vector3.BACK * 0.079, 40, 0.00072, INK)
		var tick := _box(gauge,axis * (0.144 if major else 0.154) + Vector3.BACK * 0.08,
			Vector3(0.009,0.036,0.005) if major else Vector3(0.004,0.016,0.005), CORAL if i >= 32 else INK)
		tick.rotation.z = -angle
	_letter(gauge, "bar", Vector3(0,-0.064,0.079), 40, 0.00086, INK)
	_mesh(gauge, disc, Vector3(0,0,0.111), Vector3(0.023,0.005,0.023), Color("d89b4c")).rotation.x = PI/2
	_needle = _group(gauge,"Needle",Vector3(0,0,0.089))
	_box(_needle,Vector3(0,0.052,0),Vector3(0.015,0.146,0.008),Color("cd482d"))
	_needle.rotation.z = 1.85
	_mesh(gauge,disc,Vector3(0,0,0.099),Vector3(0.038,0.009,0.038),INK).rotation.x = PI/2
	for x: float in [0.68,1.18]:
		_box(stall,Vector3(x,1.257,0.09),Vector3(0.031,0.028,0.43),MINT)
	_box(stall,Vector3(0.93,1.11,0.464),Vector3(0.56,0.106,0.016),INK)
	_letter(stall,"ПРИЁМ",Vector3(0.93,1.11,0.477),40,0.0019,MINT)
	# Receipt book and adding machine.
	_box(stall, Vector3(-0.74, 1.22, 0.21), Vector3(0.37, 0.039, 0.31), CREAM)
	_box(stall, Vector3(-0.88, 1.242, 0.21), Vector3(0.022, 0.012, 0.31), CORAL)
	for i in 5:
		_box(stall, Vector3(-0.72, 1.241, 0.105 + i * 0.045), Vector3(0.222, 0.003, 0.006), steel)
	_box(stall, Vector3(-0.50, 1.21, 0.21), Vector3(0.018, 0.019, 0.225), CORAL).rotation.y = -0.23
	var till := _cash_register(stall, Vector3(-1.22, 1.20, 0.11), 1.0)
	_register = _letter(till, "0.00", Vector3(0, 0.287, 0.025), 48, 0.0011, MINT)
	var card := _group(stall, "Tariff", Vector3(1.43, 1.89, 0.36))
	_box(card, Vector3.ZERO, Vector3(0.53, 0.69, 0.04), INK)
	var paper := _box(card, Vector3(0,0,0.021), Vector3(0.487, 0.638, 0.012), CREAM)
	var paper_finish := _material(CREAM).duplicate() as StandardMaterial3D
	paper_finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper_finish.albedo_color = Color("dfd1af")
	paper.material_override = paper_finish
	_letter(card, "ТАРИФ", Vector3(0,0.193,0.032), 48, 0.002, INK)
	_letter(card, "1 ПАКЕТ", Vector3(0,0.035,0.032), 48, 0.0019, INK)
	_letter(card, "$%.2f" % preload("res://game/core/balance.gd").BAG_PRICE, Vector3(0,-0.149,0.032), 60, 0.00235, Color("9b4635"))
	# Storage shelves are set into the bay. The counter stays clear in front of the clerk.
	var bay := _group(shop, "Stockroom", Vector3.ZERO)
	for side: float in [-1, 1]:
		for level: float in [1.32,1.64]:
			_box(bay, Vector3(side*0.49, level, 0.23), Vector3(0.29,0.038,0.65), wood)
			_box(bay, Vector3(side*0.49, level, 0.558), Vector3(0.29,0.044,0.022), INK)
			for i in 2:
				_carton(bay, Vector3(side*0.49,level+0.02,0.045+i*0.22),0.212, CREAM)
		for i in 3:
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 12
			var x := side*(0.39+0.09*i)
			var tint := [MINT,CORAL,CREAM][i] as Color
			_mesh(bay,cylinder,Vector3(x,1.748,0.479),Vector3(0.078,0.09,0.078),tint)
			_mesh(bay,cylinder,Vector3(x,1.846,0.479),Vector3(0.053,0.012,0.053),INK)
			_mesh(bay,cylinder,Vector3(x,1.735,0.479),Vector3(0.080,0.026,0.080),CREAM)
			_box(bay,Vector3(x,1.735,0.52),Vector3(0.028,0.016,0.006),INK)
		for i in 4:
			var spine := Vector3(side*(0.39+i*0.064),1.20,0.51)
			_box(bay,spine,Vector3(0.058,0.20,0.25),[wood,CREAM,CORAL,MINT][i])
			for dy in [-0.065,0.05]:
				_box(bay,spine+Vector3(0,dy,0.128),Vector3(0.052,0.014,0.006),INK)
		# Slotted steel uprights on the front corners of the stock rack.
		for x in [0.356,0.624]:
			_box(bay,Vector3(side*x,1.51,0.566),Vector3(0.022,0.82,0.024),steel)
			for i in 8:
				_box(bay,Vector3(side*x,1.155+i*0.1,0.579),Vector3(0.008,0.024,0.004),INK)
		_box(bay,Vector3(side*0.49,1.64,0.58),Vector3(0.22,0.033,0.018),Color("dcac63"))
	_stock_item(bay,preload("res://game/models/wooden.glb"),Vector3(-0.49,1.326,0.423),0.116)
	_stock_item(bay,preload("res://game/models/cardboard.glb"),Vector3(0.49,1.411,0.42),0.092)
	_stock_item(bay,preload("res://game/models/extinguisher.glb"),Vector3(0.563,1.099,0.71),0.112)
	_box(bay, Vector3(0,1.82,-0.063), Vector3(0.46,0.27,0.03), INK)
	for i in 5:
		_box(bay, Vector3(0,1.73+i*0.042,-0.039), Vector3(0.39,0.014,0.025), steel)
	_box(bay,Vector3(0,1.974,0.83),Vector3(0.76,0.044,0.13), INK)
	_box(bay,Vector3(0,1.95,0.84),Vector3(0.696,0.022,0.11), CREAM)
	var bulb := OmniLight3D.new()
	bulb.position = Vector3(0,1.87,0.81)
	bulb.light_color = Color("ffe3bc")
	bulb.light_energy = 0.56
	bulb.omni_range = 1.18
	bay.add_child(bulb)
	_cash_register(bay, Vector3(-0.49, 1.144, 1.075), 0.80)
	_box(bay, Vector3(0.48,1.157,0.924), Vector3(0.28,0.026,0.19), wood)
	_box(bay, Vector3(0.48,1.175,0.924), Vector3(0.26,0.012,0.18), CREAM)
	for i in 4:
		_box(bay,Vector3(0.48,1.182,0.87+i*0.03),Vector3(0.185,0.003,0.005),steel)
	_box(bay,Vector3(0.634,1.151,0.924),Vector3(0.014,0.014,0.19),CORAL).rotation.y = -0.17
	_box(shop, Vector3(0.45,1.167,1.225), Vector3(0.234,0.055,0.193), INK)
	_mesh(shop, SphereMesh.new(), Vector3(0.45,1.20,1.22), Vector3(0.18,0.17,0.18), Color("e6ad58"))
	_box(shop, Vector3(0.45,1.286,1.22), Vector3(0.043,0.024,0.043), INK)


func _cash_register(parent: Node3D, at: Vector3, factor: float) -> Node3D:
	var till := preload("res://game/models/register.glb").instantiate() as Node3D
	till.position = at
	till.scale = Vector3.ONE * factor
	parent.add_child(till)
	return till


func _fit_intake_storage(stall: Node3D, wood: Color, steel: Color) -> void:
	var stock := _group(stall, "IntakeStorage", Vector3.ZERO)
	var crate := preload("res://game/models/wooden.glb")
	var parcel := preload("res://game/models/cardboard.glb")
	# Narrow racks leave a clear backdrop behind both faces.
	for side: float in [-1, 1]:
		var rack := _group(stock, "Rack", Vector3(side * 1.195, 0, -0.675))
		for x: float in [-0.212, 0.212]:
			_box(rack, Vector3(x, 1.862, -0.237), Vector3(0.028, 1.285, 0.06), steel)
			_box(rack, Vector3(x, 1.862, 0.206), Vector3(0.028, 1.285, 0.035), INK)
		for y: float in [1.245, 1.665, 2.085]:
			_box(rack, Vector3(0, y, 0), Vector3(0.445, 0.04, 0.46), wood)
			_box(rack, Vector3(0, y, 0.23), Vector3(0.45, 0.046, 0.018), steel)
			_box(rack, Vector3(0, y, 0.242), Vector3(0.123, 0.026, 0.007), CREAM)
		_stock_item(rack, parcel, Vector3(0, 1.383, 0), 0.15)
		var crate_y := 2.105 if side < 0 else 1.685
		_stock_item(rack, crate, Vector3(0, crate_y - 0.019, 0), 0.17)
		if side < 0:
			_stock_item(rack, parcel, Vector3(0, 1.814, 0), 0.165)
		else:
			for i in 4:
				var x := i * 0.09 - 0.135
				var tint: Color = [MINT, CREAM, CORAL, steel][i]
				_box(rack, Vector3(x, 2.265, 0.068), Vector3(0.08, 0.32, 0.27), tint)
				_box(rack, Vector3(x, 2.32, 0.205), Vector3(0.058, 0.075, 0.006), CREAM)
				_box(rack, Vector3(x, 2.19, 0.205), Vector3(0.035, 0.02, 0.006), INK)

	_box(stock, Vector3(0, 1.715, -0.745), Vector3(0.49, 0.045, 0.37), wood)
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.rings = 0
	for x: float in [-0.105, 0.105]:
		var tank := _group(stock, "Tank", Vector3(x, 1.738, -0.72))
		var enamel := Color("36928b") if x < 0 else Color("cf6945")
		_mesh(tank, cylinder, Vector3(0, 0.208, 0), Vector3(0.164, 0.208, 0.164), enamel)
		_mesh(tank, SphereMesh.new(), Vector3(0, 0.415, 0), Vector3(0.164, 0.136, 0.164), enamel)
		_mesh(tank, cylinder, Vector3(0, 0.28, 0), Vector3(0.167, 0.041, 0.167), CREAM)
		tank.add_child(preload("res://game/models/fittings.glb").instantiate())
		_letter(tank, "AIR", Vector3(0, 0.28, 0.085), 36, 0.001, INK)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.42, -0.34)
	lamp.light_color = Color("ffe3bc")
	lamp.light_energy = 0.68
	lamp.omni_range = 2.15
	stock.add_child(lamp)


func _stock_item(parent: Node3D, scene: PackedScene, at: Vector3, factor: float) -> void:
	var item := scene.instantiate() as Node3D
	item.scale *= factor
	item.position = at
	parent.add_child(item)


func _carton(parent: Node3D, at: Vector3, size: float, label: Color) -> void:
	var carton := _group(parent, "Parcel", at)
	carton.scale = Vector3.ONE * size
	_box(carton, Vector3(0,0.41,0), Vector3(1,0.82,0.87), Color("bc8657"))
	_box(carton, Vector3(0,0.69,0), Vector3(0.16,0.27,0.89), Color("e4b774"))
	_box(carton, Vector3(0,0.27,0.44), Vector3(0.72,0.26,0.025), label)
	_box(carton, Vector3(-0.08,0.27,0.46), Vector3(0.42,0.054,0.012), INK)


func _build_shop() -> void:
	var shop := _group(self, "AirKiosk", Vector3(-2.65, 0, -2.75))
	var counter := _body(shop, "Counter", Vector3.ZERO)
	_shape(counter, Vector3(0, 0.6, 0.05), Vector3(3.28, 1.2, 0.82))
	var model := KIOSK.instantiate() as Node3D
	shop.add_child(model)
	_awning_hem = model.get_node("CanvasHem") as Node3D
	_neon(counter, "ПРИЁМ ВОЗДУХА", Vector3(0, 0.62, 0.485), 2.64, Color("20ffd2"))
	var back := _body(shop, "KioskBack", Vector3(0, 0.47, -0.91))
	_shape(back, Vector3.ZERO, Vector3(3.15, 0.94, 0.14))
	_shape(back, Vector3(0, 1.29, -0.07), Vector3(3.0, 1.83, 0.095))
	_add_guard(shop, -0.69, 0.0, GUARD_BRONZE, 2.26)
	_add_guard(shop, 0.69, 0.08, GUARD_PEACH, 2.32)


func _build_shop_facade() -> void:
	var stand := _body(self, "BlowerDisplay", Vector3(-4.25, 0, .15), "blower")
	_shape(stand, Vector3(0, .74, 0), Vector3(1.02, 1.48, .88))
	_box(stand, Vector3(0, .41, 0), Vector3(.9, .82, .76), PETROL)
	_box(stand, Vector3(0, .84, 0), Vector3(1.02, .06, .88), BRASS)
	_letter(stand, "ВЕНТИЛЯТОР", Vector3(0, .68, .385), 54, .0021, Color("fff3cf"))
	var blower := _add_blower(stand, Vector3(0, .87, 0))
	blower.set_process(false)
	_shop_blower = blower
	var shop := _body(self, "ShopFacade", Vector3(-6.0, 0, -2.65))
	shop.rotation.y = deg_to_rad(30.0)
	var collider := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.07
	cylinder.height = 2.36
	collider.shape = cylinder
	collider.position.y = 1.18
	shop.add_child(collider)
	shop.add_child(SHOP_FACADE.instantiate())
	_neon(shop, "МАГАЗИН", Vector3(0, 2.60, 1.347), 1.71, Color("ff513d"))
	var opening := QuadMesh.new()
	opening.size = Vector2(0.84, 1.80)
	var static_tv := ShaderMaterial.new()
	static_tv.shader = preload("res://game/world/shop_static.gdshader")
	opening.material = static_tv
	_shop_clerk = _add_street_mesh(shop, opening, Vector3(0, 1.055, 0.61))


func _add_guard(shop: Node3D, x: float, lift: float, texture: Texture2D, height: float) -> void:
	var body := _body(shop, "Vendor", Vector3(x, 0, -0.3), "sell")
	_shape(body, Vector3(0, 1.43 + lift, 0), Vector3(1.19, 0.7, 0.54))
	_shape(body, Vector3(0, 1.94 + lift, 0.12), Vector3(0.72, 0.60, 0.48))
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
	var mask := BitMap.new()
	mask.create_from_image_alpha(texture.get_image(), guard.alpha_scissor_threshold)
	body.set_meta(&"aim_test", _hits_guard.bind(guard, mask))
	_guards.append(guard)
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://game/world/vendor_outline.gdshader")
	outline.set_shader_parameter("portrait", texture)
	_guard_outlines.append(outline)


func _hits_guard(origin: Vector3, direction: Vector3, guard: Sprite3D, mask: BitMap) -> bool:
	var size := guard.texture.get_size()
	var uv := _aim_uv(origin, direction, guard, size * guard.pixel_size)
	return Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv) and mask.get_bitv(Vector2i(uv * size))


func highlight_vendor(body: Object, camera: Camera3D) -> void:
	for i in _guards.size():
		var guard := _guards[i]
		var outline := _guard_outlines[i]
		if body == guard.get_parent():
			guard.material_overlay = outline
		elif guard.material_overlay != null:
			guard.material_overlay = null

	var opening := _shop_clerk.mesh as QuadMesh
	var aim := Vector2(-1, -1)
	if body == _shop_clerk.get_parent():
		aim = _aim_uv(camera.global_position, -camera.global_basis.z, _shop_clerk, opening.size)
	opening.material.set_shader_parameter("aim", aim)


func _aim_uv(origin: Vector3, direction: Vector3, surface: Node3D, size: Vector2) -> Vector2:
	# The collider sits in front of the artwork. Project onto its actual plane.
	var eye := surface.to_local(origin)
	var ray := surface.global_basis.inverse() * direction
	if eye.z <= 0.0 or ray.z >= -0.0001:
		return Vector2(-1, -1)
	var point := eye - ray * (eye.z / ray.z)
	return Vector2(0.5, 0.5) + Vector2(point.x, -point.y) / size


func _build_air_board() -> void:
	var board := _body(self, "AirBoard", Vector3(0.85, 0, -3.23))
	var screen := _add_standing_tv(board, 1.73, 1.0)
	_letter(screen, "ВОЗДУХ В МИРЕ", Vector3(-0.049, 0.208, TV_FACE_Z), 56, 0.0027, CREAM)
	_air_readout = _letter(screen, "100.00%", Vector3(-0.049, -0.091, TV_FACE_Z), 96, 0.00315, MINT)


func _build_bridge_panel() -> void:
	var panel := _body(self, "BridgePanel", Vector3(5.35, 0, -4.12), "bridge")
	panel.rotation.y = -0.22
	var screen := _add_standing_tv(panel, 1.49, 0.82)
	_letter(screen, "МОСТ", Vector3(-0.049, 0.168, TV_FACE_Z), 88, 0.00335, CREAM)
	const STATUS_SIZE := 56
	var open_width := LETTER_FONT.get_string_size(BRIDGE_OPEN_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, STATUS_SIZE).x
	_bridge_readout = _letter(screen, "E · КУПИТЬ", Vector3(-0.049, -0.137, TV_FACE_Z), STATUS_SIZE,
		minf(0.00265, 1.25 / open_width), Color("e0b9a5"))


func _add_standing_tv(body: StaticBody3D, height: float, width_scale: float) -> Node3D:
	_shape(body, Vector3(0, height, -0.08), Vector3(1.65, 1.015, 0.69) * width_scale)
	var pedestal_height := height - 0.41 * width_scale
	_shape(body, Vector3(0, pedestal_height * 0.5, -0.025), Vector3(0.24, pedestal_height, 0.24))
	var pedestal := SCREEN_PEDESTAL.instantiate() as Node3D
	pedestal.scale.y = pedestal_height
	pedestal.position.z = -0.025
	body.add_child(pedestal)
	var screen := _group(body, "Screen", Vector3(0, height, 0))
	screen.scale = Vector3.ONE * width_scale
	screen.add_child(LED_TV.instantiate())
	var glass := PlaneMesh.new()
	glass.orientation = PlaneMesh.FACE_Z
	glass.subdivide_width = 28
	glass.subdivide_depth = 16
	glass.size = Vector2(1.345, 0.739)
	var phosphor := ShaderMaterial.new()
	phosphor.shader = preload("res://game/world/phosphor.gdshader")
	glass.material = phosphor
	_add_street_mesh(screen, glass, Vector3(-0.049, 0.02, 0.26))
	return screen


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
	var mist := PlaneMesh.new()
	mist.size = Vector2(115, 115)
	_mist.shader = preload("res://game/world/mist.gdshader")
	_mist.render_priority = 2
	mist.material = _mist
	_add_street_mesh(backdrop, mist, Vector3(0, -7.5, 0))
	_build_distance_haze(backdrop)
	_build_skyline(backdrop)
	var streets := _group(backdrop, "Streets", Vector3.ZERO)
	var lamp_glow := PlaneMesh.new()
	lamp_glow.size = Vector2(1.8, 1.8)
	var glow_material := ShaderMaterial.new()
	glow_material.shader = STREET_GLOW
	glow_material.set_shader_parameter(&"tint", STREET_LAMP_COLOR)
	lamp_glow.material = glow_material
	_build_street_frontage(backdrop, lamp_glow)
	for index in STREET_ZS.size():
		_build_street(streets, index, STREET_ZS[index])
	_walk.build(streets, ROAD_SURFACE)
	_nearby.name = "NearbyHouses"
	backdrop.add_child(_nearby)
	_nearby.populate(STREET_Y, _masonry, _house_materials)
	var shared: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
	_paint_house(crossing_house, [], shared)
	_backdrop_house(backdrop, "RoseHouse", Vector3(-23.0, 2.0, -27.5), Vector2(1.41, 1.16), -0.20,
		[Color("d9a09a"), Color("e8c2b2"), Color("b68488"), Color("c9989f")], shared)
	_backdrop_house(backdrop, "SageHouse", Vector3(-1.3, 7.8, -32.7), Vector2(1.09, 1.12), 0.20,
		[Color("9fbcab"), Color("c7d5c0"), Color("7b9e94"), Color("94afb4")], shared)
	_backdrop_house(backdrop, "PeachHouse", Vector3(20.0, 5.0, -31.0), Vector2(1.40, 1.21), 0.16,
		[Color("deb797"), Color("edcfb1"), Color("bd998c"), Color("cfab95")], shared)


func _build_distance_haze(parent: Node3D) -> void:
	var veil := MeshInstance3D.new()
	veil.name = "DistanceHaze"
	var screen := QuadMesh.new()
	screen.size = Vector2(2,2)
	veil.mesh = screen
	veil.extra_cull_margin = 256.0
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_distance_haze.shader = preload("res://game/world/distance_haze.gdshader")
	_distance_haze.set_shader_parameter("snow_cover", _snow_cover)
	_distance_haze.render_priority = -12
	veil.material_override = _distance_haze
	parent.add_child(veil)


func _build_skyline(parent: Node3D) -> void:
	var skyline := _group(parent, "Skyline", Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4182
	var details := preload("res://game/world/architecture.gd").new()
	details.name = "Architecture"
	parent.add_child(details)
	var palette := ["dcc3a0", "b57260", "b2a1ad", "84a9a9", "e0b294", "ac8b7b",
		"c9c4b5", "c08d74", "9ea7b8", "baa5a1", "a5b7af", "b6a3b6"]
	for i in palette.size():
		var material := ShaderMaterial.new()
		material.shader = FACADE
		material.set_shader_parameter("brick", Color(palette[i]))
		material.set_shader_parameter("style", i % 6)
		material.set_shader_parameter("color_map", _masonry.albedo)
		material.set_shader_parameter("normal_map", _masonry.normal)
		material.set_shader_parameter("surface_map", _masonry.surface)
		material.set_shader_parameter("window_contrast", 0.74 if i < 6 else 0.53)
		material.set_shader_parameter("lamps", 1.0 if i < 6 else 0.73)
		_facades.append(material)
	_drum_tower.height = 1.0
	_drum_tower.top_radius = 0.5
	_drum_tower.bottom_radius = 0.5
	_drum_tower.radial_segments = 16
	_drum_tower.rings = 0
	var hip := CylinderMesh.new()
	hip.radial_segments = 4
	hip.rings = 0
	hip.bottom_radius = sqrt(0.5)
	hip.top_radius = 0.24
	hip.height = 1.0
	for ring in 2:
		var count := 27 + ring * 14
		for i in count:
			var angle := TAU * i / count + ring * 0.07 + rng.randf_range(-0.006, 0.006)
			var radius := 59.0 + ring * 36.0 + rng.randf_range(-3.0, 3.0)
			var at := Vector3(sin(angle), 0, cos(angle)) * radius
			var top := rng.randf_range(0.5, 12.5) + ring * rng.randf_range(8.0, 20.0)
			# Reserve a gap even at diagonal corners, including parapets and balconies.
			var separation := 2.0 * (56.0 + ring * 36.0) * sin(PI / count - 0.006)
			var width := rng.randf_range(6.65, (separation - 1.53) / 1.31)
			var style := (i * 5 + ring * 3 + floori(i / 6.0)) % 6
			var paint := _facades[style + ring*6]
			var stone: Color = paint.get_shader_parameter("brick")
			if ring == 1 and i % 4 == 1:
				_terraced(skyline, at, top, width, paint, i)
				continue
			if ring == 1 and i % 5 == 2:
				_round_tower(skyline, at, STREET_Y, top, width, paint)
				continue
			_tower_piece(skyline, at, STREET_Y, top, width, paint)
			if style == 1 and i % 2 == 0:
				var crown := _group(skyline, "HippedRoof", at + Vector3.UP * (top + 1.22))
				var roof := _mesh(crown, hip, Vector3.ZERO, Vector3(1,2.45,1), stone.darkened(0.24))
				roof.rotation.y = PI / 4.0
				crown.scale = Vector3(width*1.01, 1, width*0.85)
				roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				details.dress(at + Vector3.UP*top, width, stone, style, i, ring == 1)
	# Lower mid-rise blocks close the gaps without touching either high-rise ring.
	for index in 33:
		var azimuth := TAU*index / 33.0 + 0.038
		var center := Vector3(sin(azimuth),0,cos(azimuth)) * 76.0
		var height := rng.randf_range(-3.0, 9.0)
		var width := rng.randf_range(8.6,10.25)
		var paint := _facades[6 + (index * 5 + 2) % 6]
		match index % 4:
			0, 3:
				_terraced(skyline, center, height, width, paint, index)
			1:
				_round_tower(skyline, center, STREET_Y, height, width, paint)
			2:
				_tower_piece(skyline, center, STREET_Y, height, width, paint)
	details.finish()

	var neighbor := get_node("Crossing/Neighbor") as Node3D
	var skylight := Vector3(-2.39, 0.17, 0.56)
	_solid(neighbor, "SkylightBase", skylight,
		Vector3(0.98, 0.34, 1.30), Color("a19085"))
	_box(neighbor, skylight + Vector3.UP * 0.22, Vector3(1.05, 0.12, 1.36), Color("485e62"))
	for z in [0.26, 0.86]:
		_box(neighbor, Vector3(-2.39, 0.456, z), Vector3(0.86, 0.018, 0.52), Color("83a6a6"))
	for x in [-1.57, -0.03]:
		_box(neighbor, Vector3(x, 0.015, 1.90), Vector3(0.08, 0.025, 0.89), Color("e6c6a0"))


func _terraced(parent: Node3D, at: Vector3, top: float, width: float, paint: ShaderMaterial, index: int) -> void:
	var tiers := _group(parent, "Setback%d" % parent.get_child_count(), at)
	var hand := -1.0 if index % 2 == 0 else 1.0
	var split := top - (10.4 if index % 3 == 0 else 5.2)
	_tower_piece(tiers, Vector3.ZERO, STREET_Y, split, width, paint)
	var offset := Vector3(hand * width * 0.145, 0, 0.04 * width)
	_tower_piece(tiers, offset, split, top, width * 0.66, paint)
	if index % 3 == 0:
		_round_tower(tiers, offset, top, top + 2.6, width * 0.49, paint)
	else:
		var stone: Color = paint.get_shader_parameter("brick")
		_backdrop_box(tiers, offset + Vector3.UP*0.61, Vector3(width*0.39,1.18,width*0.33),stone.darkened(0.13))


func _round_tower(parent: Node3D, at: Vector3, bottom: float, top: float, width: float, paint: ShaderMaterial) -> void:
	if not _rounded_facades.has(paint):
		var curved := paint.duplicate() as ShaderMaterial
		curved.set_shader_parameter("curved", true)
		_rounded_facades[paint] = curved
	var tower := _mesh(parent, _drum_tower, at + Vector3.UP*(top+bottom)*0.5,
		Vector3(width,top-bottom,width*0.84),INK)
	tower.material_override = _rounded_facades[paint]
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone: Color = paint.get_shader_parameter("brick")
	for level in [top - 0.29,top]:
		var cap := _mesh(parent, _drum_tower, at + Vector3.UP*level,
			Vector3(width+0.38,0.22,width*0.84+0.38),stone.lightened(0.20))
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _tower_piece(parent: Node3D, at: Vector3, bottom: float, top: float, width: float, paint: ShaderMaterial) -> void:
	var size := Vector3(width, top - bottom, width * 0.84)
	var tower := _box(parent, at + Vector3.UP * (top + bottom) * 0.5, size, INK)
	tower.material_override = paint
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone: Color = paint.get_shader_parameter("brick")
	_backdrop_box(parent, at + Vector3.UP * (top - 0.19),
		Vector3(width + 0.14, 0.25, size.z + 0.14), stone.darkened(0.15))
	_backdrop_box(parent, at + Vector3.UP * top,
		Vector3(width + 0.43, 0.21, size.z + 0.43), stone.lightened(0.17))
	if width > 4.0:
		return
	# Street roofs are seen from above and hold distinct, broad utility shapes.
	var hand := -1.0 if posmod(int(at.x + at.z), 2) == 0 else 1.0
	match posmod(int(at.x - at.z), 3):
		0:
			_backdrop_box(parent, at + Vector3(hand * 0.6, top + 0.40, 0.1),
				Vector3(1.52, 0.70, 1.22), Color("a3a29b"))
			_backdrop_box(parent, at + Vector3(hand * 0.6, top + 0.80, 0.1),
				Vector3(1.68, 0.17, 1.35), Color("697e81"))
		1:
			_backdrop_box(parent, at + Vector3(hand * 0.9, top + 0.64, -0.6),
				Vector3(0.64, 1.10, 0.72), stone.darkened(0.16))
			_backdrop_box(parent, at + Vector3(hand * 0.9, top + 1.15, -0.6),
				Vector3(0.85, 0.23, 0.88), stone.lightened(0.10))
		2:
			_backdrop_box(parent, at + Vector3(0.1, top + 0.27, -0.24),
				Vector3(1.92, 0.4, 1.22), Color("88999c"))
			for dx in [-0.46, 0.34]:
				_backdrop_box(parent, at + Vector3(dx + 0.1, top + 0.47, -0.24),
					Vector3(0.68, 0.08, 0.98), Color("6b8387"))


func _build_street_frontage(parent: Node3D, glow: PlaneMesh) -> void:
	var frontage := _group(parent, "StreetFrontage", Vector3.ZERO)
	# Only build on vacant lots between the larger houses.
	var lots := {
		-11.0: [-29.0, -11.0],
		7.25: [-29.0, -11.0, 28.0],
		21.2: [-20.0, -11.0],
	}
	for row: float in lots:
		for x: float in lots[row]:
			var index := absi(int(x + row)) % _facades.size()
			_tower_piece(frontage, Vector3(x, 0, row), STREET_Y, -8.0 + (index % 5) * 1.3, 4.0, _facades[index])
	var avenue := _group(parent, "Avenue", Vector3(14, ROAD_SURFACE + 0.015, 0))
	avenue.rotation.y = -PI / 2.0
	var lights := ShaderMaterial.new()
	lights.shader = STREET_LIGHT
	lights.set_shader_parameter("avenue", true)
	lights.set_shader_parameter("lamp_color", STREET_LAMP_COLOR)
	lights.set_shader_parameter("lamp_layout", STREET_LAMP_LAYOUT)
	_street_lights.append(lights)
	var start := -48.4
	for z: float in STREET_ZS + [22.4 + ROAD_HALF_WIDTH]:
		var finish := z - ROAD_HALF_WIDTH
		var center := (start + finish) * 0.5
		var segment := _group(avenue, "Block", Vector3(center, 0, 0))
		_build_street_lamps(segment, glow, (finish - start) * 0.5)
		var surface := PlaneMesh.new()
		surface.size = Vector2(finish - start, ROAD_HALF_WIDTH * 2.0)
		surface.material = lights
		_add_street_mesh(segment, surface, Vector3.ZERO)
		start = z + ROAD_HALF_WIDTH


func _build_street(parent: Node3D, street_index: int, street_z: float) -> void:
	const TUNNEL_EDGE := 0.38
	const TUNNEL_COLOR := Color("596773")
	var street := _group(parent, "Street%d" % (street_index + 1), Vector3(0, 0, street_z))
	var length := STREET_HALF_LENGTH - TUNNEL_START
	var clearance := PORTAL_CEILING - STREET_Y
	for side in [-1, 1]:
		var tunnel := _group(street, "WestTunnel" if side < 0 else "EastTunnel",
			Vector3(side * (STREET_HALF_LENGTH + TUNNEL_START) * 0.5, STREET_Y, 0))
		for edge in [-1, 1]:
			_backdrop_box(tunnel, Vector3(0, clearance * 0.5, edge * (PORTAL_HALF_WIDTH + TUNNEL_EDGE * 0.5)),
				Vector3(length, clearance, TUNNEL_EDGE), TUNNEL_COLOR)
		_backdrop_box(tunnel, Vector3(0, clearance + TUNNEL_EDGE * 0.5, 0),
			Vector3(length, TUNNEL_EDGE, 2.0 * (PORTAL_HALF_WIDTH + TUNNEL_EDGE)), TUNNEL_COLOR)
		_backdrop_box(tunnel, Vector3(side * (length - TUNNEL_EDGE) * 0.5, clearance * 0.5, 0),
			Vector3(TUNNEL_EDGE, clearance, 2.0 * PORTAL_HALF_WIDTH), TUNNEL_COLOR)
	var surface := PlaneMesh.new()
	surface.size = Vector2(2.0 * STREET_HALF_LENGTH, 2.0 * ROAD_HALF_WIDTH)
	var lights := ShaderMaterial.new()
	lights.shader = STREET_LIGHT
	lights.set_shader_parameter(&"lamp_color", STREET_LAMP_COLOR)
	lights.set_shader_parameter(&"lamp_layout", STREET_LAMP_LAYOUT)
	surface.material = lights
	_street_lights.append(lights)
	var lit_road := _group(street, "RoadLighting", Vector3(0, ROAD_SURFACE + 0.015, 0))
	_add_street_mesh(lit_road, surface, Vector3.ZERO)
	var traffic := Node3D.new()
	traffic.name = "Traffic"
	traffic.position = Vector3(0, ROAD_SURFACE, 0)
	traffic.set_script(preload("res://game/world/street_traffic.gd"))
	traffic.set(&"phase_offset", float(street_index) * 5.3)
	traffic.set(&"road_lighting", lights)
	street.add_child(traffic)


func _build_street_lamps(street: Node3D, glow: PlaneMesh, half_block := 0.0) -> void:
	const POST_COLOR := Color("596773")
	const HEIGHT := 3.8
	var lamps := _group(street, "Lamps", Vector3.ZERO if half_block > 0 else Vector3(0, ROAD_SURFACE, 0))
	# Alternate sides so the light pools leave gaps without making either lane dark end to end.
	for side: float in [-1.0, 1.0]:
		var reach := STREET_LAMP_LAYOUT.x - (0.0 if side > 0.0 else STREET_LAMP_LAYOUT.y * 0.5)
		var lamp_z := side * STREET_LAMP_LAYOUT.z
		for i in roundi(2.0 * reach / STREET_LAMP_LAYOUT.y) + 1:
			var x := -reach + STREET_LAMP_LAYOUT.y * i
			if half_block > 0 and absf(x) >= half_block - 0.6:
				continue
			_backdrop_box(lamps, Vector3(x, HEIGHT * 0.5, side * 2.95), Vector3(0.13, HEIGHT, 0.13), POST_COLOR)
			_backdrop_box(lamps, Vector3(x, HEIGHT, side * 2.30), Vector3(0.11, 0.11, 1.40), POST_COLOR)
			_backdrop_box(lamps, Vector3(x, HEIGHT - 0.04, lamp_z), Vector3(0.40, 0.15, 0.26), POST_COLOR)
			_add_street_mesh(lamps, _walk.beam_mesh, Vector3(x, HEIGHT - 1.95, lamp_z))
			_add_street_mesh(lamps, glow, Vector3(x, HEIGHT + 0.05, lamp_z))


func _add_street_mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = at
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)
	return model


func _backdrop_box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var box := _box(parent, at, size, color)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _backdrop_house(parent: Node3D, title: String, at: Vector3, footprint: Vector2, yaw: float,
		palette: Array[Color], shared: Dictionary[StandardMaterial3D, StandardMaterial3D]) -> void:
	var house := HOUSE.instantiate() as Node3D
	house.name = title
	house.position = at
	house.scale = Vector3(footprint.x, (at.y + 18.0) / HOUSE_BASE_DEPTH, footprint.y)
	house.rotation.y = yaw
	parent.add_child(house)
	for i in palette.size():
		palette[i] = palette[i].lerp(Color("b3a493"), 0.28)
	_paint_house(house, palette, shared)
	for material in shared.values():
		if material.resource_name == &"Painted blue reflections":
			_house_materials[material] = Color("95aeab")

	# Only the playable neighbour has a bridge entrance in its parapet.
	_backdrop_box(house,Vector3(-0.80,0.068,2.394),Vector3(1.80,0.136,0.19),palette[1])
	match title:
		"PeachHouse":
			var tank := TANK.instantiate() as Node3D
			tank.name = "WaterTank"
			_backdrop_box(house, Vector3(-1.60,0.055,-0.03),Vector3(1.98,0.11,1.98),palette[2])
			tank.position = Vector3(-1.60, 0.10, -0.03)
			tank.scale = Vector3.ONE * 0.61
			tank.rotation.y = yaw * 2.0
			house.add_child(tank)
		"RoseHouse":
			var flues := _group(house, "Chimneys", Vector3(-1.55,0,0.7))
			_backdrop_box(flues,Vector3(0.445,0.08,0),Vector3(1.89,0.16,1.05),INK)
			for j in 2:
				var h := 1.64 + j*0.48
				_backdrop_box(flues,Vector3(j*0.89,h*0.5,0),Vector3(0.66,h,0.76),palette[2])
				_backdrop_box(flues,Vector3(j*0.89,h,0),Vector3(0.84,0.18,0.94),palette[1])
				_backdrop_box(flues,Vector3(j*0.89,h+0.20,0),Vector3(0.47,0.25,0.54),INK)
				_air_particles(flues, Vector3(j*0.89,h+0.32,0), true)
		"SageHouse":
			var deck := _group(house, "Terrace", Vector3(-1.40,0,0.78))
			for x: float in [-1.17,1.17]:
				for z: float in [-0.74,0.74]:
					_backdrop_box(deck,Vector3(x,0.83,z),Vector3(0.10,1.66,0.10),INK)
			for z: float in [-0.74,0.74]:
				_backdrop_box(deck,Vector3(0,1.55,z),Vector3(2.60,0.14,0.14),INK)
			for j in 9:
				_backdrop_box(deck,Vector3(-1.32+j*0.33,1.65,0),Vector3(0.33,0.13,1.92),
					Color("d46f55") if j % 2 == 0 else CREAM)
			_backdrop_box(deck,Vector3(0,0.18,0.8),Vector3(2.46,0.36,0.44),Color("ae6346"))
			var leaves := SphereMesh.new()
			leaves.radial_segments = 10
			leaves.rings = 5
			for j in 6:
				_mesh(deck,leaves,Vector3(-1.0+j*0.4,0.46,0.8),Vector3(0.55,0.28+0.096*(j%3),0.50),
					Color("658954") if j % 2 == 0 else Color("447260"))
	for model: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paint_house(house: Node3D, palette: Array[Color], shared: Dictionary[StandardMaterial3D, StandardMaterial3D]) -> void:
	for model: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		for surface in model.mesh.get_surface_count():
			var source := model.mesh.surface_get_material(surface) as StandardMaterial3D
			if source.resource_name in [HOUSE_LIT_GLASS, &"Petrol window glass"]:
				var lit := source.resource_name == HOUSE_LIT_GLASS
				if not _glass_paints.has(lit):
					var glass := ShaderMaterial.new()
					glass.shader = preload("res://game/world/arched_glass.gdshader")
					glass.set_shader_parameter("occupied", lit)
					_glass_paints[lit] = glass
				model.set_surface_override_material(surface, _glass_paints[lit])
				continue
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
				paint.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
				if HOUSE_FINISH.has(source.resource_name):
					_masonry.apply(paint)
				elif "glass" in source.resource_name:
					paint.roughness = 0.22
					paint.metallic_specular = 0.52
				else:
					paint.roughness = 0.79
			model.set_surface_override_material(surface, paint)

	# Continue the solid footprint below the modeled facade down to street level.
	var street_local := (STREET_Y - house.global_position.y) / house.global_basis.y.length()
	var height := -HOUSE_BASE_DEPTH - street_local
	if height > 0.0:
		_backdrop_box(house, Vector3.UP * (street_local + height * 0.5),
			Vector3(6.32, height + 0.05, 4.70), Color("766c68"))


func _build_sky_art() -> void:
	var sky_art := _group(self, "SkyIllustrations", Vector3.ZERO)
	_sun_art = _sky_sprite(sky_art, "CartoonSun", SUN_ART, SUN_DIRECTION.normalized() * 105.0, 18.0)
	_sun_art.render_priority = -1
	_moon = _sky_sprite(sky_art, "Moon", preload("res://game/world/moon.svg"), Vector3.ZERO, 36.0)
	_moon.render_priority = -2
	# Two distances and angular speeds give the sky subtle parallax without crossing the playable roof.
	var near_clouds := _group(sky_art, "NearClouds", Vector3.ZERO)
	var far_clouds := _group(sky_art, "FarClouds", Vector3.ZERO)
	_cloud_layers.assign([near_clouds, far_clouds])
	_sky_sprite(near_clouds, "WestPuff", CLOUD_PUFF, Vector3(-43, 23, -72), 28.0)
	_sky_sprite(near_clouds, "EastStreak", CLOUD_STREAK, Vector3(32, 16, -80), 23.0)
	_sky_sprite(near_clouds, "BackPuff", CLOUD_PUFF, Vector3(28, 25, 81), 30.0).flip_h = true
	_sky_sprite(far_clouds, "EastPuff", CLOUD_PUFF, Vector3(105, 31, -107), 36.0).flip_h = true
	_sky_sprite(far_clouds, "WestStreak", CLOUD_STREAK, Vector3(-125, 45, 24), 38.0).flip_h = true
	_sky_sprite(far_clouds, "SouthStreak", CLOUD_STREAK, Vector3(51, 20, 116), 27.0)
	_sky_sprite(far_clouds, "LowWestStreak", CLOUD_STREAK, Vector3(-85, 29, -81), 22.0)
	_sky_sprite(far_clouds, "CenterPuff", CLOUD_PUFF, Vector3(4, 35, -109), 19.0).flip_h = true
	_sky_sprite(far_clouds, "HighEastStreak", CLOUD_STREAK, Vector3(71, 76, -120), 26.0)
	_sky_sprite(far_clouds, "FarWestPuff", CLOUD_PUFF, Vector3(-106, 54, -111), 33.0)
	_sky_sprite(near_clouds, "NorthwestStreak", CLOUD_STREAK, Vector3(-86, 24, 45), 24.0)
	_sky_sprite(near_clouds, "SoutheastPuff", CLOUD_PUFF, Vector3(90, 29, 38), 29.0)
	_sky_sprite(far_clouds, "NorthHighPuff", CLOUD_PUFF, Vector3(-51, 85, -142), 28.0)
	_sky_sprite(far_clouds, "UpperRightPuff", CLOUD_PUFF, Vector3(42, 82, -151), 23.0)
	_sky_sprite(far_clouds, "SouthWestPuff", CLOUD_PUFF, Vector3(-96, 43, 97), 32.0)
	_sky_sprite(far_clouds, "SouthHighStreak", CLOUD_STREAK, Vector3(3, 63, 144), 33.0)

	# Broad banks alternate with open patches at mid elevations and near the zenith.
	_sky_sprite(far_clouds, "NorthBank", CLOUD_STREAK, Vector3(6, 78, -111), 63.0)
	_sky_sprite(far_clouds, "EastBank", CLOUD_PUFF, Vector3(99, 98, -37), 79.0)
	_sky_sprite(near_clouds, "EastUpperStreak", CLOUD_STREAK, Vector3(62, 83, -1), 35.0)
	_sky_sprite(far_clouds, "SouthBank", CLOUD_STREAK, Vector3(35, 99, 91), 70.0).flip_h = true
	_sky_sprite(near_clouds, "SouthBankPuff", CLOUD_PUFF, Vector3(12, 55, 60), 42.0)
	_sky_sprite(far_clouds, "SouthUpperStreak", CLOUD_STREAK, Vector3(-51, 94, 112), 57.0)
	_sky_sprite(far_clouds, "WestUpperStreak", CLOUD_STREAK, Vector3(-79, 99, 29), 52.0).flip_h = true
	_sky_sprite(near_clouds, "WestUpperPuff", CLOUD_PUFF, Vector3(-65, 72, -20), 30.0)
	_sky_sprite(far_clouds, "WestBank", CLOUD_STREAK, Vector3(-115, 83, -48), 62.0)
	_sky_sprite(far_clouds, "ZenithBank", CLOUD_STREAK, Vector3(10, 137, -9), 98.0)
	_sky_sprite(near_clouds, "ZenithPuff", CLOUD_PUFF, Vector3(-28, 96, 7), 44.0).flip_h = true
	_sky_sprite(far_clouds, "ZenithSouthStreak", CLOUD_STREAK, Vector3(-5, 132, 44), 43.0)
	# Group broad banks at different altitudes, leaving clear gaps for the sun.
	for i in 13:
		var angle := TAU * i / 13.0
		var point := Vector3(cos(angle)*101.0, 46.0 + 16.0*sin(i*2.7), sin(angle)*101.0)
		var bank := _sky_sprite(far_clouds, "Cumulus", CLOUD_PUFF, point, 54.0 + 12.0*cos(i*1.9))
		bank.flip_h = i % 2 == 0
		bank.scale.y = 1.13 + 0.22*sin(i)
	var cap := _sky_sprite(sky_art, "StackBank", CLOUD_PUFF, Vector3(6,27,-2), 21.0)
	cap.render_priority = 3
	for layer in _cloud_layers:
		for cloud: Sprite3D in layer.get_children():
			cloud.set_meta(&"clear_height", cloud.scale.y)


func _sky_sprite(parent: Node3D, title: String, art: Texture2D, at: Vector3, width: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = title
	sprite.texture = art
	sprite.pixel_size = width / art.get_width()
	sprite.position = at
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.double_sided = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	_grade.width = 256
	_grade.gradient = Gradient.new()
	_grade.gradient.offsets = PackedFloat32Array([0.0,0.21,0.52,0.83,1.0])
	_grade.gradient.colors = PackedColorArray([Color("040608"),Color("2c343e"),Color("848789"),
		Color("dcd6cc"), Color("fffdf7")])
	_environment.adjustment_enabled = true
	_environment.adjustment_color_correction = _grade
	_environment.fog_enabled = true
	_environment.fog_height = -9.0
	_environment.fog_height_density = 0.20
	_environment.fog_sky_affect = 0.0
	node.environment = _environment
	add_child(node)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.basis = Basis.looking_at(-SUN_DIRECTION)
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_sun.shadow_enabled = true
	_sun.shadow_opacity = 0.45
	_sun.shadow_blur = 2.4
	_sun.shadow_bias = 0.15
	_sun.shadow_normal_bias = 2.8
	_sun.light_angular_distance = 1.6
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 24.0
	add_child(_sun)


func dispatch_air(revenue: float) -> void:
	_register.text = "%.2f" % revenue
	if _gauge_motion:
		_gauge_motion.kill()
	_gauge_motion = create_tween()
	_gauge_motion.tween_property(_needle,"rotation:z",-1.69,0.33).set_trans(Tween.TRANS_SINE)
	_gauge_motion.tween_interval(0.39)
	_gauge_motion.tween_property(_needle,"rotation:z",1.85,0.93).set_trans(Tween.TRANS_SINE)
	var pulse := preload("res://game/world/air_pulse.gd").new()
	pulse.name = "AirPulse"
	_delivery_line.add_child(pulse, true)
	_pulses.append(pulse)
	pulse.tree_exiting.connect(func():
		_pulses.erase(pulse)
		_update_pressure()
	)
	var intake: Vector3 = $AirKiosk.to_global(Vector3(0.93, 1.28, 0.08))
	var volume: float = revenue / preload("res://game/core/balance.gd").BAG_PRICE
	pulse.launch(_delivery_line.to_local(intake), volume, _delivery_line.curve)


func _update_pressure() -> void:
	# Several deliveries can be in flight at once.
	var waves := PackedVector2Array()
	for pulse in _pulses:
		if pulse.pressure.y > 0.0 and waves.size() < 8:
			waves.append(pulse.pressure)
	var count := waves.size()
	waves.resize(8)
	_pipe_material.set_shader_parameter("wave_count", count)
	_pipe_material.set_shader_parameter("waves", waves)


func _build_delivery_line() -> void:
	_delivery_line = Path3D.new()
	_delivery_line.name = "DeliveryLine"
	$AirKiosk.add_child(_delivery_line)
	var route := Curve3D.new()
	_delivery_line.curve = route
	# Local to the kiosk. Round the three elbows with quarter-circle cubic arcs.
	var handle := 0.41 * 0.552285
	var right := Vector3.RIGHT * handle
	var back := Vector3.FORWARD * handle
	var origin := Vector3(1.47, 1.46, -0.46)
	route.add_point(origin)
	route.add_point(Vector3(1.91, 1.46, -0.46), Vector3.ZERO, right)
	route.add_point(Vector3(2.32, 1.46, -0.87), -back)
	route.add_point(Vector3(2.32, 1.46, -2.04), Vector3.ZERO, back)
	route.add_point(Vector3(2.73, 1.46, -2.45), -right)
	route.add_point(Vector3(4.62, 1.46, -2.45), Vector3.ZERO, right)
	route.add_point(Vector3(5.03, 1.05, -2.45), Vector3.UP * handle)
	route.add_point(Vector3(5.03, -19.0, -2.45))
	var length := route.get_baked_length()
	var steps := ceili(length / 0.075)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 24
	for row in steps + 1:
		var distance := length * row / steps
		var frame := route.sample_baked_with_rotation(distance, true)
		for col in SIDES + 1:
			var angle := TAU * col / SIDES
			var normal := frame.basis * Vector3(cos(angle), sin(angle), 0)
			surface.set_normal(normal)
			surface.set_uv(Vector2(float(col) / SIDES, distance))
			surface.add_vertex(frame.origin + normal * 0.18)
			if row and col:
				var i := row * (SIDES + 1) + col
				for index in [i-SIDES-2, i-SIDES-1, i, i-SIDES-2, i, i-1]:
					surface.add_index(index)
	_pipe_material = ShaderMaterial.new()
	_pipe_material.shader = preload("res://game/world/stack.gdshader")
	var rust := NoiseTexture2D.new()
	rust.seamless = true
	rust.noise = FastNoiseLite.new()
	_pipe_material.set_shader_parameter("wear", rust)
	surface.set_material(_pipe_material)
	var tube := MeshInstance3D.new()
	tube.name = "Shaft"
	tube.mesh = surface.commit()
	tube.extra_cull_margin = 0.15
	_delivery_line.add_child(tube)
	var metal := _material(Color("596168")).duplicate() as StandardMaterial3D
	metal.metallic = 0.58
	metal.roughness = 0.52
	var drum := CylinderMesh.new()
	drum.rings = 0
	drum.radial_segments = 24
	for distance: float in [0.09, 0.35, 1.21, 2.15, 3.2, 4.65, 5.85, 7.5, 9.5]:
		var joint := _group(_delivery_line, "Clamp", Vector3.ZERO)
		joint.transform = route.sample_baked_with_rotation(distance, true)
		var flange := distance < 0.1 or distance == 3.2 or distance == 5.85
		var width := 0.49 if flange else 0.408
		var band := _mesh(joint, drum, Vector3.ZERO, Vector3(width, 0.055, width), INK)
		band.rotation.x = PI/2
		band.material_override = metal
		if flange:
			for j in 8:
				var a := TAU*j/8
				var bolt := _mesh(joint, drum, Vector3(cos(a),sin(a),0)*0.215, Vector3(0.033,0.076,0.033), Color("a37448"))
				bolt.rotation.x = PI/2
		else:
			_box(joint, Vector3(0,0.198,0), Vector3(0.082,0.047,0.083), Color("835135"))
	# Riveted repair plates on the outside of the two straight runs.
	for distance: float in [1.73, 3.92, 6.62]:
		var patch := _group(_delivery_line, "RepairPlate", Vector3.ZERO)
		patch.transform = route.sample_baked_with_rotation(distance, true)
		patch.rotate_object_local(Vector3.FORWARD, 0.65)
		_box(patch, Vector3(0,0.175,0), Vector3(0.165,0.032,0.32), Color("926349"))
		for x: float in [-0.059, 0.059]:
			for z: float in [-0.132, 0.132]:
				_mesh(patch, drum, Vector3(x,0.194,z), Vector3(0.024,0.008,0.024), EDGE)
	for x: float in [2.91, 4.36]:
		_box(_delivery_line, Vector3(x, 1.13, -2.25), Vector3(0.084,0.09,0.52), INK)
		_box(_delivery_line, Vector3(x, 1.21, -2.45), Vector3(0.084,0.18,0.09), INK)
	var guard := _body(_delivery_line, "PipeGuard", Vector3.ZERO)
	_shape(guard, Vector3(2.32,1.46,-1.47), Vector3(0.37,0.37,1.94))
	_shape(guard, Vector3(1.89,1.46,-0.46), Vector3(0.84,0.37,0.37))


func _air_particles(parent: Node3D, at: Vector3, chimney: bool) -> void:
	var plume := preload("res://game/world/roof_air.gd").new()
	plume.configure(chimney)
	plume.position = at
	parent.add_child(plume, true)


func _build_vents() -> void:
	var vents := _group(self, "Ventilation", Vector3.ZERO)
	_vent_wisp = ShaderMaterial.new()
	_vent_wisp.shader = VENT_WISP
	var wisp := QuadMesh.new()
	wisp.size = Vector2(1.65, 1.1)
	wisp.material = _vent_wisp
	for at in [Vector3(-5.6, 0, 0.15), Vector3(6.6, 0, 1.7)]:
		var vent := _body(vents, "Vent", at)
		_shape(vent, Vector3(0, 0.62, 0), Vector3(1.22, 1.24, 0.98))
		vent.add_child(VENT.instantiate())
		var exhaust := MeshInstance3D.new()
		exhaust.name = "Exhaust"
		exhaust.mesh = wisp
		exhaust.position = Vector3(0.09, 1.79, -0.07)
		exhaust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vent.add_child(exhaust)
		_air_particles(vent, Vector3(0.09,1.27,-0.07), false)


func _letter(parent: Node3D, text: String, at: Vector3, size: int, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = LETTER_FONT
	label.text = text
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	if parent.name == "Screen":
		label.outline_size = 4
		label.outline_modulate = Color(0.18, 0.98, 0.8, 0.19)
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	else:
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.position = at
	parent.add_child(label)
	return label


func _jump_guard(body: StaticBody3D, length: float) -> void:
	# Player only. Keep the interaction ray clear above the handrail.
	var guard := _body(body, "JumpGuard", Vector3.ZERO)
	guard.collision_layer = 8
	_shape(guard, Vector3(0, 3.0, 0), Vector3(length, 4.0, 0.22))


func _rail(parent: Node3D, at: Vector3, length: float, sideways := false) -> StaticBody3D:
	var body := _body(parent, "Guardrail", at)
	if sideways:
		body.rotation.y = PI * 0.5
	_jump_guard(body, length)
	_shape(body, Vector3(0, 0.56, 0), Vector3(length, 1.12, 0.22))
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


func _solid(parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var body := _body(parent, title, at)
	_shape(body, Vector3.ZERO, size)
	return _box(body, Vector3.ZERO, size, color)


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


func _neon(parent: Node3D, words: String, at: Vector3, width: float, hue: Color) -> void:
	var plate := _group(parent, "Neon", at)
	var height := 0.37 if width < 2 else 0.43
	_box(plate, Vector3.ZERO, Vector3(width, height, 0.068), Color("182236"))
	for side: float in [-1, 1]:
		_box(plate, Vector3(0, side * height * 0.49, 0.032), Vector3(width, 0.025, 0.038), EDGE)
		_box(plate, Vector3(side * (width * 0.5 - 0.024), 0, 0.035), Vector3(0.048,height,0.04), EDGE)
		for y: float in [-0.105, 0.105]:
			_box(plate, Vector3(side * (width * 0.5 - 0.024), y, 0.059), Vector3.ONE * 0.018, INK)
	var pixel := (width - 0.22) / LETTER_FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	for layer in 4:
		var tint := hue
		tint.a = [0.10, 0.22, 0.94, 1.0][layer]
		if layer == 3:
			tint = hue.lerp(Color.WHITE, 0.62)
		var lettering := _letter(plate, words, Vector3(0, 0.005, 0.041 + layer * 0.006), 96, pixel, tint)
		lettering.outline_size = [24, 13, 5, 0][layer]
		lettering.outline_modulate = tint
		lettering.render_priority = layer * 2 + 1
		lettering.outline_render_priority = layer * 2
	var light := OmniLight3D.new()
	light.light_color = hue
	light.light_energy = 0.68
	light.omni_range = 1.05
	light.position.z = 0.25
	plate.add_child(light)


func _lit_glass(tint: Color) -> StandardMaterial3D:
	var glass := _material(tint)
	glass.emission_enabled = true
	glass.emission = tint
	_house_materials[glass] = tint
	return glass


func _lit_prop(parent: Node3D, scene: PackedScene, at: Vector3, tint: Color) -> Node3D:
	var prop := scene.instantiate() as Node3D
	prop.position = at
	parent.add_child(prop)
	var glass := prop.get_node("Glow") as MeshInstance3D
	glass.material_override = _lit_glass(tint)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo(prop, glass.get_aabb().get_center(), 1.85 if scene == LAMP else 0.58, tint)
	return prop


func _halo(parent: Node3D, at: Vector3, diameter: float, tint: Color) -> void:
	if not _halos.has(tint):
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://game/world/halo.gdshader")
		paint.set_shader_parameter("tint", tint)
		_halos[tint] = paint
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * diameter
	halo.material = _halos[tint]
	_add_street_mesh(parent, halo, at)


func _lantern(parent: Node3D, at: Vector3) -> void:
	var post := _lit_prop(parent, LAMP, at, Color("ffda8a"))
	_box(post, Vector3.UP * 1.2, Vector3(0.16, 0.07, 0.16), BRASS)
	var light := OmniLight3D.new()
	light.name = "Lantern"
	light.position.y = 2.29
	light.light_color = STREET_LAMP_COLOR
	light.omni_range = 4.4
	post.add_child(light)
	_warm_lights.append(light)


func _festoon(parent: Node3D, start: Vector3, width: float, count: int) -> void:
	const COLORS := [Color("ff3854"), Color("30ed92"), Color("ffac21"), Color("348aff"), Color("db55ff")]
	var last := start + Vector3.LEFT * width * 0.5
	for i in range(1, count + 1):
		var t := float(i) / count
		var point := start + Vector3(width * (t - 0.5), -width * 0.046 * sin(PI * t), 0)
		var cable := _box(parent, (point + last) / 2, Vector3(point.distance_to(last), 0.024, 0.024), INK)
		cable.rotation.z = atan2(point.y - last.y, point.x - last.x)
		last = point
		if i == count:
			break
		_lit_prop(parent, BULB, point, COLORS[(i - 1) % COLORS.size()])


func _add_blower(parent: Node3D, at: Vector3) -> Node3D:
	var blower := preload("res://game/models/blower.glb").instantiate() as Node3D
	blower.set_script(preload("res://game/world/blower.gd"))
	blower.position = at
	blower.rotation.y = deg_to_rad(105)
	blower.scale = Vector3.ONE * .79
	parent.add_child(blower)
	return blower


func toggle_blower_test() -> void:
	if _blower_test:
		_blower_test.queue_free()
		_blower_test = null
		return
	_blower_test = _group(self, "BlowerTest", Vector3(0, 0, -.5))
	for row in 10:
		var height := .79 + row * .88
		_box(_blower_test, Vector3(0, height - .04, 0), Vector3(10.5, .08, .9), PETROL)
		for column in 10:
			_add_blower(_blower_test, Vector3((column - 4.5) * 1.04, height, 0))
	for side in [-1, 1]:
		_box(_blower_test, Vector3(side * 5.25, 4.36, 0), Vector3(.1, 8.72, .85), PETROL)
