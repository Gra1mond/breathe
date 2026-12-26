extends CanvasLayer

const SLOT_SCENE := preload("res://game/ui/slot.tscn")
const SLOT_COUNT := 5
const MONEY_DECIMALS := 6
const MONEY_UNIT := 0.000001

@onready var _inventory: HBoxContainer = $Display/Inventory
@onready var _amount: Label = $Display/Balance/Amount
@onready var _hint: PanelContainer = $Display/Prompt/Hint
@onready var _hint_text: Label = $Display/Prompt/Hint/Text
@onready var _reticle: Control = $Display/Reticle
@onready var _finish: PanelContainer = $Display/Finish

var _shown_money := 0.0


func _ready() -> void:
	for index in SLOT_COUNT:
		var slot := SLOT_SCENE.instantiate()
		slot.get_node("Number").text = str(index + 1)
		_inventory.add_child(slot)


func refresh(slots: Array[float], selected: int, money: float) -> void:
	for index in SLOT_COUNT:
		_inventory.get_child(index).present(slots[index], index == selected)
	if money != _shown_money:
		_shown_money = money
		_amount.text = _format_money(money)


func set_hint(text: String) -> void:
	if _finish.visible or text == _hint_text.text:
		return
	_hint_text.text = text
	_hint.visible = not text.is_empty()


func finish() -> void:
	_hint.hide()
	_reticle.hide()
	_finish.show()


func _format_money(money: float) -> String:
	var digits := String.num(money, MONEY_DECIMALS)
	var shown := digits.to_float()
	# Никогда не показываем больше, чем можно потратить, даже перед $100.
	if shown > money:
		digits = String.num(shown - MONEY_UNIT, MONEY_DECIMALS)
	var decimal := digits.find(".")
	if decimal == -1:
		digits += ".00"
	elif digits.length() - decimal == 2:
		digits += "0"
	return "$" + digits
