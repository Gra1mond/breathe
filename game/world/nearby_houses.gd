extends Node3D

const INK = "273749"
const TRIM = "f9e3be"
const COPPER = "437f7e"
const GOLD = "edab58"
const CLAY = "b45744"
const SHADOW = "513e4b"
const LEAF = "407866"
const HEIGHT = 2.25
const PITCH = 1.67
const IVY = 5
const IVY_COLORS = ["234c40", "386747", "548350", "709454", "94b566"]
const WIDTHS = [5, 6, 5, 4, 6, 3]
const FLOORS = [10, 9, 13, 10, 11, 10]
const BRICK = ["c87861", "83aea0", "e4bb83", "a190a4", "d68e5c", "bd8062"]
const STONE = ["e8ab85", "c2d7b9", "f2d4a9", "d1b3ac", "eeb481", "deb18a"]
const METAL = ["39686c", "33666b", "366669", "475573", "374756", "354e53"]
var masonry
var panes = ShaderMaterial.new()
var snow_caps: Array[MultiMeshInstance3D] = []
var paint = {}
var shapes = {}
var batches = {}
var frame = Transform3D.IDENTITY

func populate(street_y: float, bricks, colors: Dictionary) -> void:
	masonry = bricks
	prepare()
	# Leave the avenue and the street behind the roof open.
	place(4, Vector3(-11.6, street_y, -30), 0, 0.94, 0.84)
	place(1, Vector3(-18.7, street_y, -10), 0, 1.13, 0.7)
	place(0, Vector3(-29.6, street_y, -2.5), 90, 1.07)
	place(IVY, Vector3(-21.2, street_y, 7), 90, 1.0)
	place(4, Vector3(25, street_y, -4.1), -90, 1.0)
	place(IVY, Vector3(20.9, street_y, 7.0), -90, 1.09)
	place(3, Vector3(-32.3, street_y, 25.2), 90, 0.96)
	place(1, Vector3(-18, street_y, 34), 155, 1.13)
	place(2, Vector3(0, street_y, 36), 188, 1.0)
	place(3, Vector3(15, street_y, 34), -180, 1.06)
	place(1, Vector3(31, street_y, 26), -130, 1.04)
	for mat in paint.values():
		if mat is StandardMaterial3D and not mat.emission_enabled:
			colors[mat] = mat.albedo_color


func arch():
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]
	for i in 13:
		var theta = PI*i/12.0
		rim.append(Vector2(0.5*cos(theta), 0.14+0.36*sin(theta)))
	for i in rim.size():
		var a = rim[i]
		var b = rim[(i+1)%rim.size()]
		for p in [Vector3(0, 0, 0.5), Vector3(b.x, b.y, 0.5), Vector3(a.x, a.y, 0.5),
				Vector3(a.x, a.y, 0.5), Vector3(b.x, b.y, 0.5), Vector3(b.x, b.y, -0.5),
				Vector3(b.x, b.y, -0.5), Vector3(a.x, a.y, -0.5), Vector3(a.x, a.y, 0.5)]:
			mesh.set_uv(Vector2(p.x+0.5, 0.5-p.y))
			mesh.add_vertex(p)
	mesh.generate_normals()
	return mesh.commit()


func prepare():
	panes.shader = preload("res://game/world/nearby_windows.gdshader")
	paint["glass"] = panes
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://game/world/snow_caps.gdshader")
	paint["snow"] = snow
	var cap := BoxMesh.new()
	cap.subdivide_width = 6
	shapes["cap"] = cap
	shapes["arch"] = arch()
	shapes["box"] = BoxMesh.new()
	var ball = SphereMesh.new()
	ball.radial_segments = 24
	ball.rings = 12
	shapes["ball"] = ball
	shapes["ivy"] = ivy_leaf()
	for key in ["cone", "drum", "slope"]:
		var shape = CylinderMesh.new()
		shape.radial_segments = 4 if key == "slope" else 24
		shape.rings = 1
		shape.height = 1
		shape.top_radius = {"cone":0.015, "slope":0.45, "drum":0.5}[key]
		shape.bottom_radius = 0.7071 if key == "slope" else 0.5
		shapes[key] = shape


