extends Node3D

# Coordinates are in the imported FBX skeleton's Z-up space.
@onready var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _ready() -> void:
	var body := find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	# Cull the face and torso for the eye camera. Keep the FBX skin, weights and materials.
	var arrays := body.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var arm_bones := {}
	for i in body.skin.get_bind_count():
		var bone := String(body.skin.get_bind_name(i))
		if "Arm" in bone or "Hand" in bone:
			arm_bones[i] = true
	var visible_indices := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var visible_weight := 0.0
		for j in 3:
			var start := 4 * indices[i+j]
			for k in range(start, start+4):
				if arm_bones.has(bones[k]):
					visible_weight += weights[k]
		if visible_weight > 1.5:
			visible_indices.append(indices[i])
			visible_indices.append(indices[i+1])
			visible_indices.append(indices[i+2])
	arrays[Mesh.ARRAY_INDEX] = visible_indices
	var first_person := ArrayMesh.new()
	first_person.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	first_person.surface_set_material(0, body.get_active_material(0))
	body.mesh = first_person


func pose(jar: bool, relaxed: bool) -> void:
	skeleton.reset_bone_poses()
	for side in ["Left", "Right"]:
		_grip(side, jar, relaxed)


func _aim(bone: int, child: int, direction: Vector3) -> void:
	var transform_now := skeleton.get_bone_global_pose(bone)
	var current := (_point(child) - transform_now.origin).normalized()
	transform_now.basis = Basis(Quaternion(current, direction.normalized())) * transform_now.basis
	skeleton.set_bone_global_pose(bone, transform_now)


func _point(bone: int) -> Vector3:
	return skeleton.get_bone_global_pose(bone).origin


func _frame(axis: Vector3, up: Vector3) -> Basis:
	var forward := axis.normalized()
	var normal := forward.cross(up).normalized()
	return Basis(forward, normal.cross(forward), normal)


func _grip(side: String, jar: bool, relaxed: bool) -> void:
	var left := side == "Left"
	var sign_x := 1.0 if left else -1.0
	var prefix := "mixamorig_" + side
	var arm := skeleton.find_bone(prefix + "Arm")
	var elbow := skeleton.find_bone(prefix + "ForeArm")
	var hand := skeleton.find_bone(prefix + "Hand")
	var wrist := Vector3(sign_x * 0.174, -0.215, 0.669) if jar else Vector3(sign_x * 0.242, -0.215, 0.702)
	if relaxed:
		wrist = Vector3(sign_x * 0.30, -0.17, 0.548)
	var reach := wrist - _point(arm)
	var upper := _point(arm).distance_to(_point(elbow))
	var lower := _point(elbow).distance_to(_point(hand))
	var along := (upper*upper - lower*lower + reach.length_squared()) / (2.0 * reach.length())
	var bend := Vector3(sign_x, 0, -1.35).slide(reach.normalized()).normalized()
	_aim(arm, elbow, reach.normalized()*along + bend*sqrt(maxf(0, upper*upper-along*along)))
	_aim(elbow, hand, wrist - _point(elbow))
	var palm := skeleton.get_bone_global_pose(hand)
	var index := skeleton.find_bone(prefix + "HandIndex1")
	var middle := skeleton.find_bone(prefix + "HandMiddle1")
	var pinky := skeleton.find_bone(prefix + "HandPinky1")
	var source := _frame(_point(middle) - _point(hand), _point(index) - _point(pinky))
	var target := _frame(Vector3(-sign_x * (0.34 if jar else 0.41), -1, -0.09), Vector3(0, 0, 1))
	palm.basis = target * source.inverse() * palm.basis
	skeleton.set_bone_global_pose(hand, palm)
	if relaxed:
		return

	# Per-finger offsets match the two sides of this character's gloves.
	var angles := Vector3(0.25, 0.58, 0.85) if jar else Vector3(0.46, 1.15, 1.58)
	var offsets := Vector4(0.007, 0.162, 0.092, -0.5) if left else Vector4(0.095, 0.177, 0.020, -0.62)
	var thumb_y := -0.39 if left else -0.53
	if jar:
		offsets = Vector4(-0.082, 0.048, -0.02, -0.165) if left else Vector4(-0.037, 0.048, -0.003, -0.14)
		thumb_y = 0.71 if left else 0.622
	var fingers := [index, middle, skeleton.find_bone(prefix + "HandRing1"), pinky]
	for finger in 4:
		for joint in 3:
			var angle := angles[joint] + offsets[finger]
			var bone: int = fingers[finger] + joint
			_aim(bone, bone+1, Vector3(-sign_x*sin(angle), -cos(angle), -0.09))
	var thumb := skeleton.find_bone(prefix + "HandThumb1")
	for joint in 3:
		_aim(thumb+joint, thumb+joint+1, Vector3(-sign_x, thumb_y, -0.25))
