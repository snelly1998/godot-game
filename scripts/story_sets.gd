class_name StorySets
extends RefCounted
## The 3D set pieces the story's cut-scenes need that a match doesn't: a
## hospital room (built well away from the ring, and the camera cuts to it),
## a coffin with a lid that opens, and turnbuckle flames.

## Where the hospital room is built: far off to the side of the arena, on
## the same floor height as ringside.
const HOSPITAL := Vector3(40.0, -1.5, 0.0)


static func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color, glow)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


static func label(parent: Node, text: String, pos: Vector3, color: Color, font_size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.modulate = color
	l.font_size = font_size
	l.pixel_size = 0.004
	l.outline_size = 0
	l.shaded = false
	parent.add_child(l)
	return l


## A hospital room: floor, walls, a window, a bed, a heart monitor and a TV
## up in the corner. Returns the parts the scene animates:
## {"root", "bed_top" (where someone lying in the bed goes), "monitor"
## (Label3D), "tv" (the screen), "door" (where people walk in from)}.
static func hospital(parent: Node) -> Dictionary:
	var root := Node3D.new()
	root.name = "Hospital"
	root.position = HOSPITAL
	parent.add_child(root)
	box(root, Vector3(9.0, 0.1, 6.0), Vector3(0, -0.05, 0), Color(0.62, 0.68, 0.64))          # Lino floor.
	box(root, Vector3(9.0, 4.0, 0.2), Vector3(0, 2.0, -2.4), Color(0.72, 0.8, 0.76))          # Back wall.
	box(root, Vector3(0.2, 4.0, 6.0), Vector3(-4.5, 2.0, 0), Color(0.68, 0.76, 0.72))         # Left wall.
	box(root, Vector3(9.0, 0.5, 0.22), Vector3(0, 0.25, -2.29), Color(0.4, 0.5, 0.48))        # Skirting.
	# A window at night, with the blinds half down.
	box(root, Vector3(1.8, 1.3, 0.05), Vector3(-1.6, 2.2, -2.28), Color(0.06, 0.1, 0.22), 0.6)
	for i in 5:
		box(root, Vector3(1.8, 0.06, 0.06), Vector3(-1.6, 2.8 - i * 0.12, -2.25), Color(0.85, 0.85, 0.8))
	box(root, Vector3(1.95, 0.08, 0.1), Vector3(-1.6, 1.52, -2.24), Color(0.9, 0.9, 0.88))
	# The door, over on the right.
	box(root, Vector3(1.1, 2.3, 0.08), Vector3(3.3, 1.15, -2.27), Color(0.55, 0.42, 0.3))
	box(root, Vector3(0.08, 0.08, 0.08), Vector3(2.9, 1.1, -2.2), Color(0.85, 0.8, 0.6))
	# The bed: head on the left.
	box(root, Vector3(2.2, 0.55, 1.0), Vector3(-1.0, 0.35, -0.9), Color(0.75, 0.77, 0.8))     # Frame.
	box(root, Vector3(2.1, 0.18, 0.95), Vector3(-1.0, 0.71, -0.9), Color(0.95, 0.96, 0.98))   # Mattress.
	box(root, Vector3(0.45, 0.14, 0.7), Vector3(-1.85, 0.87, -0.9), Color(1, 1, 1))           # Pillow.
	box(root, Vector3(0.08, 1.0, 1.0), Vector3(-2.12, 0.6, -0.9), Color(0.6, 0.62, 0.68))     # Headboard.
	box(root, Vector3(1.2, 0.2, 0.96), Vector3(-0.45, 0.83, -0.9), Color(0.55, 0.7, 0.85))    # Blanket.
	# The heart monitor on its stand.
	box(root, Vector3(0.06, 1.5, 0.06), Vector3(-2.7, 0.75, -1.4), Color(0.6, 0.6, 0.65))
	box(root, Vector3(0.7, 0.5, 0.3), Vector3(-2.7, 1.7, -1.4), Color(0.2, 0.22, 0.25))
	box(root, Vector3(0.6, 0.38, 0.02), Vector3(-2.7, 1.7, -1.24), Color(0.02, 0.08, 0.04), 0.5)
	var monitor := label(root, "♥ 72", Vector3(-2.7, 1.7, -1.22), Color(0.3, 1.0, 0.4), 40)
	# A balloon tied to the bed.
	var balloon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.25
	ball.height = 0.6
	ball.material = _material(Color(0.9, 0.2, 0.3))
	balloon.mesh = ball
	balloon.position = Vector3(0.2, 2.0, -1.35)
	root.add_child(balloon)
	box(root, Vector3(0.01, 1.1, 0.01), Vector3(0.15, 1.25, -1.35), Color(0.9, 0.9, 0.9))
	label(root, "SORRY YOU\nGOT SHOT", Vector3(0.2, 2.0, -1.09), Color(1, 1, 1), 24)
	# The TV, up in the corner on a bracket.
	box(root, Vector3(0.1, 0.5, 0.1), Vector3(2.3, 3.3, -2.2), Color(0.3, 0.3, 0.32))
	box(root, Vector3(1.5, 0.9, 0.18), Vector3(2.3, 2.8, -2.05), Color(0.08, 0.08, 0.09))
	var tv := box(root, Vector3(1.36, 0.78, 0.02), Vector3(2.3, 2.8, -1.95), Color(0.35, 0.45, 0.7), 1.2)
	# Hospital lighting: one cold tube overhead.
	box(root, Vector3(1.6, 0.06, 0.4), Vector3(0, 3.6, -0.6), Color(0.95, 1.0, 1.0), 2.0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.85, 0.95, 1.0)
	light.light_energy = 2.2
	light.omni_range = 9.0
	light.position = Vector3(0, 3.3, 0.6)
	root.add_child(light)
	var glow := OmniLight3D.new()  # The TV's flicker.
	glow.light_color = Color(0.5, 0.6, 1.0)
	glow.light_energy = 0.8
	glow.omni_range = 3.0
	glow.position = Vector3(2.3, 2.6, -1.4)
	root.add_child(glow)
	return {"root": root, "bed_top": HOSPITAL + Vector3(-1.05, 0.8, -0.75), "monitor": monitor,
			"tv": tv, "tv_light": glow, "door": HOSPITAL + Vector3(3.3, 0.0, -1.5)}


## A black coffin with silver trim, lying lengthwise. Returns the coffin; its
## "Lid" child swings open on a hinge along the back edge (rotation.x
## negative = open).
static func coffin(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Coffin"
	root.position = pos
	parent.add_child(root)
	var wood := Color(0.08, 0.07, 0.08)
	var trim := Color(0.75, 0.75, 0.8)
	box(root, Vector3(2.1, 0.06, 0.8), Vector3(0, 0.03, 0), wood)            # Bottom.
	box(root, Vector3(2.1, 0.55, 0.06), Vector3(0, 0.3, 0.37), wood)          # Front side.
	box(root, Vector3(2.1, 0.55, 0.06), Vector3(0, 0.3, -0.37), wood)         # Back side.
	box(root, Vector3(0.06, 0.55, 0.8), Vector3(-1.02, 0.3, 0), wood)         # Ends.
	box(root, Vector3(0.06, 0.55, 0.8), Vector3(1.02, 0.3, 0), wood)
	box(root, Vector3(1.98, 0.04, 0.68), Vector3(0, 0.08, 0), Color(0.55, 0.05, 0.08))  # Red satin lining.
	box(root, Vector3(2.14, 0.04, 0.07), Vector3(0, 0.45, 0.39), trim)
	var hinge := Node3D.new()
	hinge.name = "Lid"
	hinge.position = Vector3(0, 0.58, -0.4)
	root.add_child(hinge)
	box(hinge, Vector3(2.16, 0.08, 0.84), Vector3(0, 0.0, 0.42), Color(0.1, 0.09, 0.1))
	box(hinge, Vector3(0.12, 0.02, 0.5), Vector3(-0.3, 0.05, 0.42), trim)  # A cross on the lid.
	box(hinge, Vector3(0.36, 0.02, 0.12), Vector3(-0.3, 0.05, 0.36), trim)
	return root


## A jet of fire shooting up off a turnbuckle (off until `fire.emitting`).
static func flame(parent: Node, pos: Vector3) -> CPUParticles3D:
	var fire := CPUParticles3D.new()
	fire.position = pos
	fire.emitting = false
	fire.amount = 70
	fire.lifetime = 0.7
	fire.local_coords = false
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.initial_velocity_min = 3.5
	fire.initial_velocity_max = 5.5
	fire.gravity = Vector3(0, 1.5, 0)
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	fire.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.6))
	ramp.set_color(1, Color(0.8, 0.1, 0.0, 0.0))
	ramp.add_point(0.4, Color(1.0, 0.5, 0.1))
	fire.color_ramp = ramp
	var puff := QuadMesh.new()
	puff.size = Vector2(0.35, 0.35)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.material = m
	fire.mesh = puff
	var light := OmniLight3D.new()
	light.name = "Glow"
	light.light_color = Color(1.0, 0.5, 0.15)
	light.light_energy = 0.0
	light.omni_range = 5.0
	light.position = Vector3(0, 1.0, 0)
	fire.add_child(light)
	parent.add_child(fire)
	return fire


