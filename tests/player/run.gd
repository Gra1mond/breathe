extends SceneTree

const PLAYER := preload("res://game/player/player.tscn")


class RecordingState extends RefCounted:
	var bridge_open := false
	var collected_seconds := 0.0
	var sales := 0
	var selected := 0
	var collected_slots: Array[int] = []
	var can_afford_bridge := false
	var purchase_attempts := 0

	func select_slot(index: int) -> void:
		selected = index

	func collect(seconds: float) -> bool:
		collected_slots.append(selected)
		var added := selected == 0
		if added:
			collected_seconds += seconds
		return added

	func sell() -> float:
		sales += 1
		return 0.05

	func buy_bridge() -> bool:
		purchase_attempts += 1
		bridge_open = can_afford_bridge
		return bridge_open


var _arena: Node3D
var _player: CharacterBody3D
var _state: RecordingState
var _failures := 0
var _passed := 0


func _initialize() -> void:
	await process_frame
	for test in [_view_over_rail, _focus_obeys_line_of_sight, _hold_does_not_turn_into_a_sale,
			_sprint_interrupts_collection, _slot_selection_precedes_collection,
			_bridge_requires_a_new_press_and_ends_control, _mouse_looks_only_while_captured,
			_mouse_aim_controls_interaction, _turn_during_press]:
		_spawn_player()
		var before := _failures
		if await test.call() != true:
			_expect(false, "%s: тест не завершился" % test.get_method())
		if _failures == before:
			_passed += 1
			print("PASS ", test.get_method())
		_arena.free()
	print("Player: %d passed, %d failed" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


func _spawn_player() -> void:
	_arena = Node3D.new()
	root.add_child(_arena)
	_box(Vector3(0, -0.5, 4), Vector3(20, 1, 20), 1)
	_player = PLAYER.instantiate()
	_player.position = Vector3(0, 0.05, 4)
	_arena.add_child(_player)
	_state = RecordingState.new()
	_player.bind(_state)


func _box(center: Vector3, size: Vector3, layer: int, target: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = layer
	if not target.is_empty():
		body.set_meta(&"interaction", target)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	_arena.add_child(body)
	return body


func _step(count: int = 2) -> void:
	for tick in count:
		await physics_frame


func _key(code: Key, pressed: bool, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.location = location
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse_button(button: MouseButton, pressed: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse_motion(offset: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = offset
	event.screen_relative = offset
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)


func _mouse_looks_only_while_captured() -> bool:
	var camera: Camera3D = _player.get_node("Camera")
	await _step()
	_mouse_motion(Vector2(100, -50))
	await _step()
	_expect(camera.global_basis.z.x < 0.0 and camera.global_basis.z.y < 0.0,
		"мышь поворачивает взгляд вправо и вверх")
	_key(KEY_W, true)
	await _step()
	var forward := -camera.global_basis.z
	var flat_forward := Vector2(forward.x, forward.z).normalized()
	var walk := Vector2(_player.velocity.x, _player.velocity.z)
	_expect(is_equal_approx(walk.length(), 3.5) and walk.normalized().is_equal_approx(flat_forward),
		"ходьба следует за поворотом камеры, но наклон взгляда не замедляет её")
	_key(KEY_W, false)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	var released_view := camera.global_basis
	_mouse_motion(Vector2(100, 100))
	await _step()
	_expect(camera.global_basis == released_view, "Esc освобождает мышь и прекращает обзор")
	_mouse_button(MOUSE_BUTTON_LEFT)
	_mouse_button(MOUSE_BUTTON_LEFT, false)
	_mouse_motion(Vector2(0, 100000))
	await _step()
	_expect(camera.rotation.x < 0.0 and camera.rotation.x > -PI / 2.0,
		"ЛКМ возвращает обзор, большой поворот не переворачивает камеру")
	return true


func _mouse_aim_controls_interaction() -> bool:
	_box(Vector3(0, 2.7, 2), Vector3(0.5, 0.5, 0.2), 2, "sell")
	await _step(12)
	_expect(_player.focus == &"", "продавец выше центра кадра не в фокусе")
	# Ищем продавца реальным вводом мыши, не меняя трансформ камеры напрямую.
	for attempt in 20:
		_mouse_motion(Vector2(0, -20))
		await _step()
		if _player.focus == &"sell":
			break
	_expect(_player.focus == &"sell", "прицел поднимается вместе с камерой до продавца")
	_key(KEY_E, true)
	await _step()
	_key(KEY_E, false)
	_expect(_state.sales == 1, "E продаёт после наведения мышью")
	return true


func _turn_during_press() -> bool:
	var target := _box(Vector3(0, 1.65, 2), Vector3(0.8, 0.8, 0.2), 2, "sell")
	await _step(12)
	for action in ["sell", "bridge"]:
		target.set_meta("interaction", action)
		_mouse_motion(Vector2(0, 320))
		await _step()
		_expect(_player.focus == &"", "Перед нажатием смотрим мимо цели")
		_key(KEY_E, true)
		_mouse_motion(Vector2(0, -320))
		await _step()
		_expect(_player.focus == StringName(action), "Поворот навёл прицел на цель")
		_expect(_state.sales == 0 and _state.purchase_attempts == 0,
			"Поворот после E в том же такте не вызывает " + action)
		_key(KEY_E, false)
		await _step()
	# Обратный порядок: поворот ДО нажатия учитывается сразу.
	_mouse_motion(Vector2(0, 320))
	await _step()
	_mouse_motion(Vector2(0, -320))
	_key(KEY_E, true)
	await _step()
	_key(KEY_E, false)
	_expect(_state.purchase_attempts == 1, "Нажатие после поворота использует новый прицел")
	return true


func _focus_obeys_line_of_sight() -> bool:
	var changes: Array[StringName] = []
	_player.focus_changed.connect(func(target: StringName) -> void: changes.append(target))
	var seller := _box(Vector3(0, 1.65, 0.3), Vector3(0.5, 0.5, 0.2), 2, "sell")
	await _step()
	_expect(_player.focus == &"", "продавец за 3,5 м не в фокусе")
	seller.position.z = 0.65
	await _step()
	_expect(_player.focus == &"sell", "продавец в пределах 3,5 м и прямо перед камерой")
	var cover := _box(Vector3(0, 1.65, 2), Vector3(0.5, 0.5, 0.2), 1)
	await _step()
	_expect(_player.focus == &"", "окружение закрывает продавца")
	cover.free()
	var panel := _box(Vector3(0, 1.65, 2), Vector3(0.5, 0.5, 0.2), 2, "bridge")
	_box(Vector3(0, 1.65, 3), Vector3(0.5, 0.5, 0.2), 4, "sell")
	await _step()
	_expect(_player.focus == &"bridge", "видна ближайшая панель, слой 4 игнорируется")
	panel.set_meta(&"interaction", "air")
	await _step()
	_expect(_player.focus == &"", "стойка воздуха не принимает пакеты и закрывает продавца")
	_player.rotation.y = PI
	await _step()
	_expect(changes == [&"sell", &"", &"bridge", &""], "сигнал только при смене цели")
	return true


func _hold_does_not_turn_into_a_sale() -> bool:
	_box(Vector3(0, 1.65, 5.5), Vector3(0.5, 0.5, 0.2), 2, "sell")
	await _step()
	_key(KEY_E, true)
	await _step()
	var first_fill := _state.collected_seconds
	_expect(first_fill > 0.0, "можно собирать воздух, отвернувшись от ларька")
	_player.rotation.y = PI
	await _step()
	_expect(_player.focus == &"sell", "после поворота виден продавец")
	_expect(_state.sales == 0 and _state.collected_seconds > first_fill,
		"поворот с удержанием E не меняет сбор на продажу")
	_key(KEY_E, false)
	await _step()
	var released_fill := _state.collected_seconds
	await _step()
	_expect(_state.collected_seconds == released_fill, "отпускание E прекращает сбор")
	_key(KEY_E, true)
	await _step(4)
	_expect(_state.sales == 1, "новое нажатие продаёт ровно один раз")
	_player.rotation.y = 0.0
	await _step()
	_expect(_state.collected_seconds == released_fill, "удержание после продажи не начинает сбор")
	_key(KEY_E, false)
	return true


func _sprint_interrupts_collection() -> bool:
	await _step(12)
	_expect(_player.is_on_floor() and absf(_player.position.y) < 0.01, "игрок оседает на пол крыши")
	_key(KEY_W, true)
	await _step()
	var walk := Vector2(_player.velocity.x, _player.velocity.z).length()
	_expect(walk > 0.0 and _player.position.z < 4.0, "W ведёт вперёд по −Z")
	_key(KEY_D, true)
	await _step()
	_expect(is_equal_approx(Vector2(_player.velocity.x, _player.velocity.z).length(), walk)
		and _player.velocity.x > 0.0, "диагональ не ускоряет ходьбу")
	_key(KEY_D, false)
	_key(KEY_E, true)
	await _step()
	var fill := _state.collected_seconds
	_expect(_player.velocity.z < 0.0 and absf(_player.velocity.z) < walk and fill > 0.0,
		"пакет наполняется на ходу медленнее обычной ходьбы")
	_key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)
	await _step()
	_expect(_state.collected_seconds > fill and absf(_player.velocity.z) < walk,
		"правый Shift не прерывает сбор и не ускоряет ходьбу")
	_key(KEY_SHIFT, false, KEY_LOCATION_RIGHT)
	fill = _state.collected_seconds
	_key(KEY_SHIFT, true, KEY_LOCATION_LEFT)
	await _step()
	_expect(absf(_player.velocity.z) > walk and _state.collected_seconds == fill,
		"левый Shift ускоряет, немедленно прерывает сбор и сохраняет объём")
	_key(KEY_SHIFT, false, KEY_LOCATION_LEFT)
	await _step()
	_expect(is_equal_approx(absf(_player.velocity.z), walk) and _state.collected_seconds == fill,
		"отпускание Shift при удержании E не возобновляет сбор")
	_key(KEY_E, false)
	_key(KEY_W, false)
	await _step()
	_key(KEY_E, true)
	await _step()
	_expect(_state.collected_seconds > fill, "новое нажатие E снова собирает воздух")
	_key(KEY_E, false)
	return true


func _slot_selection_precedes_collection() -> bool:
	await _step()
	_key(KEY_5, true)
	_key(KEY_E, true)
	await _step()
	_expect(_state.selected == 4 and not _state.collected_slots.is_empty()
		and _state.collected_slots[0] == 4,
		"клавиша 5 выбирает свободный слот до сбора на том же такте")
	_expect(_state.collected_seconds == 0.0, "при свободном слоте воздух не добавляется")
	_key(KEY_5, false)
	_mouse_button(MOUSE_BUTTON_WHEEL_DOWN)
	await _step()
	_expect(_state.selected == 0 and _state.collected_seconds > 0.0,
		"колесо выбирает первый слот после пятого, удержание E продолжает сбор")
	var collected := _state.collected_seconds
	_mouse_button(MOUSE_BUTTON_WHEEL_UP)
	await _step()
	_expect(_state.selected == 4 and _state.collected_seconds == collected,
		"обратная прокрутка выбирает пятый слот после первого и сохраняет собранное")
	_mouse_button(MOUSE_BUTTON_WHEEL_DOWN)
	_mouse_button(MOUSE_BUTTON_WHEEL_DOWN)
	await _step()
	_expect(_state.selected == 1, "оба щелчка колеса между тактами учитываются")
	_key(KEY_E, false)
	return true


func _bridge_requires_a_new_press_and_ends_control() -> bool:
	_box(Vector3(0, 1.65, 5.5), Vector3(0.5, 0.5, 0.2), 2, "bridge")
	await _step(12)
	_key(KEY_E, true)
	await _step()
	_player.rotation.y = PI
	await _step()
	_expect(_player.focus == &"bridge" and _state.purchase_attempts == 0,
		"сбор с удержанием E не меняется на покупку при повороте")
	_key(KEY_E, false)
	await _step()
	var fill := _state.collected_seconds
	_key(KEY_E, true)
	await _step()
	_expect(not _state.bridge_open and _state.purchase_attempts == 1, "на панели запрошена покупка; отказ не завершает игру")
	_player.rotation.y = 0.0
	_state.can_afford_bridge = true
	await _step()
	_player.rotation.y = PI
	await _step()
	_expect(_state.purchase_attempts == 1 and _state.collected_seconds == fill and not _state.bridge_open,
		"после отказа удержание не запрашивает покупку повторно и не начинает сбор")
	_key(KEY_E, false)
	# Подаём W и E между тактами: оба должны попасть в один следующий такт.
	await process_frame
	var stopped_at := _player.position
	_key(KEY_W, true)
	_key(KEY_E, true)
	await _step()
	_expect(_state.bridge_open and _state.purchase_attempts == 2,
		"после отказа новое нажатие может открыть переход")
	_expect(_player.position == stopped_at and _player.focus == &"" and _player.velocity == Vector3.ZERO,
		"успешная покупка блокирует движение уже в текущем такте и очищает фокус")
	_key(KEY_E, false)
	_key(KEY_2, true)
	var camera: Camera3D = _player.get_node("Camera")
	var finished_view := camera.global_basis
	_mouse_button(MOUSE_BUTTON_LEFT)
	_mouse_button(MOUSE_BUTTON_LEFT, false)
	_mouse_motion(Vector2(100, 100))
	await _step()
	_key(KEY_E, true)
	await _step()
	_expect(_state.selected == 0 and _state.purchase_attempts == 2 and _player.position == stopped_at,
		"после финала клавиши слотов, перемещения и действия игнорируются")
	_expect(camera.global_basis == finished_view, "после финала ЛКМ не возвращает обзор")
	_key(KEY_2, false)
	_key(KEY_E, false)
	_key(KEY_W, false)
	return true


func _view_over_rail() -> bool:
	var camera := _player.get_node("Camera") as Camera3D
	_player.position = Vector3(3.0, 0.02, 5.06)
	camera.rotation = Vector3(-1.1, PI, 0)
	for i in 30:
		await physics_frame
	_expect(camera.global_position.z > 5.1 and camera.global_position.z < 5.39, "Камера остаётся внутри ограждения")
	camera.rotation = Vector3.ZERO
	for i in 30:
		await physics_frame
	_expect(absf(camera.position.z) < 0.01, "Возврат камеры")
	return true
