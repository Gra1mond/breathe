extends SceneTree

const State = preload("res://game/core/state.gd")

var _failed := 0
var _passed := 0


func _initialize() -> void:
	for test: Callable in [
		_initial_state,
		_collect_until_full,
		_switch_and_resume,
		_fill_in_physics_steps,
		_sell_partial_bag,
		_half_bags_in_physics_steps,
		_sell_all_bags,
		_bridge_milestone,
		_air_floor,
		_buy_at_exact_price,
		_final_state,
		_change_notifications,
	]:
		if test.call() != true:
			_failed += 1
			push_error("Не завершён тест: %s" % test.get_method())
	print("core: успешно %d, ошибок %d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error(message)


func _initial_state() -> bool:
	var state := State.new()
	_check(state.slots == [0.0, -1.0, -1.0, -1.0, -1.0], "Один пустой пакет и четыре свободных слота")
	_check(state.selected == 0, "Выбран первый пакет")
	_check(state.money == 0.0 and state.air_percent == 100.0, "Старт без денег при 100% воздуха")
	_check(not state.bridge_open and state.bridge_price == 100.0, "Переход закрыт и стоит $100")
	return true


func _collect_until_full() -> bool:
	var state := State.new()
	_check(not state.collect(0.0) and not state.collect(-1.0), "Без времени сбора нет")
	_check(state.collect(1.0) and state.slots[0] == 0.25, "За секунду набирается четверть")
	_check(absf(state.air_percent - 99.9975) < 1e-10, "Воздух убывает уже при сборе")
	_check(state.collect(5.0) and state.slots[0] == 1.0, "Излишек времени не переполняет пакет")
	_check(not state.collect(1.0), "В полный пакет сбор невозможен")
	_check(absf(state.air_percent - 99.99) < 1e-10, "Списан только вместившийся объём")
	return true


func _switch_and_resume() -> bool:
	var state := State.new()
	state.collect(1.5)
	var air_before := state.air_percent
	state.select_slot(4)
	_check(state.selected == 4 and not state.collect(2.0), "Свободный слот не собирает воздух")
	_check(state.air_percent == air_before and state.slots[0] == 0.375, "Прерывание сохраняет объём")
	state.select_slot(-1)
	state.select_slot(5)
	_check(state.selected == 4, "Выбор вне пяти слотов игнорируется")
	state.slots[2] = 0.0
	state.select_slot(2)
	state.collect(2.0)
	state.select_slot(0)
	state.collect(2.5)
	_check(state.slots == [1.0, -1.0, 0.5, -1.0, -1.0], "Наполняется только выбранный пакет")
	return true


func _fill_in_physics_steps() -> bool:
	var state := State.new()
	for tick in 239:
		state.collect(1.0 / 60.0)
	_check(state.slots[0] < 1.0, "До четырёх секунд пакет ещё не полон")
	state.collect(1.0 / 60.0)
	_check(state.slots[0] == 1.0 and not state.collect(1.0 / 60.0), "Ровно 240 тактов при 60 Гц")
	return true


func _sell_partial_bag() -> bool:
	var state := State.new()
	state.collect(2.0)
	var air_before := state.air_percent
	_check(state.sell() == 0.025 and state.money == 0.025, "Половина пакета стоит 2,5 цента")
	_check(state.air_percent == air_before, "Продажа не списывает воздух повторно")
	_check(state.sell() == 0.0 and state.money == 0.025, "Пустой пакет не приносит денег")
	state.collect(2.0)
	state.sell()
	_check(state.money == 0.05, "Две продажи половин дают полную цену")
	return true


func _half_bags_in_physics_steps() -> bool:
	var state := State.new()
	for bag in 4000:
		for tick in 120:
			state.collect(1.0 / 60.0)
		state.sell()
		if bag == 0:
			_check(state.money == 0.025, "120 тактов дают ровно половину цены")
		elif bag == 1:
			_check(state.money == 0.05, "Две половины по 120 тактов стоят как полный пакет")
	_check(state.money == 100.0 and state.air_percent == 80.0, "4000 половин равны 2000 полных пакетов")
	_check(state.buy_bridge() and state.money == 0.0, "Переход доступен после 4000 половин")
	return true


func _sell_all_bags() -> bool:
	var state := State.new()
	state.slots = [0.5, -1.0, 0.0, 1.0, 0.5]
	state.select_slot(1)
	_check(state.sell() == 0.1 and state.money == 0.1, "Проданы все пакеты при выборе свободного слота")
	_check(state.slots == [0.0, -1.0, 0.0, 0.0, 0.0], "Все пакеты пусты и остались на местах")
	_check(state.selected == 1, "Продажа не переключает слот")
	return true


func _bridge_milestone() -> bool:
	var state := State.new()
	for bag in 2000:
		state.collect(4.0)
		state.sell()
	_check(state.money == 100.0, "2 000 полных пакетов дают ровно $100")
	_check(state.air_percent == 80.0, "После 2 000 полных пакетов остаётся 80%")
	return true


func _air_floor() -> bool:
	var state := State.new()
	for bag in 9000:
		state.collect(4.0)
		state.sell()
	_check(state.air_percent == 10.0, "После 9 000 пакетов остаётся 10%")
	_check(state.collect(4.0) and state.slots[0] == 1.0, "При 10% сбор продолжается")
	_check(state.air_percent == 10.0, "Запас не падает ниже 10%")
	_check(state.sell() == 0.05 and state.money == 450.05, "При 10% продажа приносит полную цену")
	return true


func _buy_at_exact_price() -> bool:
	var state := State.new()
	_check(not state.buy_bridge() and not state.bridge_open, "Без денег путь закрыт")
	for bag in 1999:
		state.collect(4.0)
		state.sell()
	state.collect(3.99)
	state.sell()
	var balance := state.money
	_check(absf(balance - 99.999875) < 1e-10, "Баланс сохраняет доли цента")
	_check(not state.buy_bridge() and not state.bridge_open, "Не хватает даже доли цента")
	_check(state.money == balance, "Неудачная покупка не списывает деньги")
	state.collect(0.01)
	state.sell()
	_check(state.buy_bridge() and state.bridge_open, "После доплаты переход открыт")
	_check(state.money == 0.0 and state.air_percent == 80.0, "Списано ровно $100, воздух не затронут")
	return true


func _final_state() -> bool:
	var state := State.new()
	state.money = 205.0
	state.collect(2.0)
	var air_before := state.air_percent
	_check(state.buy_bridge() and state.money == 105.0, "После покупки остаётся сдача")
	_check(not state.buy_bridge() and state.money == 105.0, "Повторная оплата невозможна")
	_check(not state.collect(1.0) and state.air_percent == air_before, "После финала нет сбора")
	_check(state.sell() == 0.0 and state.money == 105.0, "После финала нет продажи")
	state.select_slot(4)
	_check(state.selected == 0 and state.slots[0] == 0.5, "Инвентарь зафиксирован в момент покупки")
	return true


func _change_notifications() -> bool:
	var state := State.new()
	state.bridge_price = 0.05
	var updates: Array[Array] = []
	var record := _record_update.bind(state, updates)
	state.changed.connect(record)
	state.select_slot(0)
	state.sell()
	state.buy_bridge()
	_check(updates.is_empty(), "Действия без результата не посылают changed")
	state.select_slot(3)
	state.collect(1.0)
	state.select_slot(0)
	state.collect(4.0)
	state.collect(1.0)
	state.sell()
	state.buy_bridge()
	state.select_slot(1)
	state.collect(1.0)
	state.sell()
	state.buy_bridge()
	state.changed.disconnect(record)
	_check(updates == [
		[3, 0.0, 100.0, 0.0, false],
		[0, 0.0, 100.0, 0.0, false],
		[0, 1.0, 99.99, 0.0, false],
		[0, 0.0, 99.99, 0.05, false],
		[0, 0.0, 99.99, 0.0, true],
	], "Один changed после каждого изменения, включая финал, и ни одного после него")
	return true


func _record_update(state: State, updates: Array[Array]) -> void:
	updates.append([state.selected, state.slots[0], state.air_percent, state.money, state.bridge_open])
