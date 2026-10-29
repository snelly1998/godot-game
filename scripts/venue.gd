class_name Venue
extends Node3D
## Where the match is held: a small gym, the TV arena, a big show arena or
## the Massive Show stadium. They play the same (same ring, barricades,
## runway and tunnel), but the crowd, lights and surroundings change.
##
## arena.gd reads the numbers in VENUES while it builds the ring, floor and
## stands, then adds one of these for everything else around them: the gym's
## walls and basketball hoops, lighting rigs over the ring, side screens,
## sweeping spotlights, a stadium's upper decks and night sky.
## Only for looks: nothing here touches the 2D gameplay.

## Vs and Tournament can also pick "random" (see pick()).
const IDS := ["gym", "tv", "arena", "stadium"]

## rows / side_rows: rows of fans behind the ring and along each side.
## half_x: how far the back stands run left and right (m). fill: how full
## the seats are. upper: an upper deck above the side stands. signs: fans
## holding signs. floor: the floor round the barricades. apron: the ring
## skirt. stage: the wall the tunnel is in [width, height, color]. screen:
## the big screen over the tunnel (zero = none). sky: the background.
## lights: multipliers for arena.tscn's lights. crowd_volume: how loud.
const VENUES := {
	"gym": {
		"name": "Small Gym", "short": "Small Gym", "rows": 3, "side_rows": 3, "half_x": 9.0, "fill": 0.45, "upper": false,
		"signs": 6, "floor": Color(0.62, 0.44, 0.24), "apron": Color(0.08, 0.08, 0.1),
		"stage": [26.0, 5.5, Color(0.72, 0.7, 0.62)], "screen": Vector2.ZERO,
		"sky": Color(0.32, 0.3, 0.27), "ambient": Color(0.75, 0.72, 0.65), "ambient_energy": 0.7,
		"fog": 0.0, "lights": {"spot": 0.55, "warm": 0.6, "cool": 0.6, "crowd": 1.2},
		"crowd_volume": 0.55,
	},
	"tv": {
		"name": "TV Arena", "short": "TV Arena", "rows": 5, "side_rows": 4, "half_x": 9.0, "fill": 1.0, "upper": false,
		"signs": 22, "floor": Color(0.07, 0.065, 0.09), "apron": Color(0.45, 0.12, 0.18),
		"stage": [20.0, 6.0, Color(0.04, 0.04, 0.06)], "screen": Vector2(5.0, 2.2),
		"sky": Color(0.04, 0.035, 0.07), "ambient": Color(0.35, 0.3, 0.5), "ambient_energy": 0.3,
		"fog": 0.015, "lights": {"spot": 1.0, "warm": 1.0, "cool": 1.0, "crowd": 1.0},
		"crowd_volume": 1.0,
	},
	"arena": {
		"name": "Big Night Arena", "short": "Big Night", "rows": 5, "side_rows": 6, "half_x": 13.0, "fill": 1.0, "upper": true,
		"upper_rows": 5, "signs": 30, "floor": Color(0.05, 0.05, 0.07), "apron": Color(0.1, 0.1, 0.12),
		"stage": [26.0, 8.0, Color(0.03, 0.03, 0.05)], "screen": Vector2(8.0, 3.2),
		"sky": Color(0.03, 0.02, 0.06), "ambient": Color(0.3, 0.25, 0.55), "ambient_energy": 0.25,
		"fog": 0.022, "lights": {"spot": 1.15, "warm": 0.9, "cool": 1.1, "crowd": 0.9},
		"crowd_volume": 1.0,
	},
	"stadium": {
		"name": "Massive Show Stadium", "short": "Stadium", "rows": 5, "side_rows": 7, "half_x": 15.0, "fill": 1.0, "upper": true,
		"upper_rows": 9, "signs": 36, "floor": Color(0.1, 0.12, 0.1), "apron": Color(0.5, 0.38, 0.1),
		"stage": [34.0, 11.0, Color(0.03, 0.03, 0.05)], "screen": Vector2(12.0, 4.6),
		"sky": Color(0.015, 0.025, 0.07), "ambient": Color(0.3, 0.35, 0.6), "ambient_energy": 0.3,
		"fog": 0.012, "lights": {"spot": 1.25, "warm": 1.0, "cool": 1.0, "crowd": 1.2},
		"crowd_volume": 1.0,
	},
}

