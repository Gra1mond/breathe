extends SceneTree

const SPAWN := Vector3(0, 0.05, 4)

var _world: Node3D
var _space: PhysicsDirectSpaceState3D
var _failures := 0


func _initialize() -> void:
	create_timer(4.0).timeout.connect(_timed_out)
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://game/world/world.tscn") as PackedScene
	if scene == null:
		_fail("Крыша не загружается")
		quit(1)
		return
	_world = scene.instantiate() as Node3D
	root.add_child(_world)
	await physics_frame
	await physics_frame
	_space = _world.get_world_3d().direct_space_state
	await _case("Ящики с растениями на всех балконах и террасе", _flowers)
	await _case("Сумерки, ночь и возврат дня", _day_cycle)
	await _case("F включает снег, повторное нажатие возвращает ясное небо", _snowfall)
	await _case("Покров растёт, сохраняется ночью и тает после выключения", _snow_cover)
	await _case("Следы остаются только при ходьбе и постепенно исчезают", _tracks)
	await _case("На ближних домах снег появляется на выступах и полностью тает", _sills)
	await _case("45 машин, безопасные повороты и обгоны, скрытый цикл", _street_traffic)
	await _case("Остановка у перехода и старт на зелёный", _signals)
	await _case("Обитаемые окна и дальняя дымка", _windows)
	await _case("Глубина лучей, частицы и цвет сцены", _atmosphere)
	await _case("Крепления деталей и зазоры между башнями", _attachments)
	await _case("Силуэты кварталов и материалы фасадов", _city)
	await _case("Ближние дома заполняют просветы вокруг крыши", _nearby_houses)
	await _case("Уличные здания и ближние дома стоят с зазором", _house_clearance)
	await _case("Тени скользят над тротуаром", _shadows)
	await _case("Крыша и подступы", _roof)
	await _case("Охранники поворачиваются в обе стороны, не сдвигая прилавок", _guard_facing)
	await _case("Продавцы, прилавок, панель и нейтральное табло", _interactions)
	await _case("Магазин непроходим и не принимает воздух", _closed_shop)
	await _case("Ларьку, табло и краю моста хватает места в стартовом кадре", _start_view)
	await _case("Процент на табло, переход от солнца к серому небу", _air)
	await _case("Ветер шевелит ткань, не сдвигая цель продажи", _wind)
	await _case("До покупки проход закрыт, после выдвижения мост держит игрока", _bridge)
	_world.queue_free()
	await process_frame
	print("World: %d failed" % _failures)
	quit(1 if _failures else 0)


func _case(description: String, test: Callable) -> void:
	if await test.call() == true:
		print("PASS: ", description)
	else:
		_fail(description)


func _weather_key(echo := false) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	key.echo = echo
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	var release := InputEventKey.new()
	release.physical_keycode = KEY_F
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _snowfall() -> bool:
	_world.call("set_day_seconds", 0.0)
	var sun := _world.get_node("Sun") as DirectionalLight3D
	var clear := sun.light_energy
	_weather_key()
	_weather_key(true)
	_world.call("_process", 2.0)
	var flakes := _world.get_node_or_null("Snowfall") as MultiMeshInstance3D
	if flakes == null or not flakes.visible or sun.light_energy >= clear:
		return false
	_weather_key()
	_world.call("_process", 2.0)
	_world.call("_process", 30.0)
	return not flakes.visible and is_equal_approx(sun.light_energy, clear)


func _snow_cover() -> bool:
	var haze := _world.get_node("CityBackdrop/DistanceHaze").material_override as ShaderMaterial
	if haze.get_shader_parameter("snow_cover") != 0.0:
		return false
	_weather_key()
	_world.call("_process", 5.0)
	var partial: float = haze.get_shader_parameter("snow_cover")
	_world.call("set_day_seconds", 900.0)
	var bed := _world.get_node_or_null("Roof/SnowBed") as MeshInstance3D
	if bed == null or not bed.visible or not bed.mesh is PlaneMesh or bed.mesh.subdivide_width < 1:
		return false
	if bed.material_override.get_shader_parameter("snow_cover") != partial:
		return false
	if partial <= 0.0 or partial >= 1.0 or haze.get_shader_parameter("snow_cover") != partial:
		return false
	_world.call("_process", 60.0)
	if haze.get_shader_parameter("snow_cover") != 1.0:
		return false
	_weather_key()
	_world.call("_process", 2.0)
	var melting: float = haze.get_shader_parameter("snow_cover")
	_world.call("_process", 60.0)
	_world.call("set_day_seconds", 0.0)
	return not bed.visible and melting > 0.0 and melting < 1.0 and haze.get_shader_parameter("snow_cover") == 0.0


