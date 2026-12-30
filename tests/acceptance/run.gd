extends SceneTree

# .tools/godot --headless --fixed-fps 60 --script res://tests/acceptance/run.gd
const Main := preload("res://game/main.tscn")
const Player := preload("res://game/player/player.gd")

var main = Main.instantiate()
var failures := 0


func _initialize() -> void:
	await process_frame
	create_timer(30.0).timeout.connect(func():
		push_error("Приёмка не завершилась за 30 игровых секунд")
		quit(1))
	root.add_child(main)
	if "--unlimited-money" in OS.get_cmdline_user_args():
		await _blower_purchase()
	elif await _route() != true:
		_check(false, "Маршрут не завершён")
	main.free()
	print("acceptance: ошибок: ", failures)
	quit(1 if failures else 0)


func _blower_purchase() -> void:
	var player = main.player
	player.position = Vector3(-4.25, 0.05, 2)
	var camera := root.get_camera_3d()
	camera.look_at(Vector3(-4.25, 1.15, .15))
	await _frames(8)
	_check(player.focus == &"blower", "Вентилятор доступен в магазине")
	await _hold(KEY_E)
	var rotor = main.world.find_child("Rotor", true, false)
	if rotor == null:
		_check(false, "Нет ротора")
		return
	var angle: float = rotor.rotation.x
	var rear = main.world.find_child("CoolingRotor", true, false)
	if rear == null:
		_check(false, "Нет задней крыльчатки")
		return
	var rear_angle: float = rear.rotation.x
	await _frames(8)
	_check(rear.rotation.x != rear_angle, "Вращение задней крыльчатки")
	_check(rotor.rotation.x != angle, "После покупки лопасти вращаются")
	_check(is_inf(main.state.money), "Безлимитный баланс")
	await _hold(KEY_E)
	angle = rotor.rotation.x
	rear_angle = rear.rotation.x
	await _frames(8)
	_check(is_equal_approx(rear.rotation.x, rear_angle), "Остановка задней крыльчатки")
	_check(is_equal_approx(rotor.rotation.x, angle), "Повторное E останавливает ротор")
	await _hold(KEY_F8)
	var rack := main.world.get_node("BlowerTest") as Node3D
	var rotors := rack.find_children("Rotor", "Node3D", true, false)
	_check(rotors.size() == 100, "На стенде сто вентиляторов")
	_check(rack.find_children("CoolingRotor", "Node3D", true, false).size() == 100, "Сто задних крыльчаток")
	await _frames(8)
	for fan in rotors:
		_check(not is_zero_approx(fan.rotation.x), "Лопасти на стенде вращаются")
	for enabled in [false, true]:
		await _hold(KEY_F9)
		for fan in rotors:
			var blower = fan.get_parent()
			_check(blower.housing.visible == enabled, "Переключение LOD стенда")
			_check((blower.original.visibility_range_end > 0) == enabled, "Дальность исходной сетки")
	await _hold(KEY_F8)
	_check(not main.world.has_node("BlowerTest"), "Стенд убран")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message + " | позиция %s, цель '%s', объём %s, баланс %s" % [
			main.player.position, main.player.focus, main.state.slots[0], main.state.money])


func _frames(count: int) -> void:
	# Ввод между тактами физики, как у игрока. При --fixed-fps 60 один кадр = один такт.
	for i in count:
		await process_frame


