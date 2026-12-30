extends Node2D

var drawing_air := false
var flow := 0.0
@export var is_jar := false
@export var empty := false
var _clock := 0.0
var _film := ShaderMaterial.new()
var model: Node3D
var _mouth_y := 0.0
var _lid: Node3D
const CAP_HEIGHT := 0.94
var _elapsed := 0.0
var _full := false
var opening := 0.0


func equip(stage: SubViewport) -> void:
	# A longer lens keeps the jar's base from filling the lower half of the glass.
	var camera := stage.get_node("Camera") as Camera3D
	camera.position = Vector3(0, 0.913, -1.196) if is_jar else Vector3(0, 0.843, -0.019)
	camera.fov = 47.92 if is_jar else 140.3
	camera.look_at(camera.position + Vector3.BACK)
	var view := stage.get_parent() as Sprite2D
	view.scale.x = view.scale.y if is_jar else 0.865
	view.position.y = -140 if is_jar else -100
	var mouth := model.to_global(Vector3(0, 0.88 if is_jar else 0.45, 0))
	var screen := camera.unproject_position(mouth)
	_mouth_y = view.position.y + (screen.y - stage.size.y * 0.5) * view.scale.y
	if is_jar:
		_elapsed = 0.0
		_lid.visible = true
		_lid.position = Vector3(0, CAP_HEIGHT, 0)
		_lid.rotation = Vector3.ZERO
	else:
		opening = 0.0
		_film.set_shader_parameter("opening", opening)
	flow = 0.0
	_film.set_shader_parameter("intake", flow)
	queue_redraw()


func _animate_lid(delta: float) -> void:
	# Follow the same path back to the threads, slowing down for the final turn.
	var speed := 1.0
	if _full:
		speed = -1.35 if _elapsed > 0.29 else -0.5
	_elapsed = clampf(_elapsed + minf(delta, 0.05) * speed, 0.0, 1.12)
	var twist := smoothstep(0.10, 0.29, _elapsed)
	var t := maxf(_elapsed - 0.29, 0.0)
	_lid.rotation = Vector3(5.2 * t, 3.8 * twist, -3.0 * t)
	_lid.position = Vector3(-1.9 * t, CAP_HEIGHT + 0.06 * twist + 1.65 * t - 5.2 * t * t, 0.0)
	_lid.visible = _lid.position.y > -0.8


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if is_jar:
		if (_full and _elapsed > 0.0) or (not _full and _lid.visible):
			_animate_lid(delta)
		if not _full and _elapsed < 0.36:
			return
	else:
		var target := 0.0 if _full else 1.0
		if opening != target:
			opening = move_toward(opening, target, delta * 1.8)
			_film.set_shader_parameter("opening", opening)
	if not drawing_air and flow == 0.0:
		return
	_clock += delta
	flow = move_toward(flow, 1.0 if drawing_air and not _full else 0.0, delta * 6.0)
	_film.set_shader_parameter("intake", flow)
	queue_redraw()


func _draw() -> void:
	if flow <= 0.0:
		return
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var t := fposmod(_clock * (1.35 + i * .06) + i * .382, 1.0)
		var end := Vector2(side * (10 + i * 5), _mouth_y)
		var start := end + Vector2(side * (48 + i * 8), -48 - i * 5)
		var bend := start + Vector2(-side * 26, -8 + 9 * sin(_clock * 3.0 + i))
		var turn := end + Vector2(side * 8, -38)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for j in 13:
			var u := j / 12.0
			points.append(start.bezier_interpolate(bend, turn, end, t * (.52 + .48 * u)))
			colors.append(Color(.85, .96, 1.0, .48 * flow * sin(PI * t) * sin(PI * u)))
		draw_polyline_colors(points, colors, 1.6, true)


func set_volume(fill: float) -> void:
	_full = fill >= 1.0
	_film.set_shader_parameter("pressure", fill)


func mount(stage: SubViewport) -> void:
	if is_jar:
		model = preload("res://game/models/starter_jar/starter_jar.fbx").instantiate()
		model.position = Vector3(0, 0.513, 0.304)
		model.scale = Vector3.ONE * 0.325
	else:
		model = preload("res://game/models/starter_bag.glb").instantiate()
		model.position = Vector3(0, 0.617, 0.311)
		model.scale = Vector3.ONE * 0.36
	stage.add_child(model)
	model.visible = visible
	visibility_changed.connect(_sync_visibility)
	var mesh := model.get_child(0) as MeshInstance3D
	var texture: Texture2D = mesh.get_active_material(0).albedo_texture
	if is_jar:
		_film.shader = preload("res://game/hands/jar_glass.gdshader")
		_film.set_shader_parameter("finish", texture)
		_lid = Node3D.new()
		_lid.name = "Lid"
		model.add_child(_lid)
		var cap := mesh.duplicate() as MeshInstance3D
		cap.position.y = -CAP_HEIGHT
		var metal := _film.duplicate() as ShaderMaterial
		metal.set_shader_parameter("lid", true)
		metal.render_priority = 1
		cap.material_override = metal
		_lid.add_child(cap)
	else:
		_film.shader = preload("res://game/hands/bag_film.gdshader")
		_film.set_shader_parameter("film", texture)
	mesh.material_override = _film


func _sync_visibility() -> void:
	model.visible = visible