func _tracks() -> bool:
	if not _world.has_method("track_steps"):
		return false
	_weather_key()
	_world.call("_process", 25.0)
	var snow := _world.get_node("Roof/SnowBed").material_override as ShaderMaterial
	_world.call("track_steps", Vector3.ZERO, true)
	_world.call("track_steps", Vector3.RIGHT, true)
	_world.call("track_steps", Vector3.RIGHT, true)
	_world.call("track_steps", Vector3(2, 0.1, 0), false)
	var count: int = snow.get_shader_parameter("step_count")
	_world.call("_process", 3.0)
	var marks: PackedVector4Array = snow.get_shader_parameter("steps").duplicate()
	_world.call("_process", 6.0)
	var cleared: bool = snow.get_shader_parameter("step_count") == 0
	_weather_key()
	_world.call("_process", 15.0)
	_world.call("set_day_seconds", 0.0)
	return count == 1 and marks[0].w > 0.0 and marks[0].w < 1.0 and cleared


func _sills() -> bool:
	var row := _world.get_node("CityBackdrop/NearbyHouses")
	var caps := row.find_children("SnowCaps", "MultiMeshInstance3D", true, false)
	if caps.size() != row.get_child_count():
		return false
	_weather_key()
	_world.call("_process", 12.0)
	var covered := true
	for cap: MultiMeshInstance3D in caps:
		covered = covered and cap.visible and cap.multimesh.instance_count > 10 \
			and cap.material_override.get_shader_parameter("snow_cover") == 0.5
	_weather_key()
	_world.call("_process", 15.0)
	_world.call("set_day_seconds", 0.0)
	return covered and caps.all(func(cap): return not cap.visible)


func _street_traffic() -> bool:
	const FLEET_SIZE := 15
	const SPAN := 96.0
	var streets := _world.get_node_or_null("CityBackdrop/Streets")
	if streets == null or streets.get_child_count() != 3:
		return false
	var fleets: Array[MultiMesh] = []
	var lights: Array[MultiMesh] = []
	for street in streets.get_children():
		var cars := street.get_node_or_null("Traffic/Cars") as MultiMeshInstance3D
		var headlights := street.get_node_or_null("Traffic/Headlights") as MultiMeshInstance3D
		if cars == null or headlights == null or not cars.visible:
			return false
		fleets.append(cars.multimesh)
		lights.append(headlights.multimesh)
		if cars.multimesh.instance_count != FLEET_SIZE:
			return false

	var previous: Array[PackedFloat32Array] = []
	var previous_speed := PackedFloat32Array()
	previous_speed.resize(FLEET_SIZE * fleets.size())
	for fleet in fleets:
		previous.append(fleet.buffer)
	var turned := false
	var wrapped := false
	var varied_speed := false
	var passed := false
	var street_z: Array[float] = []
	for street: Node3D in streets.get_children():
		street_z.append(street.position.z)
	var lead: Node = streets.get_child(0).get_node("Traffic")
	for frame in 3600:
		lead.call("_process", 1.0 / 60.0)
		var positions := PackedVector2Array()
		for road in fleets.size():
			var buffer := fleets[road].buffer
			if buffer.size() != FLEET_SIZE * 12 or buffer != lights[road].buffer:
				return false
			for i in FLEET_SIZE:
				var slot := i * 12
				var sample := road * FLEET_SIZE + i
				var at := Vector2(buffer[slot + 3], buffer[slot + 11])
				var before := Vector2(previous[road][slot + 3], previous[road][slot + 11])
				var forward := Vector2(buffer[slot], buffer[slot + 8])
				if absf(at.x) > SPAN * 0.5 or absf(forward.length() - 1.0) > 0.001:
					return false
				positions.append(at + Vector2(0, street_z[road]))
				if absf(forward.y) > 0.98 and absf(absf(at.x - 14.0) - 1.35) < 0.12:
					turned = true
				for z in street_z:
					var offset := at.y + street_z[road] - z
					if absf(forward.x) > 0.95 and offset * forward.x < -0.8 and absf(offset) < 1.6 and absf(at.x - 14.0) > 9.0:
						passed = true
				if absf(at.x - before.x) > SPAN * 0.5:
					if absf(at.x) < 46.8 or absf(before.x) < 46.8:
						return false
					wrapped = true
					continue
				var speed := at.distance_to(before) * 60.0
				if speed > 10.1:
					return false
				if frame > 1 and absf(speed - previous_speed[sample]) > 0.7:
					print('speed ', frame, ' ', sample, ' ', speed, ' ', previous_speed[sample], ' at ', at)
					return false
				varied_speed = varied_speed or (speed > 0.2 and speed < 4.5)
				previous_speed[sample] = speed
			previous[road] = buffer
		for i in positions.size():
			for j in range(i + 1, positions.size()):
				if positions[i].distance_squared_to(positions[j]) < 2.15 * 2.15:
					print('separation ', frame, ' ', i, ' ', j, ' ', positions[i], ' ', positions[j])
					return false
	return turned and wrapped and varied_speed and passed



