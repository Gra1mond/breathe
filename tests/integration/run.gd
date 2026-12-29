extends SceneTree

const Main = preload("res://game/main.tscn")
var failures := 0
var main


func _initialize() -> void:
	create_timer(26.0).timeout.connect(func():
		push_error("Сценарий не завершился")
		quit(1))
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _key(physical: Key, pressed: bool, location := KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.location = location
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _approach(action: StringName) -> void:
	# Подойти к реальной коллизии так, чтобы проверялся игровой луч из камеры.
	for body: StaticBody3D in main.world.find_children("*", "StaticBody3D", true, false):
		if StringName(body.get_meta("interaction", "")) != action:
			continue
		var colliders := body.find_children("*", "CollisionShape3D", false, false)
		if colliders.is_empty():
			continue
		var target: Vector3 = colliders[0].global_position
		main.player.global_position = Vector3(target.x, 0.05, target.z + 2.2)
		main.player.get_node("Camera").look_at(target)
		await _ticks(4)
		if main.player.focus == action:
			return
	_check(false, "Нет доступной точки взаимодействия: " + action)


func _press_e() -> void:
	_key(KEY_E, true)
	await _ticks(2)
	_key(KEY_E, false)
	await _ticks(2)


func _run() -> void:
	main = Main.instantiate()
	root.add_child(main)
	await _ticks(5)
	var sun := main.world.get_node("SkyIllustrations/CartoonSun") as Sprite3D
	var morning := sun.position
	main.world.set_day_seconds(180.0)
	var daytime := sun.position
	_check(daytime.distance_to(morning) > 10, "Солнце проходит по небу")
	_key(KEY_N, true)
	_key(KEY_N, false)
	var moon := main.world.get_node_or_null("SkyIllustrations/Moon") as Sprite3D
	_check(moon != null and moon.visible and moon.modulate.a > 0.9, "N включает ночь с луной")
	_check(moon.position.is_equal_approx(daytime), "Луна занимает место солнца")
	main.world.set_day_seconds(990.0)
	var late := moon.position
	_check(late.distance_to(daytime) > 10, "Луна движется ночью")
	_key(KEY_T, true)
	_key(KEY_T, false)
	_check(sun.position.is_equal_approx(late), "T возвращает солнце в точку луны")
	_check(moon != null and not moon.visible, "T возвращает день")
	var camera := main.player.get_node("Camera") as Camera3D
	for start: Vector3 in [Vector3(3,0.02,4), Vector3(6,0.02,2), Vector3(-6,0.02,2), Vector3(4.2,0.02,-3)]:
		var action := "move_back"
		if start.x == 6 or start.x == -6:
			action = "move_right" if start.x > 0 else "move_left"
		elif start.z < 0:
			action = "move_forward"
		main.player.position = start
		camera.rotation = Vector3.ZERO
		await _ticks(4)
		_key(KEY_SPACE, true)
		Input.action_press("sprint")
		Input.action_press(action)
		await _ticks(15)
		_check(main.player.position.y > 0.45, "Пробел поднимает игрока")
		_key(KEY_SPACE, false)
		_key(KEY_SPACE, true)
		await _ticks(38)
		_key(KEY_SPACE, false)
		_check(main.player.is_on_floor() and main.player.position.y < 0.04, "Прыжок заканчивается на крыше")
		Input.action_release(action)
		Input.action_release("sprint")
		var pos: Vector3 = main.player.position
		_check(absf(pos.x) < 7.47 and pos.z < 5.07 and pos.z > -4.27 and pos.y >= -0.02, "Ограждение останавливает бег " + action)
	main.player.position = Vector3(0,0.05,4)
	await _ticks(5)
	if not main.has_node("Player/Camera/Hands") or not main.has_node("Hud"):
		push_error("Нет вида от первого лица с руками и инвентарём")
		quit(1)
		return
	_key(KEY_E, true)
	await _ticks(60)
	_check(is_equal_approx(main.state.slots[0], 0.25), "Секунда сбора с E даёт четверть пакета")
	var bag: Node = main.hands.get_node("Overlay/Artwork/Bag")
	_check(bag.get("flow") > 0.0, "При сборе поток идёт в пакет")
	_key(KEY_SHIFT, true, KEY_LOCATION_LEFT)
	await _ticks(15)
	_check(is_equal_approx(main.state.slots[0], 0.25), "Левый Shift прерывает без потери объёма")
	_check(bag.get("flow") == 0.0, "При ускорении поток гаснет")
	_key(KEY_SHIFT, false, KEY_LOCATION_LEFT)
	_key(KEY_E, false)
	await _ticks(2)
	await _approach(&"bridge")
	var hint: Label = main.hud.get_node("Display/Prompt/Hint/Text")
	_check("$100" in hint.text and "не хватает" in hint.text, "У панели видны цена и причина отказа")
	await _press_e()
	_check(not main.state.bridge_open and main.state.money == 0.0, "Без денег переход закрыт")

	# Только для этого сценария цена перехода равна цене одного пакета.
	main.state.bridge_price = 0.05
	await _approach(&"sell")
	main.player.get_node("Camera").rotation = Vector3(0, PI, 0)
	await _ticks(3)
	_key(KEY_E, true)
	await _ticks(60)
	_check(is_equal_approx(main.state.slots[0], 0.5), "Отвернувшись от ларька, можно собирать")
	await _approach(&"sell")
	_check(main.state.money == 0.0, "Поворот к продавцу при зажатой E не продаёт")
	await _ticks(180)
	_key(KEY_E, false)
	await _ticks(2)
	_check(main.state.slots[0] == 1.0, "Сбор до полного пакета")
	main.player.position = Vector3(-3.34, 0.02, -4.16)
	camera.look_at(Vector3(-3.34, 1.94, -3.05))
	await _ticks(4)
	_check(main.player.focus == &"", "Задняя стенка ларька закрывает продавца")
	main.player.position = Vector3(-1.96, 0.02, 0)
	camera.look_at(Vector3(-1.653, 1.94, -3.05))
	await _ticks(4)
	_check(main.player.focus == &"sell", "Прицел на ухе правого продавца попадает в силуэт")
	main.player.position = Vector3(-2.65, 0.05, -0.75)
	camera.look_at(Vector3(-2.65, 0.8, -2.35))
	await _ticks(3)
	await _press_e()
	_check(main.player.focus == &"" and main.state.slots[0] == 1.0 and main.state.money == 0.0,
		"Прицел на прилавке сохраняет полный пакет и баланс")
	main.player.position = Vector3(-3.34, 0.05, -0.75)
	camera.look_at(Vector3(-3.56, 2.15, -3.05))
	await _ticks(3)
	await _press_e()
	_check(main.player.focus == &"" and main.state.slots[0] == 1.0 and main.state.money == 0.0,
		"Прицел рядом с головой продавца не продаёт воздух")
	for x in [-3.34, -1.96]:
		camera.look_at(Vector3(x, 1.94, -3.05))
		await _ticks(3)
		_check(main.player.focus == &"sell", "Можно продать каждому продавцу в костюме")
	await _approach(&"sell")
	var stack := main.world.get_node("AirKiosk/DeliveryLine") as Node3D
	_check(not main.world.has_node("AirStack"), "Маршрут начинается на ларьке")
	_check(not stack.has_node("AirPulse"), "До продажи труба не активна")
	var air_before: float = main.state.air_percent
	_check(is_equal_approx(air_before, 99.99), "Воздух убывает при сборе")
	await _press_e()
	_check(main.state.money == 0.05 and main.state.slots[0] == 0.0, "Продажа по новому нажатию E")
	_check(main.world._register.text == "0.05", "Касса показывает сумму продажи")
	_check(stack.has_node("AirPulse"), "Продажа отправляет воздух в трубу")
	_check(main.state.air_percent == air_before, "Продажа не меняет мировой запас")
	await _approach(&"bridge")
	_check("$0.05" in hint.text and "Купить" in hint.text, "Доступная покупка показывает точную цену")
	await _press_e()
	_check(main.state.bridge_open and main.state.money == 0.0, "Покупка за заработанные деньги")
	await _press_e()
	_check(main.state.bridge_open and main.state.money == 0.0, "Нет повторной оплаты")
	await _ticks(90)
	var shaft := stack.get_node_or_null("Shaft") as MeshInstance3D
	if shaft == null:
		_check(false, "У трубы нет деформируемого ствола")
	else:
		var paint := shaft.get_active_material(0) as ShaderMaterial
		_check(paint.get_shader_parameter("wave_count") > 0, "При продаже стенки трубы расширяются")
	await _ticks(300)
	if shaft != null:
		_check(shaft.get_active_material(0).get_shader_parameter("wave_count") == 0, "После доставки труба сужается")
	_check(not stack.has_node("AirPulse"), "Доставка завершается")
	_check(not main.world.has_node("Crossing/Neighbor/AirReserve"), "На соседней крыше нет колбы")
	if not stack is Path3D:
		_check(false, "У трубы должен быть маршрут")
		quit(1)
		return
	var route := (stack as Path3D).curve
	var end := stack.to_global(route.sample_baked(route.get_baked_length()))
	_check(end.y < -10 and end.z < -4.8 and end.x < 3, "Труба спускается за перилами до моста")
	main.world.dispatch_air(0.025)
	main.world.dispatch_air(0.05)
	await _ticks(90)
	_check(shaft.get_active_material(0).get_shader_parameter("wave_count") == 2, "Обе волны движутся по трубе")
	await _ticks(200)
	_check(not stack.has_node("AirPulse"), "Повторная продажа завершена")
	print("integration: ошибок: ", failures)
	quit(1 if failures else 0)
