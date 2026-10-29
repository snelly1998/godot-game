class_name StreetSet
extends Node3D
## Story mode, chapter 1: a back street at night. Shop fronts and flats
## along the back, a parked car at the curb, streetlamps (one flickers), a
## brick wall closing off the left end and a chain-link fence on the right.
## Only for looks: the walls the wrestlers bump into are main.gd's `walls`.
## arena.gd adds one of these instead of the ring.

const ASPHALT := Color(0.13, 0.13, 0.15)
const BRICK := Color(0.36, 0.19, 0.16)
const LAMP_COLOR := Color(1.0, 0.72, 0.42)

var _flicker: OmniLight3D
var _flicker_bulb: StandardMaterial3D
var _flicker_time: float = 0.0


## `floor_top`: the 3D height of the street. `inner`: the walls, in meters
## (x from the arena's left edge, y is depth).
func build(floor_top: float, inner: Rect2, x_offset: float) -> void:
	var x0 := inner.position.x - x_offset
	var x1 := inner.end.x - x_offset
	var back := inner.position.y
	var mid_x := (x0 + x1) / 2.0
	var width := x1 - x0
	# The road, with a dashed center line, and the sidewalk along the back.
	box(Vector3(width + 6.0, 0.2, 14.0), Vector3(mid_x, floor_top - 0.1, 2.0), ASPHALT)
	var x := x0 + 0.4
	while x < x1 - 0.5:
		box(Vector3(0.7, 0.01, 0.1), Vector3(x + 0.35, floor_top + 0.004, back + 3.4), Color(0.75, 0.62, 0.2))
		x += 1.4
	var curb := back - 0.75
	box(Vector3(width + 6.0, 0.12, 2.6), Vector3(mid_x, floor_top + 0.06, curb - 1.3), Color(0.32, 0.32, 0.34))
	box(Vector3(width + 6.0, 0.13, 0.12), Vector3(mid_x, floor_top + 0.065, curb), Color(0.45, 0.45, 0.46))
	for i in 12:  # Paving slabs.
		box(Vector3(0.02, 0.005, 2.6), Vector3(x0 - 3.0 + i * 1.5, floor_top + 0.123, curb - 1.3), Color(0.24, 0.24, 0.26))
	# Puddles that catch the light.
	for p in [[Vector3(mid_x - 2.6, 0, back + 1.6), 1.1], [Vector3(mid_x + 1.8, 0, back + 4.2), 0.8], [Vector3(mid_x + 4.4, 0, back + 1.0), 0.6]]:
		var puddle := box(Vector3(p[1], 0.005, p[1] * 0.5), p[0] + Vector3(0, floor_top + 0.006, 0), Color(0.08, 0.09, 0.12))
		var m := puddle.mesh.material as StandardMaterial3D
		m.roughness = 0.05
		m.metallic = 0.6
	_build_buildings(floor_top, x0, x1, curb - 2.6)
	_build_car(Vector3(mid_x + 1.9, floor_top, back - 0.35))
	# Brick wall across the left end (it's a dead end), chain-link fence on the right.
	box(Vector3(0.35, 3.6, 12.0), Vector3(x0 - 0.18, floor_top + 1.8, back + 4.0), BRICK.darkened(0.25))
	for i in 10:
		box(Vector3(0.01, 0.02, 12.0), Vector3(x0 + 0.0, floor_top + 0.3 + i * 0.33, back + 4.0), BRICK.darkened(0.5))
	var tag := label("NO WAY OUT", 80, Color(0.9, 0.3, 0.6), Vector3(x0 + 0.02, floor_top + 1.6, back + 2.2))
	tag.rotation.y = PI / 2.0
	_build_fence(floor_top, x1 + 0.1, back - 1.0, back + 9.0)
	# Streetlamps on the curb. The one on the right flickers.
	for lamp_x in [mid_x - 3.6, mid_x + 3.4]:
		_build_lamp(Vector3(lamp_x, floor_top, curb - 0.3), lamp_x > mid_x)
	# Trash bags and a fire hydrant on the sidewalk.
	for b in [[mid_x - 5.1, 0.35], [mid_x - 4.7, 0.28], [mid_x + 4.9, 0.3]]:
		var bag := sphere(b[1], Vector3(b[0], floor_top + 0.12 + b[1] * 0.8, curb - 0.6), Color(0.06, 0.06, 0.07))
		(bag.mesh.material as StandardMaterial3D).roughness = 0.3
	cylinder(0.1, 0.55, Vector3(mid_x - 1.2, floor_top + 0.4, curb - 0.35), Color(0.7, 0.15, 0.12))
	cylinder(0.13, 0.08, Vector3(mid_x - 1.2, floor_top + 0.7, curb - 0.35), Color(0.7, 0.15, 0.12))