var info: Dictionary = {}
var _beams: Array[Node3D] = []        ## Spotlight beams that sweep round the crowd.
var _time: float = 0.0


static func get_info(id: String) -> Dictionary:
	return VENUES.get(id, VENUES["tv"])


## The short name, for the menu's Venue button.
static func display_name(id: String) -> String:
	return "Random" if id == "random" else String(get_info(id)["short"])


## A venue id from a setting: "random" picks one.
static func pick(id: String) -> String:
	if id == "random":
		return IDS.pick_random()
	return id if VENUES.has(id) else "tv"


## Career: the weekly TV show is in the TV arena, big shows in the big
## arena, and the Massive Show in the stadium.
static func for_career(c: Career) -> String:
	if not c.is_ppv():
		return "tv"
	return "stadium" if String(c.show()["name"]) == "The Massive Show" else "arena"


## Builds everything round the stands. `floor_y`: the floor's 3D height.
## `inner`: the barricades in meters (x from the ring's middle, y is depth).
## `stands`: the rows of seats arena.gd made, [{center, size}], to put
## seating under. `stage_z`: the stage wall's depth.
func build(venue_id: String, floor_y: float, inner: Rect2, stands: Array, stage_z: float) -> void:
	info = get_info(venue_id)
	var seat := Color(0.08, 0.08, 0.1) if venue_id != "gym" else Color(0.55, 0.4, 0.22)
	for s in stands:  # Risers under every row, so nobody floats in the dark.
		var size: Vector3 = s["size"]
		var c: Vector3 = s["center"]
		var h: float = c.y - 0.25 - floor_y
		box(Vector3(size.x, h, size.z), Vector3(c.x, floor_y + h / 2.0, c.z), seat.darkened(0.15 * float(s.get("row", 0)) / 3.0))
		box(Vector3(size.x, 0.05, 0.2), Vector3(c.x, c.y - 0.22, c.z + size.z / 2.0 - 0.1) if size.x > size.z
				else Vector3(c.x, c.y - 0.22, c.z), seat.lightened(0.15))
	match venue_id:
		"gym": _build_gym(floor_y, inner, stage_z)
		"tv": _build_truss(floor_y, 5.6, 4.6, 3.6, 6)
		"arena":
			_build_truss(floor_y, 6.4, 5.2, 4.2, 8)
			_build_side_screens(floor_y, stage_z, 6.4, Vector2(3.2, 2.0))
			_build_beams(floor_y, stage_z, 6, [Color(0.5, 0.3, 1.0), Color(0.2, 0.6, 1.0), Color(1.0, 0.3, 0.6)])
			_build_drapes(floor_y, inner, 9.0)
		"stadium":
			_build_sky(floor_y)
			_build_truss(floor_y, 7.2, 5.6, 4.4, 10)
			_build_side_screens(floor_y, stage_z, 9.0, Vector2(4.6, 2.8))
			_build_stage_towers(floor_y, stage_z)
			_build_light_towers(floor_y, inner)
			_build_beams(floor_y, stage_z, 10, [Color(1.0, 0.85, 0.4), Color(0.3, 0.6, 1.0), Color(1.0, 0.35, 0.25), Color(0.6, 0.35, 1.0)])


func _process(delta: float) -> void:
	_time += delta
	for i in _beams.size():  # Sweep back and forth over the crowd.
		var b := _beams[i]
		var phase: float = b.get_meta("phase")
		b.rotation.z = sin(_time * 0.5 + phase) * 0.55
		b.rotation.x = b.get_meta("lean") + cos(_time * 0.37 + phase * 1.3) * 0.25


# ------------------------------------------------------------ the gym

