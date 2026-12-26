extends Node3D

const State = preload("res://game/core/state.gd")
var state := State.new()

@onready var player = $Player
@onready var hands = $Player/Camera/Hands
@onready var world = $World
@onready var hud = $Hud


func _ready() -> void:
	state.changed.connect(_refresh)
	player.focus_changed.connect(_update_hint)
	player.bind(state)
	_refresh()


func _refresh() -> void:
	world.set_air(state.air_percent)
	hands.set_fill(state.slots[state.selected])
	hud.refresh(state.slots, state.selected, state.money)
	if state.bridge_open:
		world.open_bridge()
		hud.finish()
	else:
		_update_hint(player.focus)


func _update_hint(target: StringName) -> void:
	if state.bridge_open:
		return
	var hint: String
	match target:
		&"bridge":
			var price := String.num(state.bridge_price, 2)
			if state.money < state.bridge_price:
				hint = "Переход · $%s — не хватает денег" % price
			else:
				hint = "E   Купить переход · $%s" % price
		&"sell":
			hint = "E   Продать воздух" if state.slots.max() > 0.0 else "Пакет пуст"
		_:
			var fill := state.slots[state.selected]
			if fill < 0.0:
				hint = "1   Выбрать пакет"
			elif fill >= 1.0:
				hint = "Пакет полон · Подойдите к ларьку"
			elif fill == 0.0:
				hint = "Удерживайте E, чтобы собрать воздух"
			else:
				hint = "Удерживайте E или продайте воздух в ларьке"
	hud.set_hint(hint)
