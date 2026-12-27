extends Node3D

const CAR := preload("res://game/models/cartoon_car.glb")
const GLOW := preload("res://game/world/street_glow.gdshader")
const SPEED := 7.0
const END_X := 48.0
const SPAN := 2.0 * END_X
const LANE_OFFSET := 1.35
const FORWARD_COUNT := 8
const REVERSE_COUNT := 7
const REVERSE_PHASE := 3.2
const HEADLIGHT_X := 1.08
const HEADLIGHT_Y := 0.92
const HEADLIGHT_Z := 0.52
const TRANSFORM_STRIDE := 12

const JUNCTION := 14.0
const STOP_OFFSET := 5.0
const GAP := 3.25

static var _car_mesh: Mesh
static var _headlight_mesh: ArrayMesh

var phase_offset: float = 0.0
var road_lighting: ShaderMaterial

var _clock := 0.0
var _positions := PackedFloat32Array()
var _signals := ShaderMaterial.new()
var _multimesh: MultiMesh
var _headlights: MultiMesh
var _transforms := PackedFloat32Array()


func _ready() -> void:
	if _car_mesh == null:
		_load_car_meshes()
	_multimesh = _add_batch("Cars", _car_mesh,
		AABB(Vector3(-49.2, -0.01, -2.3), Vector3(98.4, 2.4, 4.6)))
	_headlights = _add_batch("Headlights", _headlight_mesh,
		AABB(Vector3(-49.6, 0.90, -2.3), Vector3(99.2, 0.05, 4.6)))
	_positions.resize(_multimesh.instance_count)
	_transforms.resize(_multimesh.instance_count * TRANSFORM_STRIDE)
	# Three rows of four floats: basis on the diagonal and translation in the last column.
	for index in _multimesh.instance_count:
		var slot := index * TRANSFORM_STRIDE
		var direction := 1.0 if index < FORWARD_COUNT else -1.0
		_transforms[slot] = direction
		_transforms[slot + 5] = 1.0
		_transforms[slot + 10] = direction
		_transforms[slot + 11] = direction * LANE_OFFSET
		var phase := SPAN * index / FORWARD_COUNT
		if direction < 0:
			phase = REVERSE_PHASE + SPAN * (index - FORWARD_COUNT) / REVERSE_COUNT
		_positions[index] = direction * (fposmod(phase + phase_offset, SPAN) - END_X)
	_signals.shader = GLOW
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pole := CylinderMesh.new()
		pole.height = 3.6
		pole.top_radius = 0.065
		pole.bottom_radius = 0.11
		post.mesh = pole
		post.position = Vector3(JUNCTION + side * 3.3, 1.8, side * 3.1)
		add_child(post)
		var housing := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.58, 1.2)
		var casing := StandardMaterial3D.new()
		casing.albedo_color = Color("e4a032")
		box.material = casing
		housing.mesh = box
		housing.position = post.position + Vector3(0, 1.6, -side * 0.52)
		add_child(housing)
		var lens := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.65, 1.65)
		plane.material = _signals
		lens.mesh = plane
		lens.position = housing.position + Vector3(-side * 0.3, 0.31, 0)
		lens.rotation.z = side * 0.65
		add_child(lens)
	road_lighting.set_shader_parameter("junction", JUNCTION)
	_process(0.0)


func _add_batch(title: String, mesh: Mesh, bounds: AABB) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = FORWARD_COUNT + REVERSE_COUNT
	batch.custom_aabb = bounds
	var model := MultiMeshInstance3D.new()
	model.name = title
	model.multimesh = batch
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return batch


func _process(delta: float) -> void:
	_clock = fposmod(_clock + delta, 14.0)
	var red := _clock >= 6.0 and _clock < 11.0
	var tint := Color("ff4231") if red else (Color("ffba31") if _clock >= 4.8 and _clock < 6.0 else Color("35ffaf"))
	_signals.set_shader_parameter("tint", tint * 2.0)
	road_lighting.set_shader_parameter("signal_color", tint)
	# Read the entire previous frame before moving any car, including the loop leader.
	for index in _positions.size():
		var forward := index < FORWARD_COUNT
		var direction := 1.0 if forward else -1.0
		var next := (index + 1) % FORWARD_COUNT if forward else FORWARD_COUNT + (index + 1 - FORWARD_COUNT) % REVERSE_COUNT
		var x := _positions[index] * direction
		var room := fposmod(_positions[next] * direction - x, SPAN) - GAP
		if red:
			room = minf(room, fposmod(JUNCTION * direction - STOP_OFFSET - x, SPAN))
		var travel := clampf(room, 0.0, SPEED * delta)
		_transforms[index * TRANSFORM_STRIDE + 3] = direction * (fposmod(x + travel + END_X, SPAN) - END_X)
	for index in _positions.size():
		_positions[index] = _transforms[index * TRANSFORM_STRIDE + 3]
	_multimesh.buffer = _transforms
	_headlights.buffer = _transforms
	road_lighting.set_shader_parameter("cars", _positions)


static func _load_car_meshes() -> void:
	var car := CAR.instantiate()
	var model := car as MeshInstance3D
	if model == null:
		model = car.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_car_mesh = model.mesh.duplicate()
	for i in _car_mesh.get_surface_count():
		var material := _car_mesh.surface_get_material(i) as StandardMaterial3D
		if material and material.resource_name in ["Canvas ivory", "Dusty coral coach paint"]:
			var enamel := ShaderMaterial.new()
			enamel.shader = preload("res://game/world/enamel.gdshader")
			enamel.set_shader_parameter("roof", material.resource_name == "Canvas ivory")
			_car_mesh.surface_set_material(i, enamel)
		elif material:
			var paint := material.duplicate() as StandardMaterial3D
			paint.disable_fog = true
			_car_mesh.surface_set_material(i, paint)
	car.free()
	# Keep the transparent lenses in their own draw, using the exact same transform buffer.
	var lens := PlaneMesh.new()
	lens.size = Vector2(0.85, 0.85)
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	var lenses := SurfaceTool.new()
	lenses.begin(Mesh.PRIMITIVE_TRIANGLES)
	lenses.set_material(glow)
	for side in [-1.0, 1.0]:
		lenses.append_from(lens, 0, Transform3D(Basis.IDENTITY, Vector3(HEADLIGHT_X, HEADLIGHT_Y, side * HEADLIGHT_Z)))
	_headlight_mesh = lenses.commit()
