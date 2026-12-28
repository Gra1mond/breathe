extends Node3D

const DELAY := 0.86
const TRANSIT := 3.65
const FINISH := DELAY + TRANSIT
var _route: Curve3D

var pressure := Vector2.ZERO
var _elapsed := 0.0
var _intake: Vector3
var _strength: float
var _lamp := OmniLight3D.new()
var _bands: Array[MeshInstance3D] = []
var _wisps: Array[MeshInstance3D] = []


func launch(intake: Vector3, volume: float, route: Curve3D) -> void:
	_route = route
	_intake = intake
	_strength = lerpf(0.53, 1.0, clampf(volume, 0, 1))
	_lamp.light_color = Color("7dfaff")
	_lamp.shadow_enabled = false
	add_child(_lamp)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.213
	hoop.outer_radius = 0.241
	hoop.rings = 36
	hoop.ring_segments = 8
	for i in 3:
		var band := MeshInstance3D.new()
		band.mesh = hoop
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color("b4fffc") if i == 0 else Color("54dfec")
		band.material_override = paint
		add_child(band)
		_bands.append(band)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://game/world/pulse_vapor.gdshader")
	mist.render_priority = 4

	for i in 24:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.material_override = mist.duplicate()
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_wisps.append(puff)
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= FINISH:
		queue_free()
		return
	var t := clampf((_elapsed - DELAY) / TRANSIT, 0, 1)
	# Slow over the roof, then accelerate down the facade.
	var distance := _route.get_baked_length() * (0.32*t + 0.68*t*t*t)
	var envelope := smoothstep(0, 0.055, t) * (1.0 - smoothstep(0.66, 0.94, t))
	pressure = Vector2(distance, envelope * _strength)
	var charging := _elapsed < DELAY
	_lamp.position = _intake if charging else _route.sample_baked(distance, true)
	_lamp.omni_range = 1.28 if charging else 2.4
	_lamp.light_energy = _strength * (sin(PI*_elapsed/DELAY) if charging else 3.2 * envelope)
	for i in _bands.size():
		var ring := _bands[i]
		var at := distance - i * 0.34
		ring.visible = at > 0
		ring.transform = _route.sample_baked_with_rotation(maxf(0, at), true)
		ring.rotate_object_local(Vector3.RIGHT, PI/2)
		var radius := 1.0 + pressure.y * 0.49 * exp(-1.36 * pow(i * 0.34, 2))
		ring.scale = Vector3(radius, 3.0 - i*0.7, radius)
		(ring.material_override as StandardMaterial3D).albedo_color.a = (1.0 - 0.19*i) * envelope
	for i in _wisps.size():
		var puff := _wisps[i]
		var seed := float(i) / _wisps.size()
		var angle := i * 2.4 + _elapsed * 2.3
		var radial := Vector3(cos(angle),0,sin(angle))
		var opacity: float
		if charging:
			var u := fposmod(_elapsed*1.6 + seed,1.0)
			puff.position = _intake + global_basis.inverse() * (radial * 0.24 + Vector3.UP * 0.52) * (1.0-u)
			puff.scale = Vector3.ONE * 0.15 * _strength
			opacity = 0.86*sin(PI*u)
		else:
			var at := maxf(0, distance - seed*1.15)
			var frame := _route.sample_baked_with_rotation(at, true)
			puff.position = frame * (Vector3(radial.x,radial.z,0) * (0.32 + seed*0.08))
			puff.scale = Vector3.ONE * 0.16
			opacity = envelope * (1.0-seed) * smoothstep(0, 0.5, at)
		(puff.material_override as ShaderMaterial).set_shader_parameter("opacity", opacity)
