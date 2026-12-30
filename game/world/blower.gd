extends Node3D

@onready var rotor := find_child("Rotor", true, false) as MeshInstance3D
@onready var cooling := find_child("CoolingRotor", true, false) as Node3D
var original_rotor: MeshInstance3D
@onready var housing := find_child("BlowerHousing", true, false) as MeshInstance3D
var original: MeshInstance3D
static var near_material: ShaderMaterial
static var far_material: ShaderMaterial


func _ready() -> void:
	var close_model := preload("res://game/models/blower_close.glb").instantiate()
	add_child(close_model)
	original = close_model.find_child("BlowerHousing", true, false) as MeshInstance3D
	original.name = "OriginalHousing"
	original_rotor = close_model.find_child("Rotor", true, false)
	original_rotor.name = "OriginalRotor"
	if not near_material:
		var paint := housing.mesh.surface_get_material(0) as StandardMaterial3D
		far_material = ShaderMaterial.new()
		far_material.shader = preload("res://game/world/blower_lod.gdshader")
		far_material.set_shader_parameter("paint", paint.albedo_texture)
		near_material = far_material.duplicate()
		near_material.set_shader_parameter("close_mesh", true)
	housing.material_override = far_material
	rotor.material_override = far_material
	housing.visibility_range_begin = 1.15
	_set_lod(true)


func _set_lod(enabled: bool) -> void:
	original.material_override = near_material if enabled else null
	original_rotor.material_override = original.material_override
	original.visibility_range_end = 2.85 if enabled else 0.0
	original_rotor.visibility_range_end = original.visibility_range_end
	rotor.visibility_range_begin = housing.visibility_range_begin


func toggle_lod() -> void:
	housing.visible = not housing.visible
	_set_lod(housing.visible)
	rotor.visible = housing.visible


func _process(delta: float) -> void:
	rotor.rotate_x(delta * TAU)
	original_rotor.basis = rotor.basis
	cooling.rotation.x = rotor.rotation.x