func part(key, pos, size, tint, rotation = Basis.IDENTITY):
	var tag = key + ":" + tint
	if not batches.has(tag):
		batches[tag] = []
	batches[tag].append(frame * Transform3D(rotation * Basis.from_scale(size), pos))


func material(tint):
	if not paint.has(tint):
		var mat = StandardMaterial3D.new()
		if tint == "ffe4a0":
			mat.emission_enabled = true
			mat.emission = Color("ffc169")
			mat.emission_energy_multiplier = 0.72
		mat.vertex_color_use_as_albedo = tint in IVY_COLORS
		mat.albedo_color = Color(tint)
		mat.roughness = 0.84
		mat.metallic_specular = 0.17
		if tint in BRICK:
			masonry.apply(mat)
		paint[tint] = mat
	return paint[tint]


func assemble(parent):
	for tag in batches:
		var pair = tag.split(":")
		var group = MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.mesh = shapes[pair[0]]
		group.instance_count = batches[tag].size()
		var shape: AABB = group.mesh.get_aabb()
		var bounds := AABB()
		for j in group.instance_count:
			var pose: Transform3D = batches[tag][j]
			group.set_instance_transform(j, pose)
			var piece := pose * shape
			bounds = bounds.merge(piece) if j > 0 else piece
		group.custom_aabb = bounds
		var display = MultiMeshInstance3D.new()
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		display.multimesh = group
		display.material_override = material(pair[1])
		if pair[0] == "cap":
			display.name = "SnowCaps"
			display.hide()
			snow_caps.append(display)
		parent.add_child(display)
	batches.clear()


func set_snow(cover: float) -> void:
	paint["snow"].set_shader_parameter("snow_cover", cover)
	for cap in snow_caps:
		cap.visible = cover > 0.0


func box(x, y, z, w, h, d, color, angle=0.0):
	part("box", Vector3(x, y, z), Vector3(w, h, d), color, Basis(Vector3.RIGHT, angle))


func beam(a, b, width, color):
	var rotation = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	part("box", (a+b)*0.5, Vector3(width, a.distance_to(b), width), color, rotation)


func planter(x, y, z, w):
	box(x, y+0.12, z, w, 0.24, 0.36, CLAY)
	box(x, y+0.24, z, w+0.06, 0.055, 0.41, "ec9c69")
	for i in ceili(w*2.7):
		var px = x-w*0.5+0.18+i*0.37
		part("ball", Vector3(px, y+0.37, z), Vector3(0.56, 0.35+0.14*sin(i*7.0), 0.5), LEAF if i%2 else "809753")


func railing(x, y, z, w, hue):
	for dy in [0.09, 0.61]:
		box(x, y+dy, z, w, 0.055, 0.06, hue)
	var bars = ceili(w/0.23)
	for i in bars+1:
		box(x-w*0.5+w*i/bars, y+0.31, z, 0.038, 0.62, 0.04, hue)


func balcony(x, y, w, garden):
	box(x, y, 0.51, w+0.15, 0.13, 1.04, TRIM)
	part("cap", Vector3(x, y+0.06, 0.54), Vector3(w+0.18, 0.13, 1.06), "snow")
	box(x, y-0.09, 0.51, w+0.06, 0.08, 0.96, INK)
	railing(x, y+0.07, 0.97, w, INK)
	for side in [-1, 1]:
		var px = x+side*(w*0.5-0.13)
		box(x+side*w*0.5, y+0.68, 0.52, 0.055, 0.055, 0.9, INK)
		beam(Vector3(px, y-0.1, 0.86), Vector3(px, y-0.55, 0.04), 0.08, INK)
	if garden:
		planter(x, y+0.065, 0.82, w*0.78)


