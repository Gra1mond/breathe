extends RefCounted

const MODEL := preload("res://game/models/flower_box.glb")
static var _mesh: ArrayMesh
var poses: Array[Transform3D] = []


func row(frame: Transform3D, center: Vector3, width: float) -> void:
	# The source is one metre wide, rooted at the bottom centre.
	var count := maxi(1, roundi(width / 1.65))
	var pitch := width / count
	var size := Vector3(pitch * 0.96, 1.55, 1.07)
	for i in count:
		var offset := Vector3.RIGHT * ((i + 0.5) * pitch - width * 0.5)
		poses.append(frame * Transform3D(Basis.from_scale(size), center + offset))


func assemble(parent: Node3D) -> void:
	if poses.is_empty():
		return
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = _flowering_box()
	group.instance_count = poses.size()
	var bounds := AABB()
	for i in poses.size():
		group.set_instance_transform(i, poses[i])
		var box := poses[i] * group.mesh.get_aabb()
		bounds = box if i == 0 else bounds.merge(box)
	group.custom_aabb = bounds
	var display := MultiMeshInstance3D.new()
	display.name = "FlowerBoxes"
	display.multimesh = group
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(display)
	poses.clear()


# Petal centres follow the front of the foliage in the original GLB.
static func _flowering_box() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var source := MODEL.instantiate()
	var part := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_mesh = part.mesh.duplicate()
	# The imported shadow mesh has no surface for the petals.
	_mesh.shadow_mesh = null
	source.free()
	var petals := SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := [Color("ff6984"), Color("fff3db"), Color("ffac34")]
	var buds := [Vector3(-0.38,0.38,0.13), Vector3(-0.24,0.43,0.13),
		Vector3(-0.1,0.34,0.16), Vector3(0.05,0.43,0.17),
		Vector3(0.22,0.38,0.17), Vector3(0.38,0.36,0.16)]
	for i in buds.size():
		var center: Vector3 = buds[i]
		var right := Vector3.RIGHT * 0.8
		var up := Vector3(0, 1, -0.36)
		for j in 5:
			var angle := j * TAU / 5.0 + i
			var axis := right * cos(angle) + up * sin(angle)
			var across := up * cos(angle) - right * sin(angle)
			petals.set_color(colors[i % colors.size()])
			_disc(petals, center + axis*0.036, axis*0.032, across*0.025)
		petals.set_color(Color("ffce45"))
		_disc(petals, center + Vector3.BACK*0.003, right*0.021, up*0.021)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.9
	petals.set_material(paint)
	petals.generate_normals()
	petals.index()
	petals.commit(_mesh)
	return _mesh


static func _disc(surface: SurfaceTool, center: Vector3, x: Vector3, y: Vector3) -> void:
	for j in 8:
		surface.add_vertex(center)
		for k: int in [j+1, j]:
			var angle := k * TAU / 8.0
			surface.add_vertex(center + x*cos(angle) + y*sin(angle))