func _roof() -> bool:
	return _has_floor(SPAWN) and _can_approach(Vector3(-2.65, 0.05, -0.25)) \
		and _can_approach(Vector3(0.85, 0.05, -0.25)) \
		and _can_approach(Vector3(4.2, 0.05, -2.0)) \
		and not _walk_clear(Vector3(0, 0.05, 4), Vector3(0, 0.05, 7)) \
		and not _walk_clear(Vector3(0, 0.05, 3), Vector3(-9, 0.05, 3)) \
		and not _walk_clear(Vector3(0, 0.05, 3), Vector3(9, 0.05, 3))


func _guard_facing() -> bool:
	var guards := _world.get_node("AirKiosk").find_children("*", "Sprite3D", true, false)
	if guards.size() != 2:
		return false
	var camera := Camera3D.new()
	_world.add_child(camera)
	camera.make_current()
	var anchors: Array[Vector3] = []
	for guard: Sprite3D in guards:
		anchors.append(guard.global_position)
	var correct := true
	for at: Vector3 in [Vector3(-5.9, 1.65, -0.8), Vector3(0.6, 1.65, -0.8),
			Vector3(-2.65, 2.50, -4.4)]:
		camera.global_position = at
		await process_frame
		await process_frame
		for i in guards.size():
			var guard := guards[i] as Sprite3D
			var direction := (at - anchors[i]) * Vector3(1, 0, 1)
			correct = correct and guard.global_basis.z.dot(direction.normalized()) > 0.999 \
				and guard.global_basis.y.is_equal_approx(Vector3.UP) \
				and guard.global_position.is_equal_approx(anchors[i])
	camera.free()
	return correct and _interactions()


func _start_view() -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.position = SPAWN + Vector3.UP * 1.65
	camera.fov = 70.0
	camera.near = 0.025
	viewport.add_child(camera)
	camera.make_current()
	var size := Vector2(viewport.size)
	var frame := Rect2(size * 0.08, size * 0.84)
	var last_x := 0.0
	var visible := true
	for text in ["ПРИЁМ ВОЗДУХА", "100.00%", "МОСТ"]:
		var sign := _find_label(text)
		if sign == null:
			visible = false
			break
		var screen := camera.unproject_position(sign.global_position)
		if camera.is_position_behind(sign.global_position) or not frame.has_point(screen) or screen.x <= last_x:
			visible = false
			break
		last_x = screen.x
	var crossing := Vector3(4.2, 0.05, -6.6)
	visible = visible and not camera.is_position_behind(crossing) \
		and frame.has_point(camera.unproject_position(crossing))
	viewport.free()
	return visible