func _process(delta: float) -> void:
	if _flicker == null:
		return
	# Mostly on, every so often a stutter.
	_flicker_time -= delta
	if _flicker_time <= 0.0:
		_flicker_time = randf_range(0.04, 0.12) if randf() < 0.35 else randf_range(1.0, 3.5)
		var on := randf() > 0.4
		_flicker.light_energy = 2.4 if on else 0.3
		_flicker_bulb.emission_energy_multiplier = 2.0 if on else 0.2


func _build_buildings(floor_top: float, x0: float, x1: float, front_z: float) -> void:
	# [left edge, width, height, wall color, shop sign, sign color]
	var blocks := [
		[x0 - 3.0, 4.2, 6.5, BRICK, "PAWN", Color(1.0, 0.3, 0.7)],
		[x0 + 1.2, 3.2, 8.0, Color(0.28, 0.27, 0.3), "", Color.WHITE],
		[x0 + 4.4, 1.6, 4.5, Color(0.05, 0.05, 0.06), "", Color.WHITE],   # The alley (thugs hang out here).
		[x0 + 6.0, 3.8, 5.5, Color(0.4, 0.3, 0.22), "24H LIQUOR", Color(0.3, 1.0, 0.5)],
		[x0 + 9.8, 5.0, 7.0, BRICK.darkened(0.15), "LAUNDRY", Color(0.4, 0.7, 1.0)],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11  # The same lit windows every time.
	for b in blocks:
		var left: float = b[0]
		var w: float = b[1]
		var h: float = b[2]
		var cx := left + w / 2.0
		var alley: bool = b[3] == Color(0.05, 0.05, 0.06)
		var depth := 3.0 if alley else 1.0
		box(Vector3(w, h, depth), Vector3(cx, floor_top + h / 2.0, front_z - depth / 2.0 - (1.5 if alley else 0.0)), b[3])
		if alley:
			continue
		# Windows: a grid, some of them lit.
		var rows := int((h - 2.6) / 1.1)
		var cols := int(w / 1.0)
		for r in rows:
			for c in cols:
				var lit := rng.randf() < 0.3
				var col := Color(1.0, 0.8, 0.5) if lit else Color(0.07, 0.08, 0.12)
				var win := box(Vector3(0.5, 0.7, 0.04), Vector3(left + 0.5 + c * (w - 0.4) / cols + 0.2, floor_top + 3.0 + r * 1.1, front_z + 0.02), col)
				if lit:
					glow(win, col, 0.8)
		# The shop at street level: a shutter and a neon sign.
		box(Vector3(w * 0.7, 2.1, 0.05), Vector3(cx, floor_top + 1.05, front_z + 0.03), Color(0.32, 0.33, 0.36))
		for i in 8:
			box(Vector3(w * 0.7, 0.02, 0.06), Vector3(cx, floor_top + 0.2 + i * 0.25, front_z + 0.04), Color(0.2, 0.2, 0.22))
		if b[4] != "":
			var sign := label(b[4], 64, b[5], Vector3(cx, floor_top + 2.45, front_z + 0.08))
			sign.outline_modulate = b[5].darkened(0.6)
			var light := OmniLight3D.new()
			light.position = Vector3(cx, floor_top + 2.4, front_z + 0.6)
			light.light_color = b[5]
			light.light_energy = 0.9
			light.omni_range = 3.5
			add_child(light)
	# A fire escape zig-zagging up the tall grey block.
	var fe_x: float = x0 + 2.8
	for i in 3:
		var y := floor_top + 3.2 + i * 1.6
		box(Vector3(1.8, 0.05, 0.6), Vector3(fe_x, y, front_z + 0.3), Color(0.15, 0.15, 0.17))
		box(Vector3(1.8, 0.04, 0.03), Vector3(fe_x, y + 0.5, front_z + 0.58), Color(0.15, 0.15, 0.17))
		var stairs := box(Vector3(1.7, 0.04, 0.3), Vector3(fe_x, y + 0.8, front_z + 0.3), Color(0.15, 0.15, 0.17))
		stairs.rotation.z = 0.75 if i % 2 == 0 else -0.75


func _build_car(at: Vector3) -> void:
	var paint := Color(0.2, 0.32, 0.45)
	box(Vector3(3.4, 0.55, 1.5), at + Vector3(0, 0.55, 0), paint)
	box(Vector3(1.9, 0.5, 1.4), at + Vector3(-0.2, 1.07, 0), paint.darkened(0.1))
	var glass := box(Vector3(1.75, 0.38, 1.42), at + Vector3(-0.2, 1.08, 0), Color(0.1, 0.13, 0.18))
	(glass.mesh.material as StandardMaterial3D).metallic = 0.5
	(glass.mesh.material as StandardMaterial3D).roughness = 0.1
	for x in [-1.1, 1.1]:
		for z in [-0.72, 0.72]:
			var wheel := cylinder(0.3, 0.22, at + Vector3(x, 0.3, z), Color(0.05, 0.05, 0.05))
			wheel.rotation.x = PI / 2.0
	var head := box(Vector3(0.05, 0.12, 0.3), at + Vector3(1.71, 0.65, 0.45), Color(0.9, 0.9, 0.8))
	glow(head, Color(0.6, 0.6, 0.5), 0.4)
	var tail := box(Vector3(0.05, 0.12, 0.3), at + Vector3(-1.71, 0.65, 0.45), Color(0.8, 0.1, 0.1))
	glow(tail, Color(0.6, 0.05, 0.05), 0.6)


func _build_fence(floor_top: float, x: float, z0: float, z1: float) -> void:
	var h := 3.0
	var quad := QuadMesh.new()
	quad.size = Vector2(z1 - z0, h)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _chain_link_texture()
	m.albedo_color = Color(0.6, 0.62, 0.66, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3((z1 - z0) / 0.25, h / 0.25, 1)
	m.metallic = 0.5
	quad.material = m
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = Vector3(x, floor_top + h / 2.0, (z0 + z1) / 2.0)
	node.rotation.y = PI / 2.0
	add_child(node)
	var z := z0
	while z <= z1 + 0.01:
		cylinder(0.04, h + 0.1, Vector3(x, floor_top + h / 2.0, z), Color(0.45, 0.47, 0.5))
		z += 2.0
	var rail := cylinder(0.03, z1 - z0, Vector3(x, floor_top + h, (z0 + z1) / 2.0), Color(0.45, 0.47, 0.5))
	rail.rotation.x = PI / 2.0


func _build_lamp(at: Vector3, flickers: bool) -> void:
	var pole := Color(0.2, 0.22, 0.24)
	cylinder(0.06, 4.2, at + Vector3(0, 2.1, 0), pole)
	var arm := box(Vector3(0.06, 0.06, 1.1), at + Vector3(0, 4.15, 0.5), pole)
	arm.rotation.x = -0.15
	var head := box(Vector3(0.36, 0.1, 0.5), at + Vector3(0, 4.1, 1.0), Color(0.15, 0.15, 0.16))
	var bulb := box(Vector3(0.28, 0.04, 0.4), at + Vector3(0, 4.04, 1.0), LAMP_COLOR)
	glow(bulb, LAMP_COLOR, 2.0)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 3.7, 1.4)
	light.light_color = LAMP_COLOR
	light.light_energy = 2.4
	light.omni_range = 7.5
	light.omni_attenuation = 0.8
	light.shadow_enabled = true
	add_child(light)
	if flickers:
		_flicker = light
		_flicker_bulb = bulb.mesh.material as StandardMaterial3D
	head.name = "LampHead"


## What the gameplay props look like on the street (arena.gd's _build_prop
## asks for these kinds): a dumpster you can climb on.
static func build_prop(kind: String, top: Vector3, size: Vector3, whole: Node3D) -> bool:
	if kind == "desk":
		# Bigsby's desk (story mode): dark wood, a green-shaded lamp, papers.
		var wood := Color(0.3, 0.18, 0.1)
		_add_box(whole, Vector3(size.x, 0.08, size.z), top + Vector3(0, -0.04, 0), wood)
		_add_box(whole, Vector3(size.x - 0.1, size.y - 0.08, size.z - 0.1), top + Vector3(0, -size.y / 2.0 - 0.04, 0), wood.darkened(0.2))
		_add_box(whole, Vector3(0.3, 0.02, 0.2), top + Vector3(-0.3, 0.01, 0.1), Color(0.9, 0.9, 0.85))
		_add_box(whole, Vector3(0.25, 0.15, 0.25), top + Vector3(0.4, 0.3, -0.1), Color(0.2, 0.45, 0.25))
		_add_box(whole, Vector3(0.04, 0.25, 0.04), top + Vector3(0.4, 0.12, -0.1), Color(0.8, 0.7, 0.3))
		return true
	if kind == "car":
		# A prop car on the movie set: a body and a roof to stand on.
		var paint := Color(0.75, 0.1, 0.1)
		_add_box(whole, Vector3(size.x, size.y * 0.55, size.z), top + Vector3(0, -size.y * 0.72, 0), paint)
		_add_box(whole, Vector3(size.x * 0.55, size.y * 0.45, size.z * 0.95), top + Vector3(0, -size.y * 0.22, 0), paint.darkened(0.15))
		_add_box(whole, Vector3(size.x * 0.5, size.y * 0.32, size.z * 0.97), top + Vector3(0, -size.y * 0.22, 0), Color(0.1, 0.13, 0.18))
		for x in [-size.x * 0.32, size.x * 0.32]:
			_add_box(whole, Vector3(0.55, 0.55, size.z + 0.05), top + Vector3(x, -size.y + 0.27, 0), Color(0.05, 0.05, 0.05))
		return true
	if kind != "dumpster":
		return false
	var green := Color(0.16, 0.32, 0.2)
	_add_box(whole, Vector3(size.x, size.y - 0.06, size.z), top + Vector3(0, -size.y / 2.0 - 0.03, 0), green)
	_add_box(whole, Vector3(size.x + 0.06, 0.08, size.z + 0.06), top + Vector3(0, -0.04, 0), green.darkened(0.4))  # The lid.
	for x in [-size.x / 2.0 + 0.15, size.x / 2.0 - 0.15]:
		_add_box(whole, Vector3(0.08, size.y * 0.8, size.z + 0.04), top + Vector3(x, -size.y / 2.0, 0), green.darkened(0.25))
	var stencil := Label3D.new()
	stencil.text = "CITY WASTE"
	stencil.font_size = 40
	stencil.pixel_size = 0.004
	stencil.modulate = Color(0.85, 0.85, 0.75)
	stencil.position = top + Vector3(0, -size.y / 2.0, size.z / 2.0 + 0.02)
	whole.add_child(stencil)
	for x in [-size.x / 2.0 + 0.12, size.x / 2.0 - 0.12]:
		_add_box(whole, Vector3(0.1, 0.1, 0.1), top + Vector3(x, -size.y + 0.05, size.z / 2.0 - 0.1), Color(0.05, 0.05, 0.05))
	return true


# --- Building blocks ---

static func _add_box(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return _add_box(self, size, pos, color)


func cylinder(radius: float, length: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)
	return node


func sphere(radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.6
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)
	return node


func label(text: String, font_size: int, color: Color, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.006
	l.outline_size = 12
	l.modulate = color
	l.position = pos
	add_child(l)
	return l


func glow(node: MeshInstance3D, color: Color, energy: float) -> void:
	var m := node.mesh.material as StandardMaterial3D
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy


## A diamond chain-link pattern that tiles (wire on clear).
func _chain_link_texture() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in size:
		for t in 2:
			img.set_pixel(i, (i + t) % size, Color(1, 1, 1, 1))
			img.set_pixel(i, (size - 1 - i + t) % size, Color(1, 1, 1, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
