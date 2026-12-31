extends Node3D
## Roofline details in world space. A single batch per primitive across both rings.
const IRON := Color("394657")
const COPPER := Color("578881")
const CLAY := Color("9b5846")

var _flowers := preload("res://game/world/flower_boxes.gd").new()
var _boxes: Array[Transform3D] = []
var _colors: Array[Color] = []
var _round: Array[Transform3D] = []
var _tints: Array[Color] = []


func _block(at: Vector3, size: Vector3, tint: Color) -> void:
	_boxes.append(Transform3D(Basis.from_scale(size), at))
	_colors.append(tint)


func _drum(at: Vector3, size: Vector3, tint: Color) -> void:
	_round.append(Transform3D(Basis.from_scale(size), at))
	_tints.append(tint)


func dress(at: Vector3, width: float, stone: Color, style: int, index: int, distant: bool) -> void:
	var depth := width * 0.84
	var trim := stone.lightened(0.35)
	var shade := stone.darkened(0.32)
	var side := 1.0 if index % 2 == 0 else -1.0
	var center := at + Vector3(width*0.19*side, 0, 0)
	match style:
		0: # Art Deco setbacks and continuous ribs on the two street faces.
			for step in 3:
				var span := width * (0.78 - step * 0.19)
				_block(at + Vector3.UP*(1.0 + step*1.65), Vector3(span,1.8,span*0.84), stone)
				_block(at + Vector3.UP*(1.88 + step*1.65), Vector3(span+0.2,0.22,span*0.84+0.2), trim)
				for side_z: float in [-1,1]:
					_block(at + Vector3(0,0.99 + step*1.65,side_z*span*0.42),
						Vector3(span*0.77,0.78,0.085),IRON)
					for dx: float in [-0.22,0.0,0.22]:
						_block(at + Vector3(span*dx,0.99 + step*1.65,side_z*span*0.42),
							Vector3(0.13,0.83,0.16),trim)
			_drum(at + Vector3.UP*5.58, Vector3(0.96,0.72,0.96), COPPER)
			_drum(at + Vector3.UP*6.55, Vector3(0.21,1.98,0.21), COPPER)
		1: # Old brick stacks with terracotta chimney pots.
			for k in 2:
				var foot := center + Vector3((k-0.5)*1.3,0,-0.6)
				_block(foot + Vector3.UP*1.02, Vector3(0.84,2,0.96), shade)
				_block(foot + Vector3.UP*2.0, Vector3(1.09,0.27,1.21), trim)
				_drum(foot + Vector3.UP*2.42, Vector3(0.53,0.66,0.53), CLAY)
		2: # Riveted cistern with a lip and painted hoops.
			_block(center + Vector3.UP*1.31, Vector3(2.68,0.19,2.68), IRON)
			for x: float in [-0.88,0.88]:
				for z: float in [-0.88,0.88]:
					_block(center + Vector3(x,0.68,z), Vector3(0.31,1.32,0.31), IRON)
					_block(center + Vector3(x,0.18,z), Vector3(0.52,0.31,0.52), trim)
			_drum(center + Vector3.UP*2.7,Vector3(2.9,2.7,2.9),Color("ae7855"))
			for y: float in [1.50,3.65,4.07]:
				_drum(center + Vector3.UP*y,Vector3(3.06,0.19,3.06),IRON)
			_drum(center + Vector3.UP*4.29,Vector3(2.47,0.31,2.47),COPPER)
		3: # Green copper lantern on a masonry penthouse.
			_block(at + Vector3.UP*1.2,Vector3(width*0.6,2.3,depth*0.6),shade)
			_block(at + Vector3.UP*2.4,Vector3(width*0.65,0.32,depth*0.65),trim)
			_drum(at + Vector3.UP*3.48,Vector3(3.3,2,3.3),COPPER)
			_drum(at + Vector3.UP*4.5,Vector3(3.65,0.35,3.65),IRON)
		4: # Apartment terraces.
			var front := -1.0 if at.z >= 0 else 1.0
			for j in (2 if distant else 5):
				var balcony := at + Vector3(0,-2.6*(j+1),front*(depth*0.5+0.35))
				_flowers.row(Transform3D.IDENTITY, balcony + Vector3(0,0.788,front*0.43), 1.65)
				_block(balcony,Vector3(width*0.71,0.18,1.0),trim)
				_block(balcony + Vector3(0,0.39,front*0.43),Vector3(width*0.71,0.69,0.12),COPPER)
				_block(balcony + Vector3(0,0.75,front*0.43),Vector3(width*0.72,0.076,0.145),IRON)
				for s: float in [-1,1]:
					_block(balcony + Vector3(s*(width*0.355-0.09),0.38,0),
						Vector3(0.16,0.69,0.91),shade)
					_block(balcony + Vector3(s*width*0.28,-0.23,-front*0.18),
						Vector3(0.23,0.37,0.66),trim)
		5: # Elevator penthouse with a bolted aerial.
			_block(center + Vector3.UP*1.25,Vector3(2.9,2.4,3.35),shade)
			_block(center + Vector3.UP*2.48,Vector3(3.25,0.22,3.66),trim)
			_block(center + Vector3.UP*2.7,Vector3(0.52,0.38,0.52),IRON)
			_block(center + Vector3.UP*4.1,Vector3(0.13,3.35,0.13),IRON)
			for j in 3:
				_block(center + Vector3.UP*(4.4+j*0.59),Vector3(2.5-j*0.48,0.12,0.12),IRON)
	if not distant:
		for s: float in [-1,1]:
			for z: float in [-1,1]:
				_block(at + Vector3(s*(width*0.5-0.078),-6.55,z*(depth*0.5-0.078)),
					Vector3(0.245,13.04,0.245),trim)
		for level: float in [7.8,13.0]:
			_block(at - Vector3.UP*level,Vector3(width+0.22,0.19,depth+0.22),trim)


func _batch(title: String, mesh: Mesh, poses: Array[Transform3D], colors: Array[Color]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
		mm.set_instance_color(i, colors[i])
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.76
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = mm
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	poses.clear()
	colors.clear()


func finish() -> void:
	_flowers.assemble(self)
	var drum := CylinderMesh.new()
	drum.height = 1.0
	drum.top_radius = 0.5
	drum.bottom_radius = 0.5
	drum.rings = 0
	drum.radial_segments = 12
	_batch("Cornices", BoxMesh.new(), _boxes, _colors)
	_batch("Cisterns", drum, _round, _tints)
