extends Node3D

const State = preload("res://game/core/state.gd")
var state := State.new()

@onready var player = $Player
@onready var hands = $Player/Camera/Hands
@onready var world = $World
@onready var hud = $Hud


func _ready() -> void:
	if "--unlimited-money" in OS.get_cmdline_user_args():
		state.money = INF
	state.changed.connect(_refresh)
	state.sold.connect(hud.confirm_sale)
	state.sold.connect(world.dispatch_air)
	player.collecting_changed.connect(hands.set_collecting)
	player.focus_changed.connect(_update_hint)
	player.aimed_at.connect(world.highlight_vendor)
	world.lighting_changed.connect(hands.set_light)
	player.bind(state)
	_refresh()


func _physics_process(_delta: float) -> void:
	world.track_steps(player.position, player.is_on_floor())


func _refresh() -> void:
	world.blower_running = state.blower_running
	world.set_air(state.air_percent)
	hands.set_fill(state.slots[state.selected], state.selected == State.JAR_SLOT)
	hands.set_air(state.air_percent)
	hud.refresh(state.slots, state.selected, state.money)
	if state.bridge_open:
		world.open_bridge()
		hud.finish()
	else:
		if state.money >= state.bridge_price:
			hud.set_objective("Купите переход у панели")
		else:
			hud.set_objective("Переход · $%.2f" % state.bridge_price)
		_update_hint(player.focus)


func _update_hint(target: StringName) -> void:
	if state.bridge_open:
		return
	var hint: String
	match target:
		&"blower":
			if state.blower_owned:
				hint = "E   Выключить вентилятор" if state.blower_running else "E   Включить вентилятор"
			elif state.money < State.BLOWER_PRICE:
				hint = "Вентилятор · $%.2f — не хватает денег" % State.BLOWER_PRICE
			else:
				hint = "E   Купить вентилятор · $%.2f" % State.BLOWER_PRICE
		&"bridge":
			var price := "%.2f" % state.bridge_price
			if state.money < state.bridge_price:
				hint = "Переход · $%s — не хватает денег" % price
			else:
				hint = "E   Купить переход · $%s" % price
		&"sell":
			hint = "E   Продать воздух" if state.slots.max() > 0.0 else "Пакет и банка пусты"
		_:
			var fill := state.slots[state.selected]
			if fill < 0.0:
				hint = "1   Пакет     2   Банка"
			elif fill >= 1.0:
				var full := "Банка полна" if state.selected == State.JAR_SLOT else "Пакет полон"
				hint = full + " · Наведите прицел на продавца в костюме у ларька"
			elif fill == 0.0:
				hint = "Удерживайте E, чтобы собрать воздух"
			else:
				hint = "Удерживайте E или продайте воздух в ларьке"
	hud.set_hint(hint)