func window(x, y, style, top):
	var width = 1.31 if top else 1.16
	var h = 1.65 if top else 1.51
	var kind = "box" if style == 2 and not top else "arch"
	part(kind, Vector3(x, y, 0.055), Vector3(width, h, 0.14), TRIM)
	part(kind, Vector3(x, y-0.025, 0.13), Vector3(width-0.18, h-0.19, 0.047), SHADOW)
	part(kind, Vector3(x, y-0.043, 0.158), Vector3(width-0.29, h-0.31, 0.024), "glass")
	box(x, y+0.14, 0.19, width-0.26, 0.052, 0.045, METAL[style])
	box(x, y-0.05, 0.19, 0.046, h-0.31, 0.05, METAL[style])
	box(x, y-h*0.5, 0.12, width+0.09, 0.115, 0.28, TRIM)
	part("cap", Vector3(x, y-h*0.5+0.05, 0.22), Vector3(width+0.12, 0.16, 0.16), "snow")
	part("cap", Vector3(x, y+0.165, 0.2), Vector3(width-0.26, 0.065, 0.09), "snow")
	box(x, y-h*0.5-0.1, 0.07, width-0.07, 0.08, 0.16, SHADOW)
	if top or style == 0:
		box(x, y+h*0.49, 0.12, 0.18, 0.22, 0.15, STONE[style])


func canopy(x, y, width, hue):
	for i in 9:
		var px = x+width*((i+0.5)/9.0-0.5)
		var tint = hue if i%2==0 else TRIM
		box(px, y, 0.57, width/9.0+0.002, 0.08, 1.21, tint, 0.29)
		box(px, y-0.24, 1.14, width/9.0, 0.16, 0.08, tint)


func escape(x, count):
	for level in count:
		var y = 2.95+level*HEIGHT
		box(x, y, 0.56, 2.93, 0.09, 1.11, INK)
		railing(x, y, 1.08, 2.9, INK)
		for s in [-1, 1]:
			box(x+s*1.44, y+0.61, 0.55, 0.05, 0.06, 1.06, INK)
			beam(Vector3(x+s*1.23, y, 1.01), Vector3(x+s*1.23, y-0.6, 0.0), 0.074, INK)
		if level == count-1:
			break
		var sign_x = 1 if level%2 else -1
		for z in [0.44, 0.97]:
			for offset in [0.0, 0.59]:
				beam(Vector3(x-sign_x*1.18, y+offset, z), Vector3(x+sign_x*1.18, y+HEIGHT+offset, z), 0.06, INK)
		for k in 10:
			box(x+sign_x*(k-4.5)*0.236, y+(k+0.5)*0.225, 0.70, 0.25, 0.046, 0.54, INK)


func ivy_leaf() -> ArrayMesh:
	# Two folded halves and a pale central vein share one reusable leaf mesh.
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector2(0, 0), Vector2(0.44, 0.1), Vector2(0.35, -0.18),
		Vector2(0.58, -0.37), Vector2(0.24, -0.44), Vector2(0, -1.0)]
	for side in [-1, 1]:
		var shade := Color.WHITE if side == 1 else Color("c0d2cf")
		for i in range(rim.size() - 1):
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[i+1]
			leaf.set_normal(Vector3.BACK)
			leaf.set_color(shade)
			leaf.add_vertex(Vector3(0, -0.32, 0.08))
			for point in ([a,b] if side == 1 else [b,a]):
				leaf.add_vertex(Vector3(point.x * side, point.y, 0))
	leaf.set_color(Color(1.45, 1.35, 1.08))
	for point in [Vector3(-0.028, 0, 0.09), Vector3(0.028, 0, 0.09), Vector3(0, -0.89, 0.09)]:
		leaf.add_vertex(point)
	return leaf.commit()


