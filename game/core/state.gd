extends RefCounted

signal changed()
signal sold(revenue: float)

const Balance = preload("res://game/core/balance.gd")

const JAR_SLOT := 1
var slots: Array[float] = [0.0, 0.0, -1.0, -1.0, -1.0]
var selected := 0
var money := 0.0
const BLOWER_PRICE := 1.0
var blower_owned := false
var blower_running := false
var air_percent := Balance.INITIAL_AIR_PERCENT
var bridge_open := false
var bridge_price := Balance.BRIDGE_PRICE

# Суммирование Кэхэна сохраняет малые доли при тысячах продаж и шагов сбора.
var _fill_errors: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _money_error := 0.0
var _air_error := 0.0


func select_slot(index: int) -> void:
	if bridge_open or index == selected or index < 0 or index >= slots.size():
		return
	selected = index
	changed.emit()


func collect(seconds: float) -> bool:
	var before := slots[selected]
	if bridge_open or seconds <= 0.0 or before < 0.0 or before == 1.0:
		return false
	var increment := seconds / Balance.FILL_SECONDS - _fill_errors[selected]
	var after := minf(1.0, before + increment)
	_fill_errors[selected] = (after - before) - increment
	if after == before:
		return false
	slots[selected] = after
	if air_percent > Balance.MIN_AIR_PERCENT:
		var cost := (after - before) * Balance.AIR_POINTS_PER_BAG - _air_error
		var remaining := air_percent - cost
		_air_error = (air_percent - remaining) - cost
		air_percent = maxf(Balance.MIN_AIR_PERCENT, remaining)
	changed.emit()
	return true


func sell() -> float:
	if bridge_open:
		return 0.0
	var volume := 0.0
	for index in slots.size():
		if slots[index] > 0.0:
			volume += slots[index]
			slots[index] = 0.0
			_fill_errors[index] = 0.0
	if volume == 0.0:
		return 0.0
	var revenue := volume * Balance.BAG_PRICE
	if is_finite(money):
		var credit := revenue - _money_error
		var total := money + credit
		_money_error = (total - money) - credit
		money = total
	changed.emit()
	sold.emit(revenue)
	return revenue


func use_blower() -> void:
	if bridge_open:
		return
	if not blower_owned:
		if money < BLOWER_PRICE:
			return
		money -= BLOWER_PRICE
		blower_owned = true
	blower_running = not blower_running
	changed.emit()


func buy_bridge() -> bool:
	if bridge_open or money < bridge_price:
		return false
	money -= bridge_price
	bridge_open = true
	changed.emit()
	return true