## A school gym: painted block walls, a wooden court with lines, pull-out
## bleachers, basketball hoops at each end, pennants and strip lights.
func _build_gym(floor_y: float, inner: Rect2, stage_z: float) -> void:
	var wall := Color(0.72, 0.7, 0.62)
	var wall_x := 13.5
	var ceiling := floor_y + 9.0
	for x in [-wall_x, wall_x]:  # End walls, with a hoop on each.
		box(Vector3(0.3, ceiling - floor_y, 26.0), Vector3(x, (floor_y + ceiling) / 2.0, stage_z + 13.0), wall.darkened(0.08))
		box(Vector3(0.02, 1.2, 25.9), Vector3(x - signf(x) * 0.16, floor_y + 0.6, stage_z + 13.0), Color(0.2, 0.3, 0.6))  # Painted stripe.
		var side := -signf(x)
		var board := box(Vector3(0.06, 1.05, 1.8), Vector3(x + side * 1.3, floor_y + 3.4, 0.0), Color(0.95, 0.95, 0.95))
		board.name = "Backboard"
		box(Vector3(0.07, 0.45, 0.6), Vector3(x + side * 1.28, floor_y + 3.25, 0.0), Color(0.85, 0.2, 0.15))
		box(Vector3(0.06, 0.4, 0.52), Vector3(x + side * 1.27, floor_y + 3.25, 0.0), Color(0.95, 0.95, 0.95))
		var rim := cylinder(0.23, 0.03, Vector3(x + side * 1.55, floor_y + 3.05, 0.0), Color(0.95, 0.45, 0.1))
		rim.name = "Rim"
		box(Vector3(1.3, 0.08, 0.08), Vector3(x + side * 0.65, floor_y + 3.6, 0.0), Color(0.3, 0.3, 0.32))  # Arm to the wall.
	# Court lines on the floor round the barricades (the arena floor is wood here).
	var line := Color(0.95, 0.95, 0.9)
	for z in [-9.5, 9.5]:
		box(Vector3(2.0 * wall_x - 1.0, 0.012, 0.06), Vector3(0, floor_y + 0.006, z), line)
	for x in [-wall_x + 0.5, wall_x - 0.5]:
		box(Vector3(0.06, 0.012, 19.0), Vector3(x, floor_y + 0.006, 0), line)
	for x in [-wall_x + 0.5, wall_x - 0.5]:  # The keys under each hoop.
		var s := signf(x)
		box(Vector3(5.0, 0.012, 0.06), Vector3(x - s * 2.5, floor_y + 0.006, -1.9), Color(0.85, 0.25, 0.2))
		box(Vector3(5.0, 0.012, 0.06), Vector3(x - s * 2.5, floor_y + 0.006, 1.9), Color(0.85, 0.25, 0.2))
	# Pennants on the back wall, and a big flag-colored banner.
	var colors := [Color(0.75, 0.15, 0.15), Color(0.15, 0.3, 0.7), Color(0.9, 0.7, 0.15), Color(0.2, 0.55, 0.3)]
	for i in 10:
		var px := -11.0 + i * 2.45
		if absf(px) < 2.0:
			continue  # Not over the curtain.
		var p := box(Vector3(1.2, 0.55, 0.03), Vector3(px, floor_y + 4.6, stage_z + 0.18), colors[i % colors.size()])
		p.rotation.z = 0.05 * (i % 3 - 1)
	# A curtain over the tunnel: this is just a doorway with drapes on it.
	for side in [-1, 1]:
		var drape := box(Vector3(0.55, 2.6, 0.06), Vector3(side * 0.85, floor_y + 0.5 + 1.3, stage_z + 0.22), Color(0.4, 0.06, 0.08))
		drape.rotation.z = side * 0.04
	# Ceiling: beams and strip lights. Plain, bright and white.
	box(Vector3(2.0 * wall_x, 0.2, 26.0), Vector3(0, ceiling, stage_z + 13.0), Color(0.5, 0.5, 0.52))
	for x in [-9.0, -3.0, 3.0, 9.0]:
		box(Vector3(0.25, 0.4, 26.0), Vector3(x, ceiling - 0.3, stage_z + 13.0), Color(0.38, 0.38, 0.4))
	for x in [-6.0, 0.0, 6.0]:
		for z in [-6.0, -1.0, 4.0]:
			var lamp := box(Vector3(0.3, 0.06, 1.6), Vector3(x, ceiling - 0.6, z), Color(0.95, 0.97, 1.0))
			glow(lamp, Color(0.95, 0.97, 1.0), 2.0)
	for x in [-6.0, 6.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, ceiling - 1.0, 0.0)
		light.light_color = Color(0.95, 0.97, 1.0)
		light.light_energy = 1.3
		light.omni_range = 13.0
		add_child(light)