func ivy_wall(side: int, span: float, top: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 885 + side
	# Long stems follow the brick piers. Shorter ones spill over the arches.
	for column in 4:
		var x := (column - 1.5) * PITCH
		var edge := column == 0 or column == 3
		for strand in (5 if edge else 2):
			var start := top + rng.randf_range(-0.25, 0.0)
			var end := rng.randf_range(3.0, 8.0) if strand == 0 else rng.randf_range(6.0, top - 1.0)
			var offset := (strand - (2.0 if edge else 0.5)) * 0.16
			ivy_trail(rng, x + offset, start, end, 0.24 + 0.04 * strand)
	for floor_index in FLOORS[IVY]:
		var y := top - floor_index * HEIGHT
		for i in 23:
			var x := span * (i / 22.0 - 0.5)
			var sweep := sin(1.7 * x + side + floor_index * 2.3)
			if floor_index > 0 and sweep < -0.08:
				continue
			var start := y if floor_index == 0 else y - 0.29
			var length := 0.62 + 0.47 * sweep + rng.randf_range(-0.23, 0.22)
			if rng.randf() < 0.14:
				length += 0.69
			ivy_trail(rng, x, start, start - length, rng.randf_range(0.39, 0.49))


func ivy_trail(rng: RandomNumberGenerator, x: float, start: float, end: float, depth: float) -> void:
	var tip := Vector3(x, start, depth)
	beam(Vector3(x, start, 0.05), tip, 0.027, IVY_COLORS[0])
	var phase := rng.randf_range(0.0, TAU)
	var index := 0
	while tip.y > end:
		var y := tip.y - rng.randf_range(0.105, 0.165)
		var sway := 0.09 * sin(phase + y * 3.1) + 0.16 * sin(phase + y * 1.45)
		var next := Vector3(x + sway, y, depth)
		beam(tip, next, 0.028, IVY_COLORS[0])
		var scale_factor := rng.randf_range(0.22, 0.36) * clampf((y - end) * 1.7, 0.5, 1.0)
		var angle := rng.randf_range(0.32, 1.21) * (1 if index % 2 else -1)
		var tint = IVY_COLORS[rng.randi_range(1, 4) if depth > 0.32 else rng.randi_range(0, 2)]
		var pos := next + Vector3.BACK * 0.01
		part("ivy", pos, Vector3.ONE * scale_factor, tint, Basis(Vector3.BACK, angle))
		tip = next
		index += 1


func solar_roof(y: float) -> void:
	for x in [-1.22, 1.22]:
		for dx in [-0.86, 0.86]:
			beam(Vector3(x+dx, y, 0.7), Vector3(x+dx, y+1.79, 0.7), 0.09, INK)
			beam(Vector3(x+dx, y, 1.9), Vector3(x+dx, y+1.79, 0.7), 0.08, INK)
		frame = Transform3D(Basis(Vector3.RIGHT, -0.72), Vector3(x, y+1.25, 1.22))
		box(0, 0, 0, 2.37, 1.94, 0.12, INK)
		box(0, 0, 0.07, 2.33, 1.90, 0.045, "adbdc5")
		for col in 6:
			for row in 5:
				var tint := "284777" if col + row < 6 else "395d90"
				box((col-2.5)*0.37, (row-2)*0.36, 0.10, 0.35, 0.34, 0.025, tint)
		frame = Transform3D.IDENTITY


func tier(style, cols, rows, base, count, ground):
	var width = cols*PITCH+0.65
	var depth = rows*PITCH+0.65
	var start = base + (2.76 if ground else 0.0)
	var top = start+count*HEIGHT+0.73
	var wall = BRICK[style]
	var stone = STONE[style]
	var metal = METAL[style]
	box(0, (base+top)/2, 0, width, top-base, depth, wall)
	if ground:
		box(0, 1.32, 0, width+0.14, 2.64, depth+0.14, stone)
		box(0, 0.12, 0, width+0.34, 0.24, depth+0.34, SHADOW)
		box(0, 2.69, 0, width+0.52, 0.21, depth+0.52, TRIM)
	for band in [[-0.44, 0.14, 0.24, SHADOW], [-0.22, 0.34, 0.61, TRIM], [0, 0.12, 0.71, metal], [0.12, 0.18, 0.42, stone]]:
		box(0, top+band[0], 0, width+band[2], band[1], depth+band[2], band[3])
	box(0, top+0.22, 0, width, 0.05, depth, metal)
	for side in 4:
		var bays = cols if side%2==0 else rows
		var span = width if side%2==0 else depth
		var reach = depth if side%2==0 else width
		var turn = Basis(Vector3.UP, side*PI/2)
		frame = Transform3D(turn, turn*Vector3(0, 0, reach*0.5))
		part("cap", Vector3(0, top+0.06, 0.29), Vector3(span+0.72, 0.16, 0.22), "snow")
		for s in [-1, 1]:
			var x = s*(span*0.5-0.19)
			box(x, (top+base)/2, 0.04, 0.21, top-base, 0.13, stone)
			if style in [0, 4]:
				box(x, start+count*1.125, 0.13, 0.091, count*HEIGHT, 0.1, metal)
			for k in count:
				box(x, start+0.36+k*HEIGHT, 0.1, 0.36, 0.24, 0.15, stone)
		for j in bays*3:
			box((j-(bays*3-1)*0.5)*0.55, top-0.56, 0.11, 0.16, 0.24, 0.21, TRIM)
		for k in count:
			var y = start+1.22+k*HEIGHT
			if k%3==0 and k>0 and style!=2:
				box(0, y-1.11, 0.05, span+0.21, 0.12, 0.18, stone)
			for j in bays:
				var x = (j-(bays-1)*0.5)*PITCH
				window(x, y, style, k==count-1)
				if style==2 and j>0:
					box(x-PITCH*0.5, y-0.08, 0.085, 0.19, HEIGHT+0.01, 0.22, TRIM)
					box(x-PITCH*0.5, y-0.08, 0.208, 0.059, HEIGHT+0.01, 0.03, metal)
				if style==3 and k%2==1 and j in [0, bays-1]:
					balcony(x, y-0.86, 1.41, k%4==1)
				if style==4 and j>=bays-2 and (k+j)%4==0:
					canopy(x, y+0.61, 1.34, metal)
			if style==1 and k%2==0:
				balcony(0, y-0.86, span-0.83, true)
		if side==0 and style in [0, 4]:
			escape((1.0 if style==0 else -1.0)*(bays/2.0-1)*PITCH, count)
		if style == IVY:
			ivy_wall(side, span, top)
		if ground:
			for j in bays:
				var x = (j-(bays-1)*0.5)*PITCH
				box(x, 1.33, 0.16, 1.41, 2.36, 0.21, TRIM)
				box(x, 1.31, 0.29, 1.21, 2.22, 0.09, metal)
				box(x, 1.54, 0.35, 1.05, 1.51, 0.04, "glass" if side==0 else INK)
				box(x, 1.28, 0.4, 0.06, 2.21, 0.052, TRIM)
				box(x, 1.9, 0.4, 1.16, 0.06, 0.06, TRIM)
			if side==0:
				if style in [1, 3, 4]:
					canopy(0, 2.49, span-0.6, CLAY if style!=1 else COPPER)
				else:
					box(0, 2.39, 0.85, 3.91, 0.22, 1.64, metal)
					box(0, 2.41, 1.69, 3.94, 0.068, 0.055, GOLD)
					for s in [-1, 1]:
						box(s*1.79, 1.19, 1.48, 0.14, 2.38, 0.14, metal)
						box(s*1.79, 0.22, 1.48, 0.26, 0.44, 0.26, TRIM)
						planter(s*2.98, 0.0, 0.84, 1.74)
		frame = Transform3D.IDENTITY
	return top+0.25

var minute_hands: Array[Node3D] = []
var hour_hands: Array[Node3D] = []


func clock_hand(parent, label, length, width, depth):
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = Vector3(0, 0, depth)
	parent.add_child(pivot)
	var needle := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(width, length, 0.043)
	needle.mesh = shape
	needle.material_override = material(INK)
	needle.position.y = length * 0.5
	pivot.add_child(needle)
	return pivot


func update_time(day_fraction: float, night: float) -> void:
	var clock_hours := 10.0 + 5.0 / 60.0 + day_fraction * 24.0
	panes.set_shader_parameter("night", night)
	for lamp in greenhouse_lamps:
		lamp.light_energy = 1.65 * night
	paint["658d92"].emission_energy_multiplier = 0.78 * night
	paint["81b4ae"].emission_energy_multiplier = 0.38 * night
	for hand in hour_hands:
		hand.rotation.z = -TAU * clock_hours / 12.0
	for hand in minute_hands:
		hand.rotation.z = -TAU * fmod(clock_hours, 1.0)


func clock_tower(y, parent):
	var x = -1.67
	box(x, y+1.62, 0.35, 3.54, 3.24, 3.65, BRICK[0])
	for dy in [0.2, 3.21]:
		box(x, y+dy, 0.35, 3.91, 0.22, 3.93, TRIM)
	for i in 4:
		var rot = Basis(Vector3.UP, i*PI/2)
		frame = Transform3D(rot, Vector3(x, y+1.72, 0.35)+rot*Vector3(0, 0, 1.84))
		for layer in [[2.52, INK], [2.32, GOLD], [2.14, "ffe4a0"]]:
			part("drum", Vector3(0, 0, (2.6-layer[0])*0.28), Vector3(layer[0], 0.13, layer[0]), layer[1], Basis(Vector3.RIGHT, PI/2))
		for j in 12:
			var a = j*PI/6
			part("box", Vector3(sin(a), cos(a), 0)*0.88+Vector3.BACK*0.22, Vector3(0.055, 0.17, 0.04), INK, Basis(Vector3.BACK, -a))
		var face := Node3D.new()
		face.transform = frame
		parent.add_child(face)
		hour_hands.append(clock_hand(face, "Hour"+str(i), 0.57, 0.115, 0.26))
		minute_hands.append(clock_hand(face, "Minute"+str(i), 0.80, 0.076, 0.31))
		part("drum", Vector3(0, 0, 0.35), Vector3(0.16, 0.064, 0.16), GOLD, Basis(Vector3.RIGHT, PI/2))
		frame = Transform3D.IDENTITY
	part("ball", Vector3(x, y+3.36, 0.35), Vector3(3.75, 3.72, 3.75), COPPER)
	for j in 8:
		var rot = Basis(Vector3.UP, j*PI/4)
		for k in 6:
			var a = k*PI/12
			var b = (k+1)*PI/12
			var center = Vector3(x, y+3.36, 0.35)
			beam(center+rot*Vector3(0, sin(a), cos(a))*1.88, center+rot*Vector3(0, sin(b), cos(b))*1.88, 0.075, "285459")
	part("cone", Vector3(x, y+5.73, 0.35), Vector3(0.44, 1.52, 0.44), GOLD)
	part("ball", Vector3(x, y+6.46, 0.35), Vector3.ONE*0.31, GOLD)

var greenhouse_lamps: Array[OmniLight3D] = []


func greenhouse(y, parent):
	for tint in ["658d92", "81b4ae"]:
		var glass = material(tint)
		glass.emission_enabled = true
		glass.emission = Color("ffba63" if tint == "658d92" else "ffbf77")
	for side in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, y+1.35, side*1.98)
		lamp.light_color = Color("ffbf70")
		lamp.omni_range = 3.5
		lamp.omni_attenuation = 0.72
		parent.add_child(lamp)
		greenhouse_lamps.append(lamp)
	box(0, y+0.91, 0, 4.92, 1.82, 3.26, "658d92")
	for s in [-1, 1]:
		box(0, y+0.81, s*1.65, 4.89, 0.065, 0.065, TRIM)
		for k in 5:
			part("ball", Vector3(s*1.98, y+0.57, k*0.49-0.98), Vector3(0.61, 1.03, 0.63), LEAF)
	for side in [-1, 1]:
		box(0, y+2.25, side*0.86, 5.24, 0.13, 2.02, "81b4ae", side*0.48)
		for j in 8:
			var x = -2.45+j*0.7
			box(x, y+0.9, side*1.66, 0.075, 1.85, 0.085, TRIM)
			box(x, y+2.33, side*0.86, 0.08, 0.12, 2.04, TRIM, side*0.48)
		box(0, y+1.8, side*1.68, 5.16, 0.13, 0.15, TRIM)
		planter(0, y, side*2.08, 4.97)
	box(0, y+2.84, 0, 5.37, 0.15, 0.14, COPPER)
	for s in [-1, 1]:
		part("ball", Vector3(s*2.55, y+3.01, 0), Vector3.ONE*0.26, GOLD)


