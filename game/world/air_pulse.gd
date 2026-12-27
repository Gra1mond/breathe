extends Node3D
## A short intake swirl, a pressure wave along the stack and a dispersing puff.

const DELAY := 0.86
const ASCENT := 3.47
const FINISH := DELAY + ASCENT + 1.65

var pressure := Vector2.ZERO
var _elapsed := 0.0
var _intake: Vector3
var _strength: float
var _lamp := OmniLight3D.new()
var _bands: Array[MeshInstance3D] = []
var _wisps: Array[MeshInstance3D] = []


func launch(intake: Vector3, volume: float) -> void:
	_intake = intake
	_strength = lerpf(0.53, 1.0, clampf(volume, 0, 1))
	_lamp.light_color = Color("7dfaff")
	_lamp.shadow_enabled = false
	add_child(_lamp)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.66
	hoop.outer_radius = 0.716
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
	var t := clampf((_elapsed - DELAY) / ASCENT, 0, 1)
	var height := 0.58 + 28.0 * (0.32*t + 0.68*t*t)
	var envelope := smoothstep(0.0,0.07,t) * (1.0 - smoothstep(0.84,1.0,t))
	pressure = Vector2(height, envelope * _strength)
	var charging := _elapsed < DELAY
	_lamp.position = _intake + Vector3.UP*0.22 if charging else Vector3.UP*height
	_lamp.omni_range = 1.28 if charging else 2.85
	_lamp.light_energy = _strength * (sin(PI*_elapsed/DELAY) if charging else 3.8 * (1.0 - smoothstep(0.8,1.0,t)))
	for i in _bands.size():
		var band := _bands[i]
		var y := height - i * (0.3 + t*0.62)
		band.visible = not charging and y > 0.43 and t < 1.0
		band.position.y = y
		var radius := 1.0 + pressure.y * 0.47 * (1.0 - smoothstep(0.0,1.65,height-y))
		band.scale = Vector3(radius, 2.8 - i*0.74, radius)
		var paint := band.material_override as StandardMaterial3D
		paint.albedo_color.a = maxf(0, 1.0 - i*0.19 - smoothstep(0.76,1.0,t))
	for i in _wisps.size():
		var puff := _wisps[i]
		var seed := float(i) / _wisps.size()
		var angle := i * 2.4 + _elapsed * 2.3
		var radial := Vector3(cos(angle),0,sin(angle))
		var opacity: float
		if charging:
			var u := fposmod(_elapsed*1.6 + seed,1.0)
			puff.position = _intake + radial * 0.24*(1.0-u) + Vector3.UP * 0.52*(1.0-u)
			puff.scale = Vector3.ONE * 0.15 * _strength
			opacity = 0.86*sin(PI*u)
		elif t < 0.86:
			puff.position = radial*(0.62+0.12*seed) + Vector3.UP*(height - seed*(1.1 + t*2.7))
			puff.scale = Vector3(0.2,0.68,1.0) * (1.0+t)
			opacity = _strength*(1.0-seed)*smoothstep(0.48,1.0,puff.position.y)*(1.0-smoothstep(0.79,0.86,t))
		else:
			var u := clampf((_elapsed - DELAY - ASCENT*0.86 - seed*0.39)/1.72,0,1)
			puff.position = Vector3.UP*(22.8+u*(6.0+5.0*seed)) + radial*u*3.1 + Vector3.RIGHT*u*u*3.5
			puff.scale = Vector3.ONE*(0.5+u*5.2)*_strength
			opacity = sin(u*PI)*0.82
		(puff.material_override as ShaderMaterial).set_shader_parameter("opacity", opacity)