## Where the other side rooms go: well away from the ring and from each
## other, at ringside floor height.
const OFFICE := Vector3(60.0, -1.5, 0.0)
const LOCKER_ROOM := Vector3(80.0, -1.5, 0.0)
const PARKING_LOT := Vector3(100.0, -1.5, 0.0)
const PROMO_RING := Vector3(120.0, -1.5, 0.0)


static func _room_light(root: Node3D, pos: Vector3, color: Color, energy: float, reach := 9.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	root.add_child(light)
	return light


## Mr. Bigsby's office: a big desk, a leather chair, his name on the wall,
## the city at night through the window. {"root", "desk" (top middle),
## "chair" (where he sits), "door"}.
static func office(parent: Node) -> Dictionary:
	var existing := parent.get_node_or_null("Office") as Node3D
	var root := existing if existing else Node3D.new()
	if existing == null:
		root.name = "Office"
		root.position = OFFICE
		parent.add_child(root)
		box(root, Vector3(9.0, 0.1, 6.0), Vector3(0, -0.05, 0), Color(0.35, 0.12, 0.12))          # Red carpet.
		box(root, Vector3(9.0, 4.0, 0.2), Vector3(0, 2.0, -2.4), Color(0.42, 0.33, 0.24))         # Wood panels.
		for x in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			box(root, Vector3(0.05, 4.0, 0.22), Vector3(x, 2.0, -2.38), Color(0.3, 0.22, 0.15))
		box(root, Vector3(2.6, 1.6, 0.05), Vector3(-2.6, 2.3, -2.28), Color(0.05, 0.08, 0.2), 0.5)  # The window...
		for i in 9:  # ...and the city lights in it.
			box(root, Vector3(0.12, 0.08 + (i % 3) * 0.2, 0.02), Vector3(-3.6 + i * 0.25, 1.65 + (i % 3) * 0.1, -2.25),
					Color(1.0, 0.85, 0.5), 1.5)
		label(root, "BIGSBY", Vector3(1.6, 3.1, -2.27), Color(0.95, 0.8, 0.35), 110)
		box(root, Vector3(2.6, 0.12, 1.1), Vector3(0.2, 0.85, -1.2), Color(0.3, 0.18, 0.1))       # The desk.
		box(root, Vector3(2.5, 0.8, 1.0), Vector3(0.2, 0.4, -1.2), Color(0.25, 0.15, 0.08))
		box(root, Vector3(0.3, 0.06, 0.2), Vector3(-0.5, 0.94, -1.0), Color(0.9, 0.9, 0.85))      # Papers.
		box(root, Vector3(0.1, 0.4, 0.1), Vector3(1.1, 1.1, -1.4), Color(0.8, 0.7, 0.3))          # Lamp.
		box(root, Vector3(0.35, 0.2, 0.35), Vector3(1.1, 1.35, -1.4), Color(0.2, 0.4, 0.25), 0.5)
		box(root, Vector3(0.8, 1.4, 0.6), Vector3(0.2, 0.7, -2.0), Color(0.12, 0.08, 0.07))       # His chair.
		box(root, Vector3(1.2, 2.3, 0.08), Vector3(3.5, 1.15, -2.27), Color(0.25, 0.16, 0.1))     # The door.
		# A shelf of trophies.
		box(root, Vector3(1.6, 0.06, 0.3), Vector3(-2.6, 1.0, -2.2), Color(0.3, 0.2, 0.12))
		for i in 4:
			box(root, Vector3(0.15, 0.3, 0.15), Vector3(-3.2 + i * 0.4, 1.18, -2.2), Color(0.9, 0.75, 0.25), 0.3)
		_room_light(root, Vector3(0, 3.3, 0.6), Color(1.0, 0.85, 0.65), 2.0)
		_room_light(root, Vector3(1.1, 1.6, -1.0), Color(0.6, 1.0, 0.7), 0.6, 3.0)
	return {"root": root, "desk": OFFICE + Vector3(0.2, 0.0, -0.4), "chair": OFFICE + Vector3(0.2, 0.0, -1.6),
			"door": OFFICE + Vector3(3.5, 0.0, -1.5)}


## The locker room: a row of lockers, a bench, a tiled floor and a door.
## {"root", "bench", "door"}.
static func locker_room(parent: Node) -> Dictionary:
	var root := Node3D.new()
	root.name = "LockerRoom"
	root.position = LOCKER_ROOM
	parent.add_child(root)
	box(root, Vector3(10.0, 0.1, 6.0), Vector3(0, -0.05, 0), Color(0.5, 0.52, 0.5))              # Tiles...
	for x in range(-5, 6):
		box(root, Vector3(0.02, 0.005, 6.0), Vector3(x, 0.003, 0), Color(0.35, 0.37, 0.36))
	box(root, Vector3(10.0, 4.0, 0.2), Vector3(0, 2.0, -2.4), Color(0.55, 0.6, 0.62))           # Back wall.
	for i in 12:  # The lockers, dented and dull green.
		var x := -4.4 + i * 0.6
		box(root, Vector3(0.56, 2.0, 0.5), Vector3(x, 1.0, -2.05), Color(0.25, 0.4, 0.33).darkened(0.1 * (i % 2)))
		for y in [1.6, 1.68, 1.76]:
			box(root, Vector3(0.36, 0.03, 0.02), Vector3(x, y, -1.79), Color(0.12, 0.18, 0.15))  # Vents.
		box(root, Vector3(0.04, 0.12, 0.03), Vector3(x + 0.2, 1.0, -1.79), Color(0.7, 0.7, 0.72))
	box(root, Vector3(3.0, 0.08, 0.5), Vector3(-0.5, 0.45, -0.9), Color(0.55, 0.38, 0.2))      # The bench.
	for x in [-1.8, 0.8]:
		box(root, Vector3(0.08, 0.45, 0.4), Vector3(x, 0.22, -0.9), Color(0.4, 0.4, 0.42))
	box(root, Vector3(0.5, 0.3, 0.25), Vector3(-1.4, 0.64, -0.9), Color(0.15, 0.15, 0.4))      # A gym bag.
	box(root, Vector3(1.2, 2.3, 0.08), Vector3(4.2, 1.15, -2.27), Color(0.4, 0.42, 0.45))       # The door.
	label(root, "LOCKER ROOM", Vector3(4.2, 2.5, -2.25), Color(1.0, 0.95, 0.8), 40)
	box(root, Vector3(1.6, 0.06, 0.3), Vector3(0, 3.6, -0.5), Color(0.95, 1.0, 1.0), 2.0)
	_room_light(root, Vector3(0, 3.3, 0.6), Color(0.85, 0.95, 1.0), 2.2)
	return {"root": root, "bench": LOCKER_ROOM + Vector3(-0.5, 0.0, -0.4), "door": LOCKER_ROOM + Vector3(4.2, 0.0, -1.5)}


## The arena's parking lot at night: painted bays, parked cars, a lamp, and
## the arena's back wall with the loading door. {"root", "car" (the front
## of the near car), "door"}.
static func parking_lot(parent: Node) -> Dictionary:
	var root := Node3D.new()
	root.name = "ParkingLot"
	root.position = PARKING_LOT
	parent.add_child(root)
	box(root, Vector3(14.0, 0.1, 9.0), Vector3(0, -0.05, 0), Color(0.14, 0.14, 0.16))           # Asphalt.
	for x in range(-6, 7, 2):
		box(root, Vector3(0.08, 0.01, 2.6), Vector3(x, 0.006, -1.2), Color(0.85, 0.85, 0.8))      # Bay lines.
	box(root, Vector3(14.0, 5.0, 0.3), Vector3(0, 2.5, -3.2), Color(0.32, 0.3, 0.33))            # The arena wall.
	box(root, Vector3(2.4, 2.6, 0.08), Vector3(3.5, 1.3, -3.03), Color(0.45, 0.45, 0.48))       # Loading door.
	label(root, "ARENA - STAFF ONLY", Vector3(3.5, 2.9, -3.0), Color(1.0, 0.85, 0.3), 44)
	var paints := [Color(0.55, 0.1, 0.12), Color(0.2, 0.32, 0.45), Color(0.7, 0.7, 0.72)]
	for i in 3:
		car(root, Vector3(-5.0 + i * 4.0, 0.0, -1.3), paints[i])
	box(root, Vector3(0.12, 4.0, 0.12), Vector3(-1.0, 2.0, 1.8), Color(0.3, 0.3, 0.32))          # The lamp post.
	box(root, Vector3(0.7, 0.12, 0.3), Vector3(-1.0, 4.0, 1.8), Color(1.0, 0.85, 0.6), 2.0)
	_room_light(root, Vector3(-1.0, 3.7, 1.6), Color(1.0, 0.75, 0.45), 2.6, 11.0)
	_room_light(root, Vector3(4.0, 3.0, 3.0), Color(0.4, 0.5, 0.9), 0.8, 12.0)
	return {"root": root, "car": PARKING_LOT + Vector3(-1.0, 0.0, -0.2), "door": PARKING_LOT + Vector3(3.5, 0.0, -2.4)}


## The ring on a TV night, for a promo: the mat under a spotlight, the
## ropes and posts, the crowd in the dark, and the big screen at the top of
## the ramp. {"root", "center" (the middle of the mat), "door" (where
## someone comes in, through the ropes on the right)}.
static func promo_ring(parent: Node) -> Dictionary:
	var root := Node3D.new()
	root.name = "PromoRing"
	root.position = PROMO_RING
	parent.add_child(root)
	box(root, Vector3(30.0, 0.1, 20.0), Vector3(0, -1.05, 0), Color(0.05, 0.05, 0.07))           # The arena floor.
	box(root, Vector3(6.0, 1.0, 4.6), Vector3(0, -0.5, 0), Color(0.12, 0.12, 0.16))               # The apron...
	box(root, Vector3(5.6, 0.06, 4.2), Vector3(0, -0.01, 0), Color(0.82, 0.82, 0.86))            # ...and the mat.
	for x in [-2.8, 2.8]:
		for z in [-2.1, 2.1]:
			box(root, Vector3(0.14, 1.3, 0.14), Vector3(x, 0.6, z), Color(0.55, 0.55, 0.6))          # Posts...
			box(root, Vector3(0.18, 0.36, 0.18), Vector3(x, 0.95, z), Color(0.75, 0.1, 0.12))        # ...and pads.
	var ropes := [Color(0.85, 0.1, 0.12), Color(0.95, 0.95, 0.95), Color(0.15, 0.25, 0.75)]
	for i in 3:
		var y := 0.38 + i * 0.3
		box(root, Vector3(5.6, 0.04, 0.04), Vector3(0, y, -2.1), ropes[i])  # (None on the camera's side.)
		for x in [-2.8, 2.8]:
			box(root, Vector3(0.04, 0.04, 4.2), Vector3(x, y, 0), ropes[i])
	# The crowd: rows of dim heads going up into the dark.
	for row in 6:
		for i in 40:
			var shade := 0.12 + 0.08 * float((i * 7 + row * 3) % 5) / 4.0
			box(root, Vector3(0.3, 0.34, 0.2), Vector3(-12.0 + i * 0.6, -0.3 + row * 0.55, -5.0 - row * 0.7),
					Color(shade, shade * 0.9, shade * 1.1))
	box(root, Vector3(5.0, 2.6, 0.1), Vector3(5.5, 4.0, -8.0), Color(0.1, 0.2, 0.5), 0.8)           # The big screen.
	label(root, "LIVE", Vector3(5.5, 4.0, -7.9), Color(1.0, 0.9, 0.5), 90)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 7.0, 2.0)
	spot.rotation_degrees = Vector3(-72, 0, 0)
	spot.light_energy = 6.0
	spot.spot_range = 14.0
	spot.spot_angle = 28.0
	spot.light_color = Color(1.0, 0.95, 0.85)
	root.add_child(spot)
	_room_light(root, Vector3(0, 3.0, 3.0), Color(0.8, 0.85, 1.0), 0.8, 8.0)
	return {"root": root, "center": PROMO_RING, "door": PROMO_RING + Vector3(2.6, 0.0, -0.6)}