func roof(style, y, parent):
	match style:
		IVY:
			solar_roof(y)
		0:
			clock_tower(y, parent)
			for k in 2:
				box(2.6, y+0.72+k*0.29, -1.7+k*1.16, 0.81, 1.44+k*0.58, 0.82, BRICK[0])
				box(2.6, y+1.45+k*0.58, -1.7+k*1.16, 1.01, 0.18, 1.02, TRIM)
				box(2.6, y+1.65+k*0.58, -1.7+k*1.16, 0.65, 0.23, 0.67, INK)
		1:
			greenhouse(y, parent)
		2:
			for i in 3:
				box(0, y+0.42+i*0.8, 0, 4.25-i*1.16, 0.86, 3.77-i*0.98, STONE[2])
				box(0, y+0.85+i*0.8, 0, 4.43-i*1.16, 0.13, 3.92-i*0.98, COPPER)
			part("cone", Vector3(0, y+4.19, 0), Vector3(1.0, 4.2, 1.0), COPPER)
			box(0, y+6.61, 0, 0.084, 1.98, 0.084, GOLD)
			part("ball", Vector3(0, y+7.61, 0), Vector3.ONE*0.31, GOLD)
		3:
			var roof_basis = Basis(Vector3.UP, PI/4).scaled(Vector3(7.86, 2.86, 6.12))
			part("slope", Vector3(0, y+1.38, 0), Vector3.ONE, METAL[3], roof_basis)
			box(0, y+2.86, 0, 5.12, 0.16, 4.05, COPPER)
			for s in [-1, 1]:
				for i in 3:
					frame = Transform3D(Basis(Vector3.UP, 0 if s==1 else PI), Vector3((i-1)*2.02, y+1.04, s*3.09))
					box(0, 0, -0.52, 1.37, 1.79, 1.24, BRICK[3])
					box(0, 0.94, -0.44, 1.58, 0.13, 1.32, COPPER)
					window(0, 0, 3, true)
				frame = Transform3D.IDENTITY
				box(s*2.0, y+3.37, -0.63, 0.71, 1.27, 0.94, CLAY)
				box(s*2.0, y+4.02, -0.63, 0.91, 0.21, 1.1, TRIM)
				for k in [-1, 1]:
					box(s*2.0, y+4.32, -0.63+k*0.23, 0.28, 0.42, 0.29, INK)
		4:
			var tank = preload("res://game/models/water_tower.glb").instantiate()
			parent.add_child(tank)
			tank.position = Vector3(2.46, y, 0.26)
			tank.scale = Vector3.ONE*1.14
			box(-2.31, y+1.12, -0.27, 3.21, 2.24, 3.41, BRICK[4])
			box(-2.31, y+2.32, -0.27, 3.52, 0.19, 3.73, TRIM)
			box(-2.31, y+0.99, 1.49, 1.15, 1.98, 0.13, COPPER)
			box(-2.31, y+1.57, 1.59, 0.83, 0.56, 0.07, INK)
			box(-1.92, y+0.94, 1.61, 0.09, 0.24, 0.09, GOLD)
			for k in 5:
				box(-2.31, y+1.35+k*0.11, 1.64, 0.77, 0.052, 0.085, COPPER)
			box(-2.66, y+3.63, 0, 0.085, 2.84, 0.085, INK)
			for k in 4:
				box(-2.66, y+4.88-k*0.36, 0, 1.36+k*0.43, 0.055, 0.065, INK)


func place(style: int, at: Vector3, yaw: float, height_scale: float, footprint := 1.0) -> void:
	var house = Node3D.new()
	add_child(house)
	house.position = at
	house.rotation_degrees.y = yaw
	house.scale = Vector3(footprint, height_scale, footprint)
	house.name = ["Clock", "Gardens", "Spire", "Mansard", "Reservoir", "Ivy"][style]
	var cols = WIDTHS[style]
	var count = FLOORS[style]
	var rows = 4 if style in [0, 2, 4] else 3
	var top
	if style in [1, 2]:
		top = tier(style, cols, rows, 0.0, count-3, true)
		for s in [-1, 1]:
			planter(s*(cols-1)*PITCH/2, top, 0, 1.34)
		top = tier(style, cols-2, rows, top, 3, false)
	else:
		top = tier(style, cols, rows, 0.0, count, true)
	roof(style, top, house)
	assemble(house)
