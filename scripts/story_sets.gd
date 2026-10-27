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