# ------------------------------------------------------------ arenas

## A square lighting truss over the ring at `height` above the floor, with
## `cans` lamps hanging off it, and cables up into the dark.
func _build_truss(floor_y: float, height: float, half_x: float, half_z: float, cans: int) -> void:
	var y := floor_y + height
	var steel := Color(0.25, 0.26, 0.3)
	for z in [-half_z, half_z]:
		box(Vector3(half_x * 2.0, 0.18, 0.18), Vector3(0, y, z), steel)
	for x in [-half_x, half_x]:
		box(Vector3(0.18, 0.18, half_z * 2.0), Vector3(x, y, 0), steel)
	for x in [-half_x, half_x]:
		for z in [-half_z, half_z]:
			cylinder(0.015, 6.0, Vector3(x, y + 3.0, z), Color(0.1, 0.1, 0.12))
	for i in cans:  # Lamps along the back, pointing down at the ring (the front's over the camera).
		var t := (i + 0.5) / cans
		for z in [-half_z]:
			var can := cylinder(0.1, 0.24, Vector3(-half_x + t * half_x * 2.0, y - 0.2, z), Color(0.08, 0.08, 0.1))
			can.name = "Can"
			var lens := cylinder(0.08, 0.02, Vector3(-half_x + t * half_x * 2.0, y - 0.33, z), Color(1.0, 0.95, 0.8))
			glow(lens, Color(1.0, 0.93, 0.75), 2.5)


## Two more screens either side of the tunnel.
func _build_side_screens(floor_y: float, stage_z: float, offset: float, size: Vector2) -> void:
	for side in [-1, 1]:
		var frame := box(Vector3(size.x + 0.2, size.y + 0.2, 0.08), Vector3(side * offset, floor_y + 4.2, stage_z + 0.2), Color(0.02, 0.02, 0.03))
		frame.name = "SideScreen"
		var s := box(Vector3(size.x, size.y, 0.05), Vector3(side * offset, floor_y + 4.2, stage_z + 0.26), Color(0.12, 0.14, 0.25))
		glow(s, Color(0.2, 0.25, 0.5), 0.9)


## Hanging drapes on both sides above the stands, in the show's colors.
func _build_drapes(floor_y: float, inner: Rect2, height: float) -> void:
	for side in [-1, 1]:
		for i in 4:
			var z := inner.position.y + 1.0 + i * 3.0
			var d := box(Vector3(0.04, 2.2, 1.4), Vector3(side * (inner.end.x + 4.0), floor_y + height - 1.2, z),
					Color(0.25, 0.1, 0.45) if i % 2 == 0 else Color(0.12, 0.12, 0.2))
			d.name = "Drape"


## Colored spotlight beams from the rig, sweeping round the crowd
## (see _process()). See-through cones that glow.
func _build_beams(floor_y: float, stage_z: float, count: int, colors: Array) -> void:
	for i in count:
		var pivot := Node3D.new()
		pivot.name = "Beam"
		var x := -10.0 + 20.0 * (i + 0.5) / count
		pivot.position = Vector3(x, floor_y + 8.5, stage_z + 2.0 + (i % 2) * 3.0)
		pivot.set_meta("phase", i * 1.3)
		pivot.set_meta("lean", 0.35 if i % 2 == 0 else -0.35)
		add_child(pivot)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 1.0
		cone.height = 9.0
		cone.radial_segments = 12
		cone.cap_top = false
		cone.cap_bottom = false
		var m := StandardMaterial3D.new()
		var c: Color = colors[i % colors.size()]
		m.albedo_color = Color(c.r, c.g, c.b, 0.07)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		cone.material = m
		var mesh := MeshInstance3D.new()
		mesh.mesh = cone
		mesh.position = Vector3(0, -4.5, 0)
		pivot.add_child(mesh)
		var head := cylinder(0.14, 0.3, Vector3.ZERO, Color(0.08, 0.08, 0.1), pivot)
		head.position = Vector3(0, 0.05, 0)


