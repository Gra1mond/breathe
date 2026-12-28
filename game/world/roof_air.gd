extends GPUParticles3D
## Soft puffs are advected by the same prevailing wind as the rooftop vents.

func configure(chimney: bool) -> void:
	name = "ChimneyVapor" if chimney else "VentDust"
	amount = 32 if chimney else 18
	lifetime = 5.2 if chimney else 2.9
	preprocess = lifetime
	fixed_fps = 30
	randomness = 0.26
	visibility_aabb = AABB(Vector3(-2,-1,-2), Vector3(10,9,5))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var air := ParticleProcessMaterial.new()
	air.direction = Vector3(0.19,1.0,0.07)
	air.spread = 14.0
	air.initial_velocity_min = 0.57 if chimney else 0.25
	air.initial_velocity_max = 0.94 if chimney else 0.54
	air.gravity = Vector3(0.32,0.041,0.023)
	air.scale_min = 0.74
	air.scale_max = 1.15
	air.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	air.emission_box_extents = Vector3(0.12,0.05,0.12)
	var ramp := GradientTexture1D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0.0,0.14,0.53,1.0])
	ramp.gradient.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,0.30),
		Color(1,1,1,0.16), Color(1,1,1,0)])
	air.color_ramp = ramp
	var growth := CurveTexture.new()
	growth.curve = Curve.new()
	growth.curve.add_point(Vector2(0,0.19))
	growth.curve.add_point(Vector2(1,1))
	air.scale_curve = growth
	process_material = air
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * (2.05 if chimney else 0.43)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/world/roof_vapor.gdshader")
	puff.material = paint
	draw_pass_1 = puff
	emitting = true