func _key(code: Key, pressed: bool, location := KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	if Engine.get_version_info().minor < 8:
		event.device = InputMap.action_get_events(&"interact")[0].device
	event.pressed = pressed
	event.location = location
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _hold(code: Key, frames := 1) -> void:
	_key(code, true)
	await _frames(frames)
	_key(code, false)
	await process_frame


func _look(pitch: float) -> void:
	var camera := root.get_camera_3d()
	var motion := InputEventMouseMotion.new()
	motion.screen_relative.y = (camera.rotation.x - deg_to_rad(pitch)) / Player.LOOK_RADIANS_PER_PIXEL
	motion.relative = motion.screen_relative
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func _next_slot() -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await process_frame


func _route() -> bool:
	await _frames(12)
	var player: CharacterBody3D = main.player
	var state = main.state
	var sun: DirectionalLight3D = main.world.get_node("Sun")
	var start_light := sun.light_energy
	var amount: Label = main.hud.get_node("Display/Balance/Amount")
	var finish: Control = main.hud.get_node("Display/Finish")
	var receipt: Label = main.hud.get_node("Display/Sale")
	var bar: ProgressBar = main.hud.get_node("Display/Inventory").get_child(0).get_node("Fill")
	var bag: Node2D = main.hands.get_node("Overlay/Artwork/Bag")
	var gate: Node3D = main.world.get_node("Roof/Gate")
	var board: Label3D
	for label: Label3D in main.world.get_node("AirBoard").find_children("*", "Label3D", true, false):
		if label.text == "100.00%":
			board = label
	_check(board != null, "На отдельной стойке видно 100%")
	_check(player.is_on_floor() and bag.is_visible_in_tree() and bar.is_visible_in_tree()
		and state.air_percent == 100.0 and amount.text == "$0.00", "Старт на крыше с пакетом")

	_key(KEY_W, true)
	await _frames(12)
	var walk := player.velocity.length()
	_key(KEY_E, true)
	await _frames(60)
	_check(player.velocity.length() < walk and is_equal_approx(bar.ratio, 0.25)
		and state.air_percent < 100.0 and sun.light_energy < start_light,
		"На ходу замедляются шаги, растёт полоска и меняется свет до продажи")
	var partial: float = state.slots[0]
	var air: float = state.air_percent
	_key(KEY_SHIFT, true, KEY_LOCATION_LEFT)
	await _frames(12)
	_check(player.velocity.length() > walk and state.slots[0] == partial, "Левый Shift прерывает сбор")
	_key(KEY_SHIFT, false, KEY_LOCATION_LEFT)
	await _frames(29)
	_key(KEY_W, false)
	_key(KEY_E, false)
	_check(state.air_percent == air and is_equal_approx(bar.ratio, partial),
		"После ускорения удержание E не расходует воздух")

	# От стартовой линии вправо к панели, затем влево к стойке и ларьку.
	await _hold(KEY_D, 92)
	_check(player.focus == &"bridge" and state.bridge_price == 100.0, "Панель доступна пешком")
	await _hold(KEY_E)
	_check(not state.bridge_open and gate.visible and not finish.visible and state.money == 0.0,
		"При нулевом балансе проход закрыт")
	await _hold(KEY_A, 77)
	_key(KEY_E, true)
	await _frames(15)
	_check(state.money == 0.0 and state.slots[0] > partial, "У табло E продолжает сбор, не продаёт")
	await _hold(KEY_5)
	air = state.air_percent
	_look(-72.0)
	await _hold(KEY_A, 49)
	_check(state.selected == 4 and not bag.visible and not bar.visible and state.air_percent == air,
		"По пути с пустым слотом нет пакета в руках, полоски и расхода воздуха")
	await _next_slot()
	await _frames(10)
	_check(bag.visible and bar.visible and state.air_percent < air, "Колесо возвращает пакет у ларька")
	_look(10.0)
	await _frames(180)
	_key(KEY_E, false)
	_check(player.focus == &"sell" and state.money == 0.0 and bar.ratio == 1.0
		and board != null and board.text == "99.99%",
		"Поворот к продавцу с зажатой E не продаёт пакет")
	air = state.air_percent
	var light := sun.light_energy
	await _hold(KEY_5)
	await _hold(KEY_E)
	_check(state.selected == 4 and state.slots[0] == 0.0 and amount.text == "$0.05"
		and state.air_percent == air and sun.light_energy == light,
		"Новое нажатие продаёт из невыбранного пакета без повторного затемнения")

	# Только промежуточные продажи ускорены. Не задаём цену, баланс или запас воздуха.
	await _next_slot()
	for i in 1998:
		state.collect(4.0)
		state.sell()
	_look(0.0)
	await _hold(KEY_D, 126)
	_check(player.focus == &"bridge" and state.money == 99.95, "У панели не хватает одного пакета")
	await _hold(KEY_E)
	_check(not state.bridge_open and gate.visible and state.money == 99.95,
		"Отказ при $99.95 сохраняет заработок")
	await _hold(KEY_A, 126)
	_look(-72.0)
	await process_frame
	_check(player.focus == &"", "Взгляд вниз уводит прицел с продавца")
	await _hold(KEY_E, 240)
	_check(bar.ratio == 1.0 and state.air_percent == 80.0 and sun.light_energy < light
		and board != null and board.text == "80.00%",
		"До последней продажи в мире уже 80% воздуха")
	_look(-35.0)
	await process_frame
	await _hold(KEY_E)
	_check(player.focus == &"" and state.money == 99.95 and bar.ratio == 1.0,
		"Прилавок не принимает последний пакет")
	_look(10.0)
	await process_frame
	_check(player.focus == &"sell", "Прицел на продавце в костюме")
	await _hold(KEY_E)
	_check(state.money == 100.0 and amount.text == "$100.00" and bar.ratio == 0.0,
		"Продажа продавцу даёт ровно стоимость перехода")
	_check(receipt.text == "+$0.05" and receipt.modulate.a > 0.0,
		"Квитанция показывает точную цену последнего пакета")

	_look(-35.0)
	await _hold(KEY_D, 126)
	await _hold(KEY_5)
	_key(KEY_E, true)
	await _frames(2)
	_look(0.0)
	await _frames(2)
	_key(KEY_E, false)
	await process_frame
	_check(player.focus == &"bridge" and not state.bridge_open and state.money == 100.0,
		"Наведение на панель с зажатой E не тратит $100")
	await _hold(KEY_E)
	var at_finish := player.position
	await _hold(KEY_W, 60)
	_check(state.bridge_open and state.money == 0.0 and amount.text == "$0.00"
		and state.air_percent == 80.0 and finish.is_visible_in_tree() and not gate.visible
		and player.position == at_finish, "Покупка за $100 открывает путь и завершает игру")
	return true