func _wind() -> bool:
	var hem := _world.find_child("CanvasHem", true, false) as Node3D
	if hem == null:
		return false
	var before := hem.rotation.x
	var eye := Vector3(-2.65, 1.65, -0.25)
	var direction := eye.direction_to(Vector3(-2.65, 1.02, -2.36))
	var hit := _ray(eye, eye + direction * 3.5)
	await create_timer(0.15).timeout
	await physics_frame
	var after := _ray(eye, eye + direction * 3.5)
	return not is_equal_approx(before, hem.rotation.x) and not hit.is_empty() \
		and not after.is_empty() and hit.collider == after.collider \
		and hit.position.is_equal_approx(after.position)


func _bridge() -> bool:
	var start := Vector3(4.2, 0.05, -2.0)
	var finish := Vector3(4.2, 0.05, -9.25)
	var gap := Vector3(4.2, 0.05, -6.6)
	if _walk_clear(start, finish) or _has_floor(gap) or not _has_floor(finish):
		return false
	if _walk_clear(start + Vector3.UP*1.5, finish + Vector3.UP*1.5):
		return false
	if not _world.has_method("open_bridge"):
		return false
	_world.call("open_bridge")
	await create_timer(0.3).timeout
	await physics_frame
	if _walk_clear(start, finish) or _has_floor(gap):
		return false
	_world.call("open_bridge")
	await create_timer(0.8).timeout
	await physics_frame
	if not _walk_clear(start, finish) or _find_label("ПРОХОД ОТКРЫТ") == null:
		return false
	for z in [-4.85, -5.5, -6.6, -7.6, -8.35, -8.45]:
		if not _has_floor(Vector3(4.2, 0.05, z)):
			return false
	_world.call("open_bridge")
	await physics_frame
	return _walk_clear(start, finish)


func _air() -> bool:
	if not _world.has_method("set_air"):
		return false
	var readout := _find_label("100.00%")
	var environments := _world.find_children("*", "WorldEnvironment", true, false)
	var suns := _world.find_children("*", "DirectionalLight3D", true, false)
	if readout == null or environments.size() != 1 or suns.size() != 1:
		return false
	var env: Environment = environments[0].environment
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	var sun := suns[0] as DirectionalLight3D
	var clear_sky := sky.sky_top_color
	var clear_sun := sun.light_color
	var clear_energy := sun.light_energy
	_world.call("set_air", 80.0)
	var cooler_energy := sun.light_energy
	var cooler_sun := sun.light_color
	var cooler_sky := sky.sky_top_color
	if readout.text != "80.00%" or cooler_energy >= clear_energy or cooler_sun.b <= clear_sun.b:
		return false
	_world.call("set_air", 79.876)
	if readout.text != "79.88%" or sun.light_energy >= cooler_energy:
		return false
	_world.call("set_air", 10.0)
	if readout.text != "10.00%" or sun.light_energy >= cooler_energy * 0.5 \
		or sky.sky_top_color.s >= cooler_sky.s:
		return false
	_world.call("set_air", 100.0)
	return readout.text == "100.00%" and sky.sky_top_color == clear_sky \
		and is_equal_approx(sun.light_energy, clear_energy)


func _find_label(text: String) -> Label3D:
	for node in _world.find_children("*", "Label3D", true, false):
		if node.text == text:
			return node as Label3D
	return null


func _interactions() -> bool:
	var shop_eye := Vector3(-2.65, 1.65, -0.25)
	var bridge_eye := Vector3(4.2, 1.65, -2.0)
	return _focus(shop_eye, Vector3(-3.34, 1.85, -3.05)) == "sell" \
		and _focus(shop_eye, Vector3(-1.96, 1.86, -3.05)) == "sell" \
		and _focus(shop_eye, Vector3(-2.65, 1.02, -2.36)) == "" \
		and _focus(bridge_eye, Vector3(5.35, 1.48, -4.12)) == "bridge" \
		and _board_blocks_focus() \
		and _focus(SPAWN + Vector3.UP * 1.65, Vector3(-2.65, 1.02, -2.36)) == "" \
		and _focus(SPAWN + Vector3.UP * 1.65, Vector3(5.35, 1.48, -4.12)) == ""