# ------------------------------------------------------------ the stadium

## An open roof: a night sky full of stars over the stadium.
func _build_sky(floor_y: float) -> void:
	var star := StandardMaterial3D.new()
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.albedo_color = Color(0.9, 0.92, 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = star
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.mesh = quad
	stars.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in stars.instance_count:
		var x := rng.randf_range(-45.0, 45.0)
		var y := floor_y + rng.randf_range(14.0, 34.0)
		var z := rng.randf_range(-40.0, -26.0)
		var s := rng.randf_range(0.6, 1.8)
		stars.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(x, y, z)))
	var node := MultiMeshInstance3D.new()
	node.name = "Stars"
	node.multimesh = stars
	add_child(node)
	# The stadium's rim against the sky, above the top of the stands.
	for side in [-1, 1]:
		var rim := box(Vector3(30.0, 1.0, 1.0), Vector3(side * 26.0, floor_y + 13.0, -18.0), Color(0.06, 0.06, 0.08))
		rim.rotation.y = side * 0.6


## Scaffolding towers either side of the stage, with lights up them.
func _build_stage_towers(floor_y: float, stage_z: float) -> void:
	var steel := Color(0.3, 0.3, 0.34)
	for side in [-1, 1]:
		var x: float = side * 15.5
		for dx in [-0.8, 0.8]:
			for dz in [-0.8, 0.8]:
				box(Vector3(0.12, 13.0, 0.12), Vector3(x + dx, floor_y + 6.5, stage_z + 0.6 + dz), steel)
		for i in 8:
			box(Vector3(1.7, 0.08, 1.7), Vector3(x, floor_y + 1.5 + i * 1.6, stage_z + 0.6), steel.darkened(0.3))
			var lamp := box(Vector3(0.3, 0.3, 0.1), Vector3(x - side * 0.5, floor_y + 2.0 + i * 1.6, stage_z + 1.45), Color(1.0, 0.9, 0.7))
			glow(lamp, Color(1.0, 0.85, 0.6), 3.0)


## Floodlight towers over the stands, with banks of white lamps.
func _build_light_towers(floor_y: float, inner: Rect2) -> void:
	for side in [-1, 1]:
		var x: float = side * (inner.end.x + 14.0)
		box(Vector3(0.5, 20.0, 0.5), Vector3(x, floor_y + 10.0, -8.0), Color(0.2, 0.2, 0.24))
		var bank := box(Vector3(3.0, 1.6, 0.3), Vector3(x, floor_y + 20.0, -7.6), Color(0.15, 0.15, 0.18))
		bank.rotation.y = -side * 0.5
		for i in 6:
			var lamp := box(Vector3(0.38, 0.38, 0.05), Vector3((i % 3 - 1) * 0.9, (i / 3) * 0.7 - 0.35, 0.18),
					Color(1.0, 1.0, 0.95), bank)
			glow(lamp, Color(1.0, 1.0, 0.92), 4.0)
		var light := SpotLight3D.new()
		light.position = Vector3(x, floor_y + 19.0, -7.0)
		light.look_at_from_position(light.position, Vector3(0, floor_y, 0))
		light.light_color = Color(0.9, 0.93, 1.0)
		light.light_energy = 2.0
		light.spot_range = 40.0
		light.spot_angle = 20.0
		add_child(light)


# ------------------------------------------------------------ helpers

func box(size: Vector3, pos: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func cylinder(radius: float, length: float, pos: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func glow(node: MeshInstance3D, color: Color, energy: float) -> void:
	var m := node.mesh.material as StandardMaterial3D
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