## A parked car, side on, at `at` (its middle, on the ground).
static func car(parent: Node, at: Vector3, paint: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	box(root, Vector3(3.4, 0.55, 1.5), Vector3(0, 0.55, 0), paint)
	box(root, Vector3(1.9, 0.5, 1.4), Vector3(-0.2, 1.07, 0), paint.darkened(0.1))
	var glass := box(root, Vector3(1.75, 0.38, 1.42), Vector3(-0.2, 1.08, 0), Color(0.1, 0.13, 0.18))
	(glass.mesh.material as StandardMaterial3D).metallic = 0.5
	(glass.mesh.material as StandardMaterial3D).roughness = 0.1
	for x in [-1.1, 1.1]:
		for z in [-0.72, 0.72]:
			box(root, Vector3(0.6, 0.6, 0.22), Vector3(x, 0.3, z), Color(0.05, 0.05, 0.05))
	box(root, Vector3(0.05, 0.12, 0.3), Vector3(1.71, 0.65, 0.45), Color(0.9, 0.9, 0.8), 0.6)
	box(root, Vector3(0.05, 0.12, 0.3), Vector3(-1.71, 0.65, 0.45), Color(0.8, 0.1, 0.1), 0.8)
	return root


## A burlap sack, tied at the top, with something moving in it.
static func snake_bag(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	box(root, Vector3(0.5, 0.5, 0.4), Vector3(0, 0.25, 0), Color(0.55, 0.45, 0.28))
	box(root, Vector3(0.3, 0.12, 0.25), Vector3(0, 0.56, 0), Color(0.5, 0.4, 0.25))
	box(root, Vector3(0.32, 0.04, 0.27), Vector3(0, 0.5, 0), Color(0.3, 0.2, 0.1))
	return root


## A python, lying in a wavy line (for dropping on someone).
static func python(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for i in 9:
		box(root, Vector3(0.2, 0.12, 0.14), Vector3(-0.8 + i * 0.2, 0.06, sin(i * 1.1) * 0.15),
				Color(0.35, 0.3, 0.12) if i % 2 else Color(0.55, 0.45, 0.18))
	box(root, Vector3(0.18, 0.1, 0.12), Vector3(1.0, 0.07, sin(9 * 1.1) * 0.15), Color(0.3, 0.25, 0.1))
	return root


## A beer truck, nose to the right (move its root to drive it).
static func beer_truck(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "BeerTruck"
	root.position = pos
	parent.add_child(root)
	box(root, Vector3(4.2, 2.0, 1.9), Vector3(-0.6, 1.4, 0), Color(0.9, 0.85, 0.6))     # The tank.
	label(root, "HARD LUCK\nBEER", Vector3(-0.6, 1.5, 0.96), Color(0.6, 0.15, 0.1), 120)
	box(root, Vector3(1.4, 1.6, 1.9), Vector3(2.3, 1.2, 0), Color(0.15, 0.15, 0.18))   # The cab.
	box(root, Vector3(0.05, 0.6, 1.6), Vector3(3.0, 1.55, 0), Color(0.3, 0.4, 0.5))
	for x in [-2.0, 0.6, 2.4]:
		for z in [-0.9, 0.9]:
			box(root, Vector3(0.8, 0.8, 0.25), Vector3(x, 0.4, z), Color(0.05, 0.05, 0.05))
	return root


## A spray of beer (or anything) from `pos` toward `dir`, for `seconds`.
static func spray(parent: Node, pos: Vector3, dir: Vector3, color := Color(1.0, 0.85, 0.3)) -> CPUParticles3D:
	var jet := CPUParticles3D.new()
	jet.position = pos
	jet.amount = 80
	jet.lifetime = 0.8
	jet.direction = dir
	jet.spread = 10.0
	jet.initial_velocity_min = 5.0
	jet.initial_velocity_max = 7.0
	jet.gravity = Vector3(0, -6.0, 0)
	var drop := SphereMesh.new()
	drop.radius = 0.05
	drop.height = 0.1
	drop.material = _material(color, 0.4)
	jet.mesh = drop
	parent.add_child(jet)
	return jet


## A hospital stretcher on wheels.
static func stretcher(parent: Node, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	box(root, Vector3(2.0, 0.1, 0.7), Vector3(0, 0.8, 0), Color(0.92, 0.92, 0.95))
	box(root, Vector3(2.0, 0.06, 0.7), Vector3(0, 0.72, 0), Color(0.6, 0.6, 0.65))
	for x in [-0.85, 0.85]:
		box(root, Vector3(0.06, 0.7, 0.06), Vector3(x, 0.35, 0), Color(0.6, 0.6, 0.65))
		box(root, Vector3(0.15, 0.15, 0.5), Vector3(x, 0.07, 0), Color(0.1, 0.1, 0.1))
	return root


## Confetti coming down over the ring.
static func confetti(parent: Node, pos: Vector3) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.position = pos
	c.amount = 300
	c.lifetime = 4.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(5.0, 0.2, 4.0)
	c.direction = Vector3.DOWN
	c.initial_velocity_min = 0.5
	c.initial_velocity_max = 1.5
	c.gravity = Vector3(0, -1.2, 0)
	c.angular_velocity_min = -180.0
	c.angular_velocity_max = 180.0
	var bit := QuadMesh.new()
	bit.size = Vector2(0.08, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	bit.material = m
	c.mesh = bit
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.85, 0.2))
	ramp.set_color(1, Color(0.3, 0.6, 1.0))
	ramp.add_point(0.5, Color(1.0, 0.3, 0.35))
	c.color_ramp = ramp
	parent.add_child(c)
	return c


## Movie set dressing for a backstage chapter: a camera on a tripod, a
## director's chair, light stands and a green screen. `floor_y`: 3D height.
static func movie_set(parent: Node, floor_y: float) -> Node3D:
	var root := Node3D.new()
	root.name = "MovieSet"
	parent.add_child(root)
	box(root, Vector3(4.0, 3.0, 0.05), Vector3(-1.0, floor_y + 1.5, -4.1), Color(0.15, 0.7, 0.25), 0.2)  # Green screen.
	for x in [-4.6, 4.4]:  # Light stands, pointing in.
		box(root, Vector3(0.06, 2.4, 0.06), Vector3(x, floor_y + 1.2, -3.6), Color(0.15, 0.15, 0.15))
		box(root, Vector3(0.5, 0.4, 0.3), Vector3(x, floor_y + 2.5, -3.6), Color(0.2, 0.2, 0.22))
		box(root, Vector3(0.4, 0.3, 0.02), Vector3(x + signf(-x) * 0.2, floor_y + 2.5, -3.44), Color(1.0, 0.95, 0.8), 2.0)
		_room_light(root, Vector3(x * 0.8, floor_y + 2.4, -3.0), Color(1.0, 0.92, 0.8), 1.4)
	# The camera on its tripod, and the director's chair.
	box(root, Vector3(0.06, 1.3, 0.06), Vector3(5.2, floor_y + 0.65, -2.6), Color(0.2, 0.2, 0.2))
	box(root, Vector3(0.6, 0.35, 0.3), Vector3(5.0, floor_y + 1.45, -2.6), Color(0.08, 0.08, 0.09))
	box(root, Vector3(0.2, 0.2, 0.2), Vector3(4.6, floor_y + 1.45, -2.6), Color(0.3, 0.3, 0.35))
	box(root, Vector3(0.5, 0.05, 0.45), Vector3(-5.4, floor_y + 0.6, -3.2), Color(0.6, 0.45, 0.25))
	box(root, Vector3(0.5, 0.4, 0.04), Vector3(-5.4, floor_y + 0.95, -3.43), Color(0.1, 0.1, 0.1))
	label(root, "DIRECTOR", Vector3(-5.4, floor_y + 0.95, -3.4), Color(1, 1, 1), 30)
	label(root, "QUIET ON SET", Vector3(-1.0, floor_y + 2.7, -4.05), Color(1.0, 1.0, 1.0), 90)
	return root
