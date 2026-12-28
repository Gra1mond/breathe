extends Node2D

# UV-like coordinates: ±1 at the two pinches, v=0 on the mouth, v=1 at the base.
var drawing_air := false
var flow := 0.0
var _clock := 0.0
var _pleats_start: int
var _pieces: Array[Polygon2D] = []
var _silhouettes: Array[PackedVector2Array] = []


func _process(delta: float) -> void:
	if not drawing_air and flow == 0.0:
		return
	_clock += delta
	flow = move_toward(flow, 1.0 if drawing_air else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if flow <= 0.0:
		return
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		var t := fposmod(_clock * (1.08 + 0.08*(i%4)) + i*0.38197, 1.0)
		var start := Vector2(side*(105 + 27*(i%5)), -85 - (i%3)*36)
		var bend := Vector2(side*91, -137 + 30*(i%4))
		var end := Vector2(side*(12 + i%4*10), 8)
		var opacity := flow * sin(PI*t)
		var tip := start.bezier_interpolate(bend, Vector2(side*23,-76), end, t)
		draw_circle(tip, 5.0, Color(0.03,0.42,0.57,opacity*0.49),true,-1.0,true)
		draw_circle(tip, 3.2, Color(0.86,1.0,1.0,opacity*0.85), true, -1.0, true)
		for j in 7:
			var u := maxf(0.0, t - (j+1)*0.024)
			var tail := start.bezier_interpolate(bend,Vector2(side*23,-76),end,u)
			var fade := opacity * (7-j) / 7.0
			draw_line(tip,tail,Color(0.03,0.36,0.48,fade*0.62),5.2,true)
			draw_line(tip,tail,Color(0.71,1.0,1.0,fade),2.8,true)
			tip = tail


func _ready() -> void:
	_piece(Color(0.06, 0.22, 0.31, 0.20), [-1, 0, -0.83, -0.20, -0.46, -0.40,
		-0.08, -0.45, 0.32, -0.43, 0.72, -0.29, 1, 0, 1.07, 0.24, 1.10, 0.49,
		1.03, 0.78, 0.81, 0.95, 0.46, 1.03, -0.28, 1.06, -0.72, 0.98,
		-0.97, 0.81, -1.10, 0.52, -1.10, 0.26])
	_piece(Color(0.71, 0.94, 0.98, 0.18), [-1, 0, -0.82, -0.17, -0.46, -0.36,
		-0.08, -0.41, 0.32, -0.39, 0.72, -0.25, 1, 0, 1.045, 0.25, 1.07, 0.49,
		1.00, 0.76, 0.79, 0.92, 0.45, 1.00, -0.28, 1.025, -0.70, 0.95,
		-0.94, 0.79, -1.07, 0.51, -1.07, 0.26])
	# Side gussets and heat-sealed hem leave the middle nearly clear.
	_piece(Color(0.58, 0.89, 0.94, 0.35), [-1, 0, -0.87, 0.15, -0.91, 0.39,
		-0.83, 0.70, -0.69, 0.90, -0.91, 0.79, -1.04, 0.55, -1.07, 0.25])
	_piece(Color(0.31, 0.69, 0.78, 0.36), [1, 0, 1.05, 0.27, 1.06, 0.50,
		0.98, 0.75, 0.79, 0.92, 0.58, 0.97, 0.78, 0.77, 0.91, 0.55,
		0.92, 0.32, 0.88, 0.19])
	_piece(Color(0.68, 0.95, 0.97, 0.65), [-0.92, 0.77, -0.70, 0.91, -0.26, 0.98,
		0.45, 0.95, 0.79, 0.88, 0.98, 0.75, 0.81, 0.94, 0.45, 1.015,
		-0.26, 1.045, -0.71, 0.97])
	_piece(Color(0.91, 0.98, 1.0, 0.93), [-1, 0, -0.82, -0.18, -0.46, -0.37,
		-0.08, -0.425, 0.32, -0.40, 0.72, -0.26, 1, 0, 0.72, -0.19,
		0.32, -0.33, -0.08, -0.35, -0.46, -0.30, -0.82, -0.11])
	_piece(Color(0.97, 1.0, 1.0, 0.84), [-0.76, 0.29, -0.62, 0.16, -0.41, 0.09,
		-0.20, 0.08, -0.39, 0.15, -0.58, 0.26, -0.69, 0.31])
	_piece(Color(0.94, 1.0, 1.0, 0.68), [-0.81, 0.42, -0.75, 0.34, -0.68, 0.32,
		-0.73, 0.40, -0.78, 0.46])
	_piece(Color(0.83, 0.98, 1.0, 0.58), [0.89, 0.16, 0.70, 0.28, 0.52, 0.29,
		0.33, 0.24, 0.52, 0.32, 0.71, 0.32])
	_piece(Color(0.19, 0.47, 0.57, 0.39), [-0.83, 0.70, -0.55, 0.54, -0.15, 0.60,
		0.09, 0.70, -0.16, 0.64, -0.55, 0.59])
	_piece(Color(0.87, 0.98, 1.0, 0.64), [0.25, 0.85, 0.70, 0.66, 0.56, 0.82])
	_piece(Color(0.27, 0.54, 0.63, 0.37), [-0.92, 0.27, -0.88, 0.36, -0.90, 0.52,
		-0.81, 0.69, -0.87, 0.61, -0.94, 0.49, -0.94, 0.34])
	_piece(Color(0.95, 1.0, 1.0, 0.52), [0.50, 0.95, 0.70, 0.87, 0.81, 0.78,
		0.73, 0.88, 0.60, 0.94])

	# Folded rim, seams and reflections on the two layers of clear film.
	_piece(Color("4568779e"), [-1,0,-0.65,0.12,-0.14,0.17,0.42,0.14,1,0,
		0.44,0.19,-0.14,0.22,-0.66,0.16])
	_piece(Color("faffffd9"), [-1,0,-0.65,0.08,-0.14,0.13,0.42,0.10,1,0,
		0.42,0.15,-0.14,0.18,-0.65,0.12])
	_piece(Color("f2ffffaa"), [-0.84,-0.09,-0.5,-0.29,-0.13,-0.32,-0.46,-0.20])
	_piece(Color("c8faff72"), [0.26,-0.27,0.65,-0.18,0.81,-0.08,0.54,-0.14])
	for side: float in [-1, 1]:
		_piece(Color("f3ffffba"), [side,0,side*0.99,0.34,side*0.92,0.61,
			side*0.78,0.79,side*0.91,0.52])
		_piece(Color("36749178"), [side,0,side*0.78,0.21,side*0.55,0.48,side*0.83,0.25])
		_piece(Color("efffff91"), [side*0.85,0.75,side*0.46,0.91,side*0.16,0.93,side*0.61,0.91])
	_pleats_start = _pieces.size()
	for side: float in [-1, 1]:
		for i in 3:
			var u := side * (0.76 - i * 0.21 + 0.052 * sin(i*4.1 + side))
			_piece(Color("42738659"), [u,0.96,u+side*0.043,0.69,u-side*0.16,0.34+0.12*sin(i*1.7+side),u,0.68])
			_piece(Color("faffff74"), [u,0.96,u-side*0.033,0.71,u-side*0.16,0.34+0.12*sin(i*1.7+side),u,0.68])


func _deform(fill: float, width: float, flutter: float) -> void:
	var tautness := 1.0 - fill
	var rise := lerpf(19.0, 121.0, fill)
	var drop := lerpf(50.0, 112.0, fill)
	for i in _pieces.size():
		if i >= _pleats_start:
			_pieces[i].modulate.a = tautness * tautness
		var shape := _silhouettes[i]
		var points := PackedVector2Array()
		points.resize(shape.size())
		for j in shape.size():
			var uv := shape[j]
			var freedom := clampf(1.0 - absf(uv.x), 0.0, 1.0)
			# The fold phase is shared across each vertical section so the narrow
			# lip and seam strips cannot cross when the bag is small.
			var fold := sin(uv.x * 7.0) * 4.0 * tautness
			var y := uv.y * (rise if uv.y < 0.0 else drop)
			y += freedom * (fold + flutter * (1.0 - 0.5 * absf(uv.y)))
			var x := uv.x * width + freedom * flutter * 0.5
			points[j] = Vector2(x, y)
		_pieces[i].polygon = points


func _piece(color: Color, coordinates: Array) -> void:
	var polygon := Polygon2D.new()
	polygon.color = color
	polygon.antialiased = true
	add_child(polygon)
	_pieces.append(polygon)
	var points := PackedVector2Array()
	for i in range(0, coordinates.size(), 2):
		points.append(Vector2(coordinates[i], coordinates[i + 1]))
	_silhouettes.append(points)
