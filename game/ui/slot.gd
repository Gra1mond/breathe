extends Panel

@export var selected_frame: StyleBoxFlat

@onready var _idle_frame := get_theme_stylebox("panel")
@onready var _number: Label = $Number
@onready var _bag: Control = $Bag
@onready var _fill: ProgressBar = $Fill


func _ready() -> void:
	if get_index() == preload("res://game/core/state.gd").JAR_SLOT:
		$Bag/Body.hide()
		var icon := Sprite2D.new()
		icon.texture = preload("res://game/ui/starter_jar.png")
		icon.position = Vector2(16, 16)
		icon.scale = Vector2.ONE * 0.4
		_bag.add_child(icon)


func present(volume: float, selected: bool) -> void:
	var frame := selected_frame if selected else _idle_frame
	if get_theme_stylebox("panel") != frame:
		add_theme_stylebox_override("panel", frame)
		_number.add_theme_color_override("font_color", Color("b9ffe3") if selected else Color("e5e0d7"))
	_bag.visible = volume >= 0.0
	_fill.visible = selected and _bag.visible
	if _fill.visible:
		_fill.value = volume