func _closed_shop() -> bool:
	var eye := Vector3(-5, 1.65, -0.4)
	var target := Vector3(-6, 1.65, -2.65)
	var hit := _ray(eye, target, 1)
	var sign := _find_label("МАГАЗИН")
	return _find_label("ЗАКРЫТО") == null and not hit.is_empty() and hit.collider is StaticBody3D and sign != null \
		and hit.collider.is_ancestor_of(sign) and hit.collider.collision_layer == 1 \
		and not hit.collider.has_meta("interaction") \
		and eye.distance_squared_to(hit.position) < eye.distance_squared_to(target) \
		and _focus(eye, target) == "" \
		and not _walk_clear(Vector3(-5, 0.05, -0.4), Vector3(-6, 0.05, -2.65))


func _board_blocks_focus() -> bool:
	var front := _ray(Vector3(0.85, 1.65, -0.25), Vector3(0.85, 1.65, -3.5))
	return not front.is_empty() and front.collider.collision_layer == 1 \
		and not front.collider.has_meta("interaction")


func _focus(eye: Vector3, target: Vector3) -> String:
	var hit := _ray(eye, eye + eye.direction_to(target) * 3.5)
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.collider.collision_layer != 2:
		return ""
	return hit.collider.get_meta("interaction", "")


func _can_approach(approach: Vector3) -> bool:
	return _has_floor(approach) and _walk_clear(SPAWN, approach)


func _has_floor(feet: Vector3) -> bool:
	var hit := _ray(feet + Vector3.UP * 0.5, feet + Vector3.DOWN, 1)
	return not hit.is_empty() and is_zero_approx(hit.position.y)


func _walk_clear(from: Vector3, to: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	var cast := PhysicsShapeQueryParameters3D.new()
	cast.shape = capsule
	cast.transform.origin = from + Vector3.UP * 0.85
	cast.motion = to - from
	cast.collision_mask = 11
	return is_equal_approx(_space.cast_motion(cast)[0], 1.0)


func _ray(from: Vector3, to: Vector3, mask: int = 3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))


func _fail(message: String) -> void:
	_failures += 1
	printerr("FAIL: ", message)


func _timed_out() -> void:
	_fail("Раннер не завершил проверки вовремя")
	quit(1)


func _day_cycle() -> bool:
	if not _world.has_method("set_day_seconds"):
		return false
	var sun := _world.get_node("Sun") as DirectionalLight3D
	var beams := _world.find_child("LampBeams", true, false) as MultiMeshInstance3D
	var lamps := _world.find_child("LampHoods", true, false) as MultiMeshInstance3D
	if beams == null or lamps == null or beams.multimesh.instance_count != lamps.multimesh.instance_count:
		return false
	var light := beams.material_override as ShaderMaterial
	if light.get_shader_parameter("night") > 0.01:
		return false
	var day := sun.light_energy
	_world.call("set_day_seconds", 630.0)
	var dusk := sun.light_energy
	_world.call("set_day_seconds", 900.0)
	var night := sun.light_energy
	if light.get_shader_parameter("night") < 0.99:
		return false
	_world.call("set_day_seconds", 1140.0)
	var dawn := sun.light_energy
	_world.call("set_day_seconds", 1199.75)
	_world.call("_process", 0.25)
	return day > dusk and dusk > night and dawn > night and dawn < day \
		and is_equal_approx(sun.light_energy, day)


func _signals() -> bool:
	var traffic := _world.get_node("CityBackdrop/Streets/Street1/Traffic")
	var fleet := (traffic.get_node("Cars") as MultiMeshInstance3D).multimesh
	var waiting := PackedInt32Array([-1, -1])
	var departed := 0
	var old := fleet.buffer
	for i in 1680:
		traffic.call("_process", 1.0 / 60.0)
		var sample := fleet.buffer
		var tint: Color = traffic.road_lighting.get_shader_parameter("signal_color")
		for car in fleet.instance_count:
			var slot := 12 * car
			var heading := sample[slot]
			var x := sample[slot + 3]
			var z := sample[slot + 11]
			if absf(heading) < 0.999 or absf(absf(z) - 1.35) > 0.001:
				continue
			var lane := 0 if heading > 0 else 1
			var line := 9.0 if lane == 0 else 19.0
			if tint.r > tint.g * 2.0 and absf(x - line) < 0.035 and absf(x - old[slot + 3]) < 0.0005:
				waiting[lane] = car
			elif tint.g > tint.r * 2.0 and waiting[lane] == car and (x - line) * heading > 0.5:
				departed |= 1 << lane
		old = sample
		if departed == 3:
			return true
	return false


