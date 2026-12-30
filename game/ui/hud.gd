extends CanvasLayer

const SLOT_SCENE := preload("res://game/ui/slot.tscn")
const SLOT_COUNT := 5
const MONEY_DECIMALS := 6
const MONEY_UNIT := 0.000001

@onready var _inventory: HBoxContainer = $Display/Inventory
@onready var _amount: Label = $Display/Balance/Amount
@onready var _receipt: Label = $Display/Sale
@onready var _objective: Label = $Display/Objective/Text
@onready var _hint: PanelContainer = $Display/Prompt/Hint
@onready var _hint_text: Label = $Display/Prompt/Hint/Text
@onready var _reticle: Control = $Display/Reticle
@onready var _finish: PanelContainer = $Display/Finish

var _shown_money := 0.0
var _sale_tween: Tween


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


func confirm_sale(revenue: float) -> void:
	if _sale_tween != null:
		_sale_tween.kill()
	_receipt.text = "+" + _format_money(revenue)
	_receipt.modulate.a = 1.0
	_sale_tween = create_tween()
	_sale_tween.tween_interval(0.85)
	_sale_tween.tween_property(_receipt, "modulate:a", 0.0, 0.30)


func set_hint(text: String) -> void:
	if _finish.visible or text == _hint_text.text:
		return
	_hint_text.text = text
	_hint.visible = not text.is_empty()


func set_objective(text: String) -> void:
	if _objective.text != text:
		_objective.text = text


func finish() -> void:
	$Display/Objective.hide()
	_receipt.hide()
	_hint.hide()
	_reticle.hide()
	_finish.show()


func _format_money(money: float) -> String:
	if is_inf(money):
		return "$∞"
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
