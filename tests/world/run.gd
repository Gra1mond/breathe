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
	await _case("Сумерки, ночь и возврат дня", _day_cycle)
	await _case("Три дороги с 15 машинами, цикл скрыт тоннелями", _street_traffic)
	await _case("Остановка у перехода и старт на зелёный", _signals)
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


func _street_traffic() -> bool:
	const SPAN := 96.0
	const STEP := 7.0 / 60.0
	const EPSILON := 0.001
	var streets := _world.get_node_or_null("CityBackdrop/Streets")
	if streets == null or streets.get_child_count() != 3:
		return false
	var fleets: Array[MultiMesh] = []
	for street in streets.get_children():
		var cars := street.get_node_or_null("Traffic/Cars") as MultiMeshInstance3D
		if cars == null or not cars.visible:
			return false
		fleets.append(cars.multimesh)

	var previous: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var moves := [0, 0, 0]
	var wraps := [0, 0, 0]
	for frame in 121:
		await process_frame
		for road in fleets.size():
			var fleet := fleets[road]
			if fleet.instance_count != 15 or fleet.visible_instance_count not in [-1, 15]:
				return false
			var buffer := fleet.buffer
			if buffer.size() != 180:
				return false
			var forward: Array[float] = []
			var reverse: Array[float] = []
			for index in 15:
				var x := buffer[12 * index + 3]
				var z := buffer[12 * index + 11]
				if not is_equal_approx(absf(z), 1.35) or absf(z) + 0.84 > 2.7 or absf(x) > SPAN * 0.5:
					return false
				var lane := forward if z > 0.0 else reverse
				lane.append(x)
				if frame == 0:
					continue
				var old_x := previous[road][12 * index + 3]
				var dx := (x - old_x) * signf(z)
				var lane_bit := 1 if z > 0.0 else 2
				if absf(dx - STEP) <= EPSILON:
					moves[road] |= lane_bit
				elif absf(old_x) > 46.8 and absf(x) > 46.8 and absf(dx + SPAN - STEP) <= EPSILON:
					wraps[road] |= lane_bit
				else:
					return false
			if forward.size() != 8 or reverse.size() != 7:
				return false
			for lane: Array[float] in [forward, reverse]:
				lane.sort()
				for i in range(1, lane.size()):
					if lane[i] - lane[i - 1] < 2.2:
						return false
				if lane[0] + SPAN - lane[-1] < 2.2:
					return false
			previous[road] = buffer
	return moves == [3, 3, 3] and wraps == [3, 3, 3]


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
		and _focus(shop_eye, Vector3(-2.65, 1.02, -2.36)) == "sell" \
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
	cast.collision_mask = 3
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
	var day := sun.light_energy
	_world.call("set_day_seconds", 630.0)
	var dusk := sun.light_energy
	_world.call("set_day_seconds", 900.0)
	var night := sun.light_energy
	_world.call("set_day_seconds", 1140.0)
	var dawn := sun.light_energy
	_world.call("set_day_seconds", 1199.75)
	_world.call("_process", 0.25)
	return day > dusk and dusk > night and dawn > night and dawn < day \
		and is_equal_approx(sun.light_energy, day)


func _signals() -> bool:
	var traffic := _world.get_node("CityBackdrop/Streets/Street1/Traffic")
	var fleet := (traffic.get_node("Cars") as MultiMeshInstance3D).multimesh
	for i in 420:
		traffic.call("_process", 1.0 / 60.0)
	var stopped := fleet.buffer
	for i in 30:
		traffic.call("_process", 1.0 / 60.0)
	var lanes := 0
	for i in 15:
		var slot := i * 12 + 3
		var line := 9.0 if i < 8 else 19.0
		if is_equal_approx(stopped[slot], line) and fleet.buffer[slot] == stopped[slot]:
			lanes |= 1 if i < 8 else 2
	for i in 180:
		traffic.call("_process", 1.0 / 60.0)
	for i in 15:
		if stopped[i * 12 + 3] == fleet.buffer[i * 12 + 3]:
			return false
	return lanes == 3