func _windows() -> bool:
	var city := _world.get_node("CityBackdrop")
	var fog := city.get_node_or_null("DistanceHaze") as MeshInstance3D
	if fog == null or not fog.material_override is ShaderMaterial:
		return false
	var lit := 0
	_world.call("set_day_seconds", 900.0)
	for name in ["RoseHouse", "SageHouse", "PeachHouse"]:
		for model: MeshInstance3D in city.get_node(name).find_children("*", "MeshInstance3D", true, false):
			for i in model.mesh.get_surface_count():
				var source := model.mesh.surface_get_material(i)
				if source != null and source.resource_name == "Amber window glass":
					var glass := model.get_surface_override_material(i) as ShaderMaterial
					if glass != null and glass.get_shader_parameter("night") > 0.99:
						lit += 1
	_world.call("set_day_seconds", 0.0)
	return lit == 3 and city.get_node("Skyline").find_children("Setback*", "Node3D", false, false).size() >= 12


func _atmosphere() -> bool:
	var lamps := _world.find_child("LampBeams",true,false) as MultiMeshInstance3D
	var grade := (_world.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment).environment
	var steam := _world.find_child("ChimneyVapor",true,false) as GPUParticles3D
	if lamps == null or grade == null or steam == null:
		return false
	var volume := lamps.multimesh.mesh as CylinderMesh
	var curve := grade.adjustment_color_correction as GradientTexture1D
	_world.call("set_day_seconds", 900.0)
	var night := curve.gradient.get_color(1)
	_world.call("set_day_seconds", 0.0)
	return volume != null and volume.bottom_radius > volume.top_radius and steam.emitting \
		and grade.adjustment_enabled and night != curve.gradient.get_color(1)


func _attachments() -> bool:
	var roofs := {}
	var bounds: Array[AABB] = []
	var skyline := _world.get_node("CityBackdrop/Skyline")
	for tower in skyline.get_children():
		if tower.name.begins_with("Setback"):
			var previous := AABB()
			for part in tower.get_children():
				if part is MeshInstance3D and part.material_override is ShaderMaterial:
					var footprint := AABB(part.position - part.scale*0.5, part.scale)
					if previous.has_volume():
						if not is_equal_approx(previous.end.y, footprint.position.y):
							return false
						if not previous.grow(0.001).has_point(Vector3(footprint.end.x, previous.end.y, footprint.end.z)) \
								or not previous.grow(0.001).has_point(footprint.position):
							return false
					previous = footprint
			if not previous.has_volume():
				return false
			tower = tower.get_child(0)
		if tower is MeshInstance3D and tower.material_override is ShaderMaterial:
			var size: Vector3 = tower.scale
			var volume := AABB(tower.global_position - size*0.5, size).grow(0.23)
			for other in bounds:
				if volume.intersects(other):
					return false
			bounds.append(volume)
			roofs[Vector2(tower.global_position.x,tower.global_position.z)] = tower.position.y + size.y*0.5
	for hip in skyline.find_children("HippedRoof*", "Node3D", false, false):
		var key := Vector2(hip.position.x, hip.position.z)
		if not roofs.has(key) or not is_equal_approx(hip.position.y - 1.22, roofs[key]):
			return false
	for style in 6:
		for width: float in [6.65, 9.0]:
			var details := preload("res://game/world/architecture.gd").new()
			details.dress(Vector3.ZERO, width, Color.WHITE, style, 0, false)
			var parts: Array[AABB] = []
			for pose: Transform3D in details._boxes + details._round:
				parts.append(pose * AABB(-Vector3.ONE*0.5, Vector3.ONE))
			details.free()
			# Traverse contacts starting at the wall and the top of its coping.
			var connected: Array[AABB] = [AABB(Vector3(-width/2,-20,-width*0.42),
				Vector3(width,20.105,width*0.84))]
			while not connected.is_empty():
				var support: AABB = connected.pop_back()
				for j in range(parts.size()-1,-1,-1):
					if support.intersects(parts[j]):
						connected.append(parts.pop_at(j))
			if not parts.is_empty():
				print("Detached detail: ",style,parts)
				return false
	return not bounds.is_empty()


func _house_clearance() -> bool:
	var city := _world.get_node("CityBackdrop")
	var structures := city.get_node("NearbyHouses").get_children()
	for name in ["RoseHouse", "SageHouse", "PeachHouse"]:
		structures.append(city.get_node(name))
	var occupied: Array[AABB] = []
	for building: MeshInstance3D in city.get_node("StreetFrontage").get_children():
		occupied.append(building.global_transform * building.get_aabb())
	for house in structures:
		var bounds := AABB()
		for part: GeometryInstance3D in house.find_children("*", "GeometryInstance3D", true, false):
			var box := AABB()
			if part is MultiMeshInstance3D:
				box = part.global_transform * part.multimesh.custom_aabb
			elif part is MeshInstance3D:
				box = part.global_transform * part.get_aabb()
			else:
				continue
			bounds = bounds.merge(box) if bounds.has_volume() else box
		if bounds.size.y < 15.0:
			print("Missing house bounds: ", house.name, bounds)
			return false
		for other in occupied:
			if bounds.grow(0.5).intersects(other):
				print("House overlap: ", house.name, bounds, other)
				return false
		occupied.append(bounds)
	return true


func _nearby_houses() -> bool:
	var row := _world.get_node_or_null("CityBackdrop/NearbyHouses")
	if row == null or row.get_child_count() != 11 or not row.has_node("Ivy"):
		return false
	var sides := {}
	var angles: Array[float] = []
	for house: Node3D in row.get_children():
		var offset := Vector2(house.position.x, house.position.z)
		if offset.length() < 20.0 or offset.length() > 41.0:
			return false
		if absf(offset.y) > absf(offset.x):
			sides["rear" if offset.y > 0 else "front"] = true
		else:
			sides["left" if offset.x < 0 else "right"] = true
		for angle in angles:
			if absf(angle_difference(offset.angle(), angle)) < deg_to_rad(19):
				return false
		angles.append(offset.angle())
	return sides.size() == 4


func _city() -> bool:
	var city := _world.get_node("CityBackdrop")
	for path in ["SageHouse/Terrace", "RoseHouse/Chimneys", "PeachHouse/WaterTank"]:
		if not city.has_node(path):
			return false
	var trim := city.get_node_or_null("Architecture/Cornices") as MultiMeshInstance3D
	if trim == null or trim.multimesh.instance_count < 60:
		return false
	var styles := {}
	for tower in city.get_node("Skyline").get_children():
		if tower is MeshInstance3D and tower.material_override is ShaderMaterial:
			var paint := tower.material_override as ShaderMaterial
			if not paint.get_shader_parameter("surface_map") is Texture2D:
				return false
			styles[paint.get_shader_parameter("style")] = true
	return styles.size() >= 4


func _shadows() -> bool:
	var crowd := _world.find_child("Pedestrians", true, false) as MultiMeshInstance3D
	if crowd == null or crowd.multimesh.instance_count != 24:
		return false
	var start := crowd.multimesh.buffer
	crowd.get_parent().call("_process", 0.25)
	var end := crowd.multimesh.buffer
	if start.size() != 288 or end.size() != 288:
		return false
	for i in 24:
		var offset := i * 12
		if end[offset + 7] <= 0.145 or absf(start[offset + 3] - end[offset + 3]) > 0.54:
			return false
	return start != end


func _flowers() -> bool:
	var city := _world.get_node("CityBackdrop")
	for path in ["SageHouse/Terrace", "Architecture", "NearbyHouses/Gardens", "NearbyHouses/Mansard"]:
		var flowers := city.get_node_or_null(path + "/FlowerBoxes") as MultiMeshInstance3D
		if flowers == null or flowers.multimesh.instance_count == 0:
			return false
		if flowers.multimesh.mesh.get_surface_count() < 2:
			return false
		var material := flowers.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
		if material == null or material.albedo_texture == null:
			return false
		# Two balconies on each of four walls, every other floor.
		if path.ends_with("Mansard") and flowers.multimesh.instance_count != 40:
			return false
	return true
