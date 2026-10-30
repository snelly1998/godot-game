class_name Arena
extends Node3D
## The 3D arena: what players actually see.
##
## The fight itself runs on 2D physics (the "Gameplay" node in main.tscn),
## plus a `depth` for how far toward or away from the camera each wrestler
## and item is (see Wrestler.depth). This scene is the presentation layer:
## it builds a 3D ring that matches the 2D one, shows each wrestler as a
## pixel-art sprite that follows its 2D body, and runs the camera.
## So to change how the game PLAYS, edit the 2D side. To change how it
## LOOKS, edit this side.

## 1 meter in 3D = 100 pixels in the 2D gameplay.
const PIXELS_PER_METER := 100.0
## This 2D point becomes the 3D origin: the middle of the ring mat.
const ORIGIN_2D := Vector2(640, 470)
## The way to the ring (see Entrance): a tunnel in the stage wall behind the
## back stands, and a raised runway from it, through the crowd, to a gate in
## the back barricade behind the middle of the ring. Depths are 2D pixels.
const TUNNEL_DEPTH := -1040.0
const RUNWAY_HEIGHT := 50.0           ## The runway's deck above the floor...
const RUNWAY_HALF_WIDTH := 80.0
const RAMP_LENGTH := 60.0             ## ...and the slope at its end, down to the floor at the gate.
const ROPE_COLORS := [Color(0.85, 0.15, 0.2), Color(0.95, 0.95, 0.95), Color(0.2, 0.3, 0.85)]

@export var wrestler_view_scene: PackedScene
@export var crowd_texture: Texture2D
@export var crowd_rows: int = 5

## Every rope, in short pieces that bend where someone leans on them:
## [rope_index (StageBlock.rope_index()), height up the post 0-1, [pieces]].
var _ropes: Array = []
var _rope_x: float = 0.0      ## Where the side ropes are, in meters from the middle...
var _rope_z: float = 0.0      ## ...and the front and back ones.
var _ropes_still: bool = false  ## Straight and not moving: nothing to update.
var _ring_center := Vector3.ZERO  ## Top-middle of the mat.
const ROPE_PIECES := 12
var _ring: StageBlock
var _crowd: Array[Sprite3D] = []
var _crowd_row: Array[int] = []       ## Which row each crowd sprite is in (0 = front).
var crowd_signs: CrowdSigns           ## Fans holding up signs (scripts/crowd_signs.gd).
var _cheer: float = 0.0
var _briefcase: Node2D
var _briefcase_view: Node3D
var _cable: MeshInstance3D
var _flash_left: float = 0.0          ## Finisher: crowd camera flashes keep going off this long.
var _next_flash: float = 0.0
var _spotlight_energy: float = 3.0
var _dim: float = 0.0                 ## 0 = normal lights, 1 = dark arena with one spotlight (finishers).
const PIN_CHEER_START := 0.3          ## How excited the crowd is as the cover goes on (1 on the 3).
var _pop: float = 0.0                 ## A finisher's big moment: the lights flare, then settle (1 to 0).
var _fill_energy: Dictionary = {}
var house_lights: float = 1.0          ## Story mode turns the whole place down with this (1 = normal).
var _walls := Rect2()                 ## The barricades, in 2D: x, and depth as y.
var _prop_views := {}                 ## StageBlock -> [whole Node3D, broken Node3D].
var backstage: bool = false           ## Backstage Brawl: a corridor, no ring or crowd. Set by main.gd.
var entrance_gate: Node3D = null      ## The gate in the back barricade, where the runway comes in (Entrance opens it).
var tunnel_screen: StandardMaterial3D = null  ## The big screen over the tunnel (Entrance lights it up in their color).
var _hoisted: Array[Node3D] = []      ## The cage, or Satan's Shed: hauled up into the rafters for the entrances.
var street: bool = false              ## Story mode: a back street at night (see street_set.gd). Set by main.gd.
var venue: String = "tv"              ## Where it's held: a Venue id (scripts/venue.gd). Set by main.gd.
var show_title: String = ""           ## The show's name, on the apron and over the tunnel ("" for none).
var side_title: String = ""           ## On the sides of the ring (Career: your brand). "" for the show's name.
var venue_set: Venue                  ## The gym walls, lighting rigs, stadium sky... (null backstage and in the street).
var _venue: Dictionary = {}           ## Venue.VENUES[venue].
var _stands: Array = []               ## Every row of seats: {center, size, row} (3D), for the venue to build under.
var _casket_lids := {}                ## Casket Match: StageBlock -> the lid's hinge (a Node3D).
var _pod_doors := {}                  ## The Chamber: StageBlock -> [glass door, name sign].

@onready var camera: RingCamera = $Camera3D
@onready var fx: ImpactFx = ImpactFx.new()
@onready var spotlight: SpotLight3D = $RingSpotlight


## Turn a 2D gameplay position (plus a depth in pixels, + toward the camera,
## see Wrestler.depth) into a 3D position.
static func to_3d(p: Vector2, depth: float = 0.0) -> Vector3:
	return Vector3((p.x - ORIGIN_2D.x) / PIXELS_PER_METER, (ORIGIN_2D.y - p.y) / PIXELS_PER_METER, depth / PIXELS_PER_METER)


## Called by main.gd once the 2D gameplay nodes exist.
func setup(ring: StageBlock, ringside_floor: StageBlock, wrestlers: Array, walls: Rect2) -> void:
	add_child(fx)
	_ring = ring
	_walls = walls
	_venue = Venue.get_info(venue)
	if street:
		_build_street(ringside_floor)
	elif backstage:
		_build_backstage(to_3d(ringside_floor.global_position).y, _walls, true)
	else:
		_build_ring(ring)
		_build_floor(ringside_floor)
		_build_crowd(ringside_floor)
		_build_venue(ringside_floor)
	for node in get_tree().get_nodes_in_group("stage_blocks"):
		if (node as StageBlock).prop_layer > 0:
			_build_prop(node)
	# After building: backstage and the street turn these down.
	_spotlight_energy = spotlight.light_energy
	for light in [$WarmFill, $CoolFill, $CrowdLight]:
		_fill_energy[light] = light.light_energy
	camera.wrestlers = []
	for w in wrestlers:
		add_wrestler(w)
	if not _crowd.is_empty():
		crowd_signs = CrowdSigns.new()
		add_child(crowd_signs)
		var near: Array = []  # Signs only in the lower rows, where you can read them.
		var near_rows: Array = []
		for i in _crowd.size():
			if _crowd_row[i] < 5 and not _crowd[i].has_meta("upper"):
				near.append(_crowd[i])
				near_rows.append(_crowd_row[i])
		crowd_signs.build(near, near_rows, wrestlers, int(_venue.get("signs", 22)))


## Show a wrestler (main.gd calls this for Over the Top's late entrants too).
func add_wrestler(w: Wrestler) -> void:
	var view: WrestlerView = wrestler_view_scene.instantiate()
	view.wrestler = w
	add_child(view)
	camera.wrestlers.append(w)


## Cash Grab: a silver briefcase on a cable over the ring. It follows the 2D
## `briefcase` node, and the cable goes once someone pulls it down. With a
## `belt` (a Career title ladder match), that title belt hangs there instead.
func add_briefcase(briefcase: Node2D, belt := "", prize := "") -> void:
	_briefcase = briefcase
	_briefcase_view = Node3D.new()
	add_child(_briefcase_view)
	if belt != "" or prize in ["mask", "contract"]:
		if belt != "":
			_add_hanging_belt(belt)
		elif prize == "mask":
			_add_hanging_mask()
		else:
			_add_hanging_contract()
		_cable = _cylinder(0.012, 4.0, Vector3(0, 2.25, 0), Color(0.15, 0.15, 0.15), _briefcase_view)
		return
	var case := _box(Vector3(0.5, 0.36, 0.14), Vector3.ZERO, Color(0.75, 0.77, 0.8))
	case.reparent(_briefcase_view, false)
	(case.mesh.material as StandardMaterial3D).metallic = 0.8
	(case.mesh.material as StandardMaterial3D).roughness = 0.3
	var trim := _box(Vector3(0.52, 0.05, 0.16), Vector3(0, 0.05, 0), Color(0.2, 0.55, 0.25))
	trim.reparent(_briefcase_view, false)
	var handle := _box(Vector3(0.16, 0.06, 0.04), Vector3(0, 0.22, 0), Color(0.1, 0.1, 0.1))
	handle.reparent(_briefcase_view, false)
	_cable = _cylinder(0.012, 4.0, Vector3(0, 2.25, 0), Color(0.15, 0.15, 0.15), _briefcase_view)


## A luchador's mask (El Rayo's, in his Career storyline): red with gold
## trim round the eyes and a white flash down the middle.
func _add_hanging_mask() -> void:
	var head := _box(Vector3(0.3, 0.36, 0.2), Vector3.ZERO, Color(0.8, 0.12, 0.15))
	head.reparent(_briefcase_view, false)
	var flash := _box(Vector3(0.06, 0.3, 0.21), Vector3(0, 0.02, 0), Color(0.95, 0.95, 0.95))
	flash.reparent(_briefcase_view, false)
	for x in [-0.075, 0.075]:
		var trim := _box(Vector3(0.11, 0.07, 0.205), Vector3(x, 0.04, 0), Color(0.95, 0.78, 0.2))
		trim.reparent(_briefcase_view, false)
		var eye := _box(Vector3(0.07, 0.035, 0.21), Vector3(x, 0.04, 0), Color(0.05, 0.05, 0.05))
		eye.reparent(_briefcase_view, false)
	var laces := _box(Vector3(0.02, 0.12, 0.02), Vector3(0, -0.22, -0.08), Color(0.95, 0.95, 0.95))
	laces.reparent(_briefcase_view, false)


## A contract: a rolled-up scroll tied with a red ribbon.
func _add_hanging_contract() -> void:
	var scroll := _cylinder(0.06, 0.42, Vector3.ZERO, Color(0.95, 0.92, 0.82), _briefcase_view)
	scroll.rotation.z = PI / 2.0
	var ribbon := _cylinder(0.065, 0.05, Vector3.ZERO, Color(0.75, 0.1, 0.1), _briefcase_view)
	ribbon.rotation.z = PI / 2.0


## The belt's own art (scripts/titles.gd, once it's there), or a plain gold
## plate on a black strap.
func _add_hanging_belt(belt: String) -> void:
	const TITLES := "res://scripts/titles.gd"
	if ResourceLoader.exists(TITLES):
		var titles: GDScript = load(TITLES)
		if titles and titles.get_script_method_list().any(func(m): return m["name"] == "held_texture"):
			var art := Sprite3D.new()
			art.texture = titles.call("held_texture", belt)
			art.pixel_size = 0.025
			art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			art.shaded = false
			_briefcase_view.add_child(art)
			return
	var strap := _box(Vector3(0.7, 0.1, 0.04), Vector3.ZERO, Color(0.08, 0.08, 0.08))
	strap.reparent(_briefcase_view, false)
	var plate := _box(Vector3(0.26, 0.2, 0.06), Vector3.ZERO, Color(0.95, 0.78, 0.2))
	plate.reparent(_briefcase_view, false)
	(plate.mesh.material as StandardMaterial3D).metallic = 0.9
	(plate.mesh.material as StandardMaterial3D).roughness = 0.25


## Steel Cage: chain-link walls all the way round the ring, with a steel
## frame and a door in the right-hand wall. The front wall is faint so the
## camera can see through it.
func add_cage(ring: StageBlock) -> void:
	var mat_top := to_3d(ring.global_position)
	var half_w := ring.width / 2.0 / PIXELS_PER_METER + 0.03
	var half_d := ring.depth / 2.0 / PIXELS_PER_METER + 0.03
	var h := Wrestler.CAGE_HEIGHT / PIXELS_PER_METER
	var mesh_tex := _chain_link_texture()
	var cage := Node3D.new()
	cage.name = "Cage"
	add_child(cage)
	_hoisted.append(cage)
	var walls := [  # [middle, size along, rotation y, alpha]
		[Vector3(mat_top.x, mat_top.y + h / 2.0, -half_d), half_w * 2.0, 0.0, 0.95],
		[Vector3(mat_top.x, mat_top.y + h / 2.0, half_d), half_w * 2.0, 0.0, 0.3],
		[Vector3(mat_top.x - half_w, mat_top.y + h / 2.0, 0), half_d * 2.0, PI / 2.0, 0.8],
		[Vector3(mat_top.x + half_w, mat_top.y + h / 2.0, 0), half_d * 2.0, PI / 2.0, 0.8],
	]
	for wall in walls:
		var quad := QuadMesh.new()
		quad.size = Vector2(wall[1], h)
		var m := StandardMaterial3D.new()
		m.albedo_texture = mesh_tex
		m.albedo_color = Color(0.75, 0.78, 0.85, wall[3])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_scale = Vector3(wall[1] / 0.25, h / 0.25, 1)
		m.metallic = 0.6
		m.roughness = 0.4
		quad.material = m
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.position = wall[0]
		node.rotation.y = wall[2]
		cage.add_child(node)
	var steel := Color(0.35, 0.37, 0.42)
	for x in [-half_w, half_w]:
		for z in [-half_d, half_d]:
			_cylinder(0.05, h, mat_top + Vector3(x, h / 2.0, z), steel, cage)
	for z in [-half_d, half_d]:
		_box(Vector3(half_w * 2.0, 0.07, 0.07), mat_top + Vector3(0, h, z), steel, cage)
		_box(Vector3(half_w * 2.0, 0.05, 0.05), mat_top + Vector3(0, h * 0.5, z), steel, cage)
	for x in [-half_w, half_w]:
		_box(Vector3(0.07, 0.07, half_d * 2.0), mat_top + Vector3(x, h, 0), steel, cage)
		_box(Vector3(0.05, 0.05, half_d * 2.0), mat_top + Vector3(x, h * 0.5, 0), steel, cage)
	# The door: a frame in the middle of the right-hand wall (Wrestler.DOOR_WIDTH).
	var door := Wrestler.DOOR_WIDTH / 2.0 / PIXELS_PER_METER
	var door_h := 1.9
	for z in [-door, door]:
		_box(Vector3(0.08, door_h, 0.08), mat_top + Vector3(half_w + 0.02, door_h / 2.0, z), Color(0.6, 0.15, 0.15), cage)
	_box(Vector3(0.08, 0.08, door * 2.0 + 0.08), mat_top + Vector3(half_w + 0.02, door_h, 0), Color(0.6, 0.15, 0.15), cage)


## Satan's Shed: chain-link walls round the ring and ringside, up to the
## roof (the roof itself is panels, see _build_prop()), red girders, a door
## in the front wall. `shed` is x and depth, `top_y` the roof (2D).
func add_shed(shed: Rect2, top_y: float, door_x: float, floor_y: float) -> void:
	var node := Node3D.new()
	node.name = "Shed"
	add_child(node)
	_hoisted.append(node)
	var bottom := to_3d(Vector2(0, floor_y)).y
	var roof := to_3d(Vector2(0, top_y)).y
	var h := roof - bottom
	var x0 := (shed.position.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var x1 := (shed.end.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var z0 := shed.position.y / PIXELS_PER_METER
	var z1 := shed.end.y / PIXELS_PER_METER
	var mid := Vector3((x0 + x1) / 2.0, bottom + h / 2.0, (z0 + z1) / 2.0)
	_mesh_panel(Vector2(x1 - x0, h), Vector3(mid.x, mid.y, z0), Vector3.ZERO, 0.95, node)          # Back.
	_mesh_panel(Vector2(x1 - x0, h), Vector3(mid.x, mid.y, z1), Vector3.ZERO, 0.22, node)          # Front (see-through).
	_mesh_panel(Vector2(z1 - z0, h), Vector3(x0, mid.y, mid.z), Vector3(0, PI / 2.0, 0), 0.8, node)  # Left.
	_mesh_panel(Vector2(z1 - z0, h), Vector3(x1, mid.y, mid.z), Vector3(0, PI / 2.0, 0), 0.8, node)  # Right.
	var red := Color(0.45, 0.08, 0.07)
	for x in [x0, x1]:
		for z in [z0, z1]:
			var post := _box(Vector3(0.14, h, 0.14), Vector3(x, mid.y, z), red, node)
			if z == z1:
				_see_through(post, 0.6)
	for z in [z0, z1]:
		var beam := _box(Vector3(x1 - x0, 0.16, 0.16), Vector3(mid.x, roof, z), red, node)
		if z == z1:
			_see_through(beam, 0.25)
	for x in [x0, x1]:
		_box(Vector3(0.16, 0.16, z1 - z0), Vector3(x, roof, mid.z), red, node)
	# The door: a frame in the front wall.
	var dx := (door_x - ORIGIN_2D.x) / PIXELS_PER_METER
	var half_door := Wrestler.SHED_DOOR_WIDTH / 2.0 / PIXELS_PER_METER
	var door_h := 2.0
	for x in [dx - half_door, dx + half_door]:
		_box(Vector3(0.08, door_h, 0.08), Vector3(x, bottom + door_h / 2.0, z1 + 0.02), Color(0.9, 0.75, 0.2), node)
	_box(Vector3(half_door * 2.0 + 0.08, 0.08, 0.08), Vector3(dx, bottom + door_h, z1 + 0.02), Color(0.9, 0.75, 0.2), node)
	camera.max_height = roof + 0.8
	camera.max_z = z1 + 0.6  # Round the front of the shed too.


## The Chamber: chain link all the way round ringside (where the barricades
## are, `walls` in 2D) up to a steel frame. The front is faint so the
## camera sees through it.
func add_chamber(walls: Rect2, floor_y: float) -> void:
	var node := Node3D.new()
	node.name = "Chamber"
	add_child(node)
	_hoisted.append(node)
	var bottom := to_3d(Vector2(0, floor_y)).y
	var h := 4.6
	var x0 := (walls.position.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var x1 := (walls.end.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var z0 := walls.position.y / PIXELS_PER_METER
	var z1 := walls.end.y / PIXELS_PER_METER
	var mid := Vector3((x0 + x1) / 2.0, bottom + h / 2.0, (z0 + z1) / 2.0)
	_mesh_panel(Vector2(x1 - x0, h), Vector3(mid.x, mid.y, z0), Vector3.ZERO, 0.9, node)
	_mesh_panel(Vector2(x1 - x0, h), Vector3(mid.x, mid.y, z1), Vector3.ZERO, 0.18, node)
	_mesh_panel(Vector2(z1 - z0, h), Vector3(x0, mid.y, mid.z), Vector3(0, PI / 2.0, 0), 0.75, node)
	_mesh_panel(Vector2(z1 - z0, h), Vector3(x1, mid.y, mid.z), Vector3(0, PI / 2.0, 0), 0.75, node)
	var steel := Color(0.3, 0.32, 0.36)
	var roof := bottom + h
	for x in [x0, x1]:
		for z in [z0, z1]:
			var post := _box(Vector3(0.16, h, 0.16), Vector3(x, mid.y, z), steel, node)
			if z == z1:
				_see_through(post, 0.5)
	# A steel frame round the top (no girders across it: they'd be in the camera's way).
	for z in [z0, z1]:
		var beam := _box(Vector3(x1 - x0, 0.14, 0.14), Vector3(mid.x, roof, z), steel, node)
		if z == z1:
			_see_through(beam, 0.5)
	for x in [x0, x1]:
		_box(Vector3(0.14, 0.14, z1 - z0), Vector3(x, roof, mid.z), steel, node)


## Casket Match: a black casket with gold handles, red satin inside, and its
## lid propped open on a hinge along the back. set_casket_lid() closes it.
func _build_casket(block: StageBlock, top: Vector3, size: Vector3, whole: Node3D) -> void:
	var black := Color(0.08, 0.07, 0.08)
	var gold := Color(0.85, 0.68, 0.25)
	_box(Vector3(size.x, size.y - 0.02, size.z), top + Vector3(0, -size.y / 2.0 - 0.01, 0), black, whole)
	var satin := _box(Vector3(size.x - 0.08, 0.02, size.z - 0.08), top + Vector3(0, -0.01, 0), Color(0.55, 0.06, 0.08), whole)
	(satin.mesh.material as StandardMaterial3D).roughness = 0.3
	for z in [-1, 1]:  # The rim.
		_box(Vector3(size.x, 0.05, 0.04), top + Vector3(0, 0.0, z * (size.z / 2.0 - 0.02)), black, whole)
	for x in [-1, 1]:
		_box(Vector3(0.04, 0.05, size.z), top + Vector3(x * (size.x / 2.0 - 0.02), 0.0, 0), black, whole)
	for i in [-1, 0, 1]:  # Handles along the front.
		_box(Vector3(0.22, 0.04, 0.03), top + Vector3(i * size.x / 3.0, -size.y / 2.0, size.z / 2.0 + 0.02), gold, whole)
	_box(Vector3(size.x + 0.01, 0.03, size.z + 0.01), top + Vector3(0, -size.y + 0.03, 0), gold, whole)
	var hinge := Node3D.new()
	hinge.position = top + Vector3(0, 0.03, -size.z / 2.0)
	whole.add_child(hinge)
	_box(Vector3(size.x, 0.05, size.z), Vector3(0, 0.025, size.z / 2.0), black, hinge)
	_box(Vector3(size.x * 0.5, 0.012, 0.05), Vector3(0, 0.055, size.z / 2.0), gold, hinge)  # A cross on the lid.
	_box(Vector3(0.05, 0.012, size.z * 0.6), Vector3(-size.x * 0.12, 0.055, size.z / 2.0), gold, hinge)
	_casket_lids[block] = hinge
	set_casket_lid(block, 0.0)


## How shut the casket's lid is: 0 propped wide open, 1 slammed shut.
func set_casket_lid(block: StageBlock, shut: float) -> void:
	var hinge: Node3D = _casket_lids.get(block)
	if hinge:
		hinge.rotation.x = lerpf(-1.9, 0.0, clampf(shut, 0.0, 1.0))


## The Chamber: a glass pod on a steel base, with a solid roof you can stand
## on. The glass door faces the ring; the name of whoever's waiting inside is
## on the front (block meta "entrant").
func _build_pod(block: StageBlock, top: Vector3, size: Vector3, whole: Node3D) -> void:
	var steel := Color(0.32, 0.34, 0.38)
	var floor_y := top.y - size.y
	_box(Vector3(size.x, 0.12, size.z), Vector3(top.x, floor_y + 0.06, top.z), steel, whole)
	_box(Vector3(size.x, 0.1, size.z), top + Vector3(0, -0.05, 0), steel, whole)
	for x in [-1, 1]:
		for z in [-1, 1]:
			_box(Vector3(0.07, size.y, 0.07), Vector3(top.x + x * (size.x / 2.0 - 0.035), floor_y + size.y / 2.0,
					top.z + z * (size.z / 2.0 - 0.035)), steel, whole)
	var glass := Color(0.6, 0.8, 0.95, 0.22)
	var panes := [  # [size, offset from the middle]
		[Vector3(size.x, size.y - 0.22, 0.02), Vector3(0, 0, -size.z / 2.0)],
		[Vector3(size.x, size.y - 0.22, 0.02), Vector3(0, 0, size.z / 2.0)],
		[Vector3(0.02, size.y - 0.22, size.z), Vector3(-size.x / 2.0, 0, 0)],
		[Vector3(0.02, size.y - 0.22, size.z), Vector3(size.x / 2.0, 0, 0)],
	]
	var toward_ring := signf(-top.x) if top.x != 0.0 else 1.0  # The ring's in the middle.
	var door: MeshInstance3D = null
	for pane in panes:
		var p := _box(pane[0], Vector3(top.x, floor_y + 0.12 + (size.y - 0.22) / 2.0, top.z) + pane[1], glass, whole)
		_see_through(p, glass.a)
		(p.mesh.material as StandardMaterial3D).metallic = 0.3
		if (pane[1] as Vector3).x * toward_ring > 0.0:
			door = p
	var light := _box(Vector3(size.x * 0.6, 0.03, size.z * 0.6), top + Vector3(0, -0.12, 0), Color(0.8, 0.9, 1.0), whole)
	_glow(light, Color(0.6, 0.8, 1.0), 1.5)
	var sign := Label3D.new()
	sign.text = String(block.get_meta("entrant", ""))
	sign.font_size = 36
	sign.pixel_size = 0.005
	sign.outline_size = 8
	sign.position = Vector3(top.x, floor_y + size.y * 0.75, top.z + size.z / 2.0 + 0.03)
	whole.add_child(sign)
	_pod_doors[block] = [door, sign]


## The Chamber: slide a pod's glass door up and out of the way.
func open_pod(block: StageBlock) -> void:
	var parts: Array = _pod_doors.get(block, [])
	if parts.is_empty():
		return
	var door: MeshInstance3D = parts[0]
	var tween := create_tween().set_parallel()
	if door:
		tween.tween_property(door, "position:y", door.position.y + block.thickness / PIXELS_PER_METER, 0.6)
	tween.tween_property(parts[1], "modulate:a", 0.0, 0.6)


## A sheet of chain link (see _chain_link_texture()), `size` in meters.
func _mesh_panel(size: Vector2, pos: Vector3, rot: Vector3, alpha: float, parent: Node) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = _chain_link_texture()
	m.albedo_color = Color(0.7, 0.72, 0.78, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(size.x / 0.25, size.y / 0.25, 1)
	m.metallic = 0.6
	m.roughness = 0.4
	quad.material = m
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.position = pos
	mesh.rotation = rot
	parent.add_child(mesh)
	return mesh


## A diamond chain-link pattern that tiles (wire on clear).
func _chain_link_texture() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in size:
		for t in 2:  # Two pixels thick.
			img.set_pixel(i, (i + t) % size, Color(1, 1, 1, 1))
			img.set_pixel(i, (size - 1 - i + t) % size, Color(1, 1, 1, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Show a chair, table or ladder that just dropped into the match. Tables
## and ladders are 3D models (they fold, lean and break); the weapons are
## pixel sprites.
func add_item_view(item: Item) -> void:
	if item.kind == Item.Kind.TABLE:
		var table := TableView.new()
		table.item = item
		table.fx = fx
		add_child(table)
	elif item.kind == Item.Kind.LADDER:
		var ladder := LadderView.new()
		ladder.item = item
		add_child(ladder)
	else:
		var view := ItemView.new()
		view.item = item
		add_child(view)


## Make the crowd jump (on a KO).
func cheer() -> void:
	_cheer = 1.0


## Finisher: drop the house lights, put one hot spotlight on `where` and set
## off the crowd's cameras for `seconds`. Call lights_up() when it's over.
func spotlight_on(where: Vector3, seconds: float) -> void:
	_flash_left = seconds
	var tween := create_tween()
	tween.tween_property(self, "_dim", 1.0, 0.25)
	spotlight.position = Vector3(where.x, 7, where.z + 1.5)


## The building goes up for a finisher's big moment (`strength` 0 to 1):
## the crowd jumps, cameras go off all round the stands at once and the
## lights flare.
func crowd_pop(strength: float = 1.0) -> void:
	_cheer = maxf(_cheer, strength)
	_pop = maxf(_pop, strength)
	if _crowd.is_empty():
		return
	for i in int(10 + 26 * strength):
		var fans: Sprite3D = _crowd[randi() % _crowd.size()]
		fx.camera_flash(fans.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(-0.1, 0.3), 0.1))


func lights_up() -> void:
	_flash_left = 0.0
	create_tween().tween_property(self, "_dim", 0.0, 0.5)


func _process(delta: float) -> void:
	_update_ropes()
	# Finishers: dim the house lights and pop camera flashes in the stands.
	_pop = maxf(_pop - delta * 2.2, 0.0)
	for light in _fill_energy:
		light.light_energy = _fill_energy[light] * (1.0 - 0.75 * _dim + 0.9 * _pop) * house_lights
	spotlight.light_energy = _spotlight_energy * (1.0 + 0.6 * _dim + 1.5 * _pop) * house_lights
	spotlight.spot_angle = lerpf(40.0, 24.0, _dim)
	if _dim < 0.01:
		spotlight.position = spotlight.position.lerp(Vector3(0, 7, 1.5), 1.0 - exp(-4.0 * delta))
	if _flash_left > 0.0 and not _crowd.is_empty():
		_flash_left -= delta
		_next_flash -= delta
		while _next_flash <= 0.0:
			_next_flash += randf_range(0.03, 0.12)
			var fans: Sprite3D = _crowd[randi() % _crowd.size()]
			fx.camera_flash(fans.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(-0.1, 0.3), 0.1))
	# Crowd bobs a little all the time, and jumps when someone gets KO'd.
	_cheer = maxf(_cheer - delta * 0.6, 0.0)
	# A cover: the crowd rises with the count, wilder the nearer it gets to 3.
	for w in camera.wrestlers:
		if w.state == Wrestler.State.PINNING:
			_cheer = maxf(_cheer, PIN_CHEER_START + (1.0 - PIN_CHEER_START) * w.hold_progress())
	var t := Time.get_ticks_msec() / 1000.0
	for i in _crowd.size():
		var row_bob := absf(sin(t * (2.0 + _cheer * 8.0) + i * 1.7)) * (0.03 + _cheer * 0.25)
		_crowd[i].position.y = _crowd[i].get_meta("base_y") + row_bob
	if crowd_signs:
		crowd_signs.excite = maxf(minf(_cheer * 1.5, 1.0), _dim)  # Signs go up on big moments.
	for block in _prop_views:
		var views: Array = _prop_views[block]
		if views.size() > 2:
			continue  # (It shows its own break: see _build_announce_table().)
		(views[0] as Node3D).visible = not block.broken
		(views[1] as Node3D).visible = block.broken
	if _briefcase:
		var hanging: bool = _briefcase.get_meta("hanging", true)
		_briefcase_view.position = to_3d(_briefcase.global_position) + Vector3(0, 0.18, 0)
		_briefcase_view.rotation.z = sin(t * 1.3) * 0.05 if hanging else 0.0  # Swings a little on its cable.
		_cable.visible = hanging


# ------------------------------------------------------------ building

## The ring's branding: gold trim round the top and bottom of the apron, the
## show's name on the front and the brand down each side (the back faces the
## stage, so nobody sees it).
func _brand_apron(center: Vector3, width: float, height: float, ring_depth: float) -> void:
	var gold := RingDesign.color("trim", Color(0.95, 0.75, 0.2))
	var top := center.y - 0.1
	var bottom := center.y - height + 0.04
	for y in [top, bottom]:
		_box(Vector3(width, 0.04, 0.01), Vector3(center.x, y, center.z + ring_depth / 2.0 + 0.005), gold)
		for side in [-1, 1]:
			_box(Vector3(0.01, 0.04, ring_depth), Vector3(center.x + side * (width / 2.0 + 0.005), y, center.z), gold)
	var front := show_title if show_title != "" else side_title
	var sides := side_title if side_title != "" else show_title
	if front != "":
		var title := _apron_text("ApronTitle", front, 64, 0.006)
		title.position = center + Vector3(0, -height / 2.0, ring_depth / 2.0 + 0.012)
	if sides != "":
		for side in [-1, 1]:
			var label := _apron_text("ApronSide" + ("Left" if side < 0 else "Right"), sides, 56, 0.0045)
			label.position = center + Vector3(side * (width / 2.0 + 0.012), -height / 2.0, 0)
			label.rotation.y = side * PI / 2.0


func _apron_text(node_name: String, text: String, font_size: int, pixel: float) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text.to_upper()
	label.font = UiStyle.TITLE_FONT
	label.font_size = font_size
	label.pixel_size = pixel
	label.outline_size = 10
	label.modulate = RingDesign.color("writing", Color(0.98, 0.9, 0.6))
	label.double_sided = false
	add_child(label)
	return label

func _build_ring(ring: StageBlock) -> void:
	var center := to_3d(ring.global_position)  # Top-middle of the mat.
	var width := ring.width / PIXELS_PER_METER
	var height := ring.thickness / PIXELS_PER_METER
	var rope_x := (ring.width / 2.0 - StageBlock.ROPE_INSET) / PIXELS_PER_METER
	var ring_depth := ring.depth / PIXELS_PER_METER  # Front to back.
	var post_z := ring_depth / 2.0 - StageBlock.ROPE_INSET / PIXELS_PER_METER

	_box(Vector3(width, 0.08, ring_depth), center + Vector3(0, -0.04, 0), RingDesign.color("mat", Color(0.7, 0.7, 0.75)))  # Mat.
	_box(Vector3(width - 0.02, height - 0.08, ring_depth - 0.02),
			center + Vector3(0, -0.08 - (height - 0.08) / 2.0, 0),
			RingDesign.color("apron", _venue.get("apron", Color(0.45, 0.12, 0.18))))  # Apron skirt (or your own ring's).
	if ring.width > 0.0:
		_brand_apron(center, width, height, ring_depth)

	var post_height := StageBlock.ROPE_HEIGHT / PIXELS_PER_METER + 0.1
	for x in [-rope_x, rope_x]:
		for z in [-post_z, post_z]:
			_cylinder(0.06, post_height, center + Vector3(x, post_height / 2.0, z), RingDesign.color("posts", Color(0.3, 0.3, 0.35)))
			_box(Vector3(0.14, 0.14, 0.14), center + Vector3(x, post_height - 0.05, z), RingDesign.color("pads", Color(0.95, 0.75, 0.2)))

	_rope_x = rope_x
	_rope_z = post_z
	_ring_center = center
	for side in [-1, 1]:  # Back and front ropes run left to right; side ropes front to back.
		for i in StageBlock.ROPE_HEIGHTS.size():
			var y: float = StageBlock.ROPE_HEIGHTS[i] / PIXELS_PER_METER
			_ropes.append([3 if side < 0 else 2, i, _rope_pieces(ring, i)])
			_ropes.append([1 if side < 0 else 0, i, _rope_pieces(ring, i)])
			if ring.barbed:
				_barbs(center + Vector3(-rope_x, y, side * post_z), Vector3(rope_x * 2.0, 0, 0), self)
				_barbs(center + Vector3(side * rope_x, y, -post_z), Vector3(0, 0, post_z * 2.0), self)
	_ropes_still = false
	_update_ropes()


## The short straight pieces one rope is drawn with (placed by _update_ropes()).
func _rope_pieces(ring: StageBlock, i: int) -> Array:
	var pieces := []
	for k in ROPE_PIECES:
		pieces.append(_cylinder(0.025, 1.0, Vector3.ZERO, _rope_color(ring, i)))
	return pieces


## How the ropes are bent right now, for the instant replay.
func rope_state() -> Array:
	if _ring == null:
		return []
	return [_ring.rope_sag.duplicate(), _ring.rope_sag_at.duplicate(), _ring.rope_shake]


## Bend the ropes as rope_state() saw them (the match is paused in a replay).
func show_rope_state(s: Array) -> void:
	if s.size() < 3 or _ring == null:
		return
	_ring.rope_sag.assign(s[0])
	_ring.rope_sag_at.assign(s[1])
	_ring.rope_shake = s[2]
	_ropes_still = false
	_update_ropes()


## Bend the ropes: pushed out where someone leans on them (or springs off
## them), twanging back, and wobbling after a hit.
func _update_ropes() -> void:
	if _ring == null or _ropes.is_empty():
		return
	var moving := _ring.rope_shake > 0.0
	for i in 4:
		moving = moving or _ring.rope_sag[i] != 0.0
	if not moving and _ropes_still:
		return
	_ropes_still = not moving
	var wobble := sin(Time.get_ticks_msec() / 25.0) * 0.08 * _ring.rope_shake
	for rope in _ropes:
		var side: int = rope[0]
		# The top rope gives the most; the bottom one hardly moves.
		var give: float = [0.45, 0.8, 1.0][rope[1]]
		var y: float = StageBlock.ROPE_HEIGHTS[rope[1]] / PIXELS_PER_METER
		var sag: float = _ring.rope_sag[side] / PIXELS_PER_METER * give
		var at: float = _ring.rope_sag_at[side]
		var out: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][side]  # (+z is toward the camera.)
		var points: Array[Vector3] = []
		for k in ROPE_PIECES + 1:
			var u := lerpf(-1.0, 1.0, float(k) / ROPE_PIECES)
			# Pinned at the posts, pulled to a point where it's pushed (a rope
			# under a load is a V), rounded off a little.
			var v := (u + 1.0) / (at + 1.0) if u < at else (1.0 - u) / (1.0 - at)
			var bend := sin(clampf(v, 0.0, 1.0) * PI / 2.0) * sag + sin((u + 1.0) * PI / 2.0) * wobble
			var p := Vector3(u * _rope_x, y, (_rope_z if side == 2 else -_rope_z)) if side >= 2 \
					else Vector3((_rope_x if side == 0 else -_rope_x), y, u * _rope_z)
			points.append(_ring_center + p + out * bend + Vector3.DOWN * maxf(bend, 0.0) * 0.25)
		var pieces: Array = rope[2]
		for k in ROPE_PIECES:
			var a := points[k]
			var b := points[k + 1]
			var along := b - a
			var across := along.cross(Vector3.UP).normalized()
			(pieces[k] as Node3D).transform = Transform3D(Basis(across, along, across.cross(along.normalized())), (a + b) / 2.0)


## Barbed Wire match: the ropes are dull grey wire instead of red, white and
## blue (or your own ring's colors, RingDesign).
func _rope_color(ring: StageBlock, i: int) -> Color:
	if ring.barbed:
		return Color(0.42, 0.43, 0.47)
	return RingDesign.color(RingDesign.ROPES[i % RingDesign.ROPES.size()], ROPE_COLORS[i % ROPE_COLORS.size()])


## Little silver barbs all along a wired rope, from `from` along `length`.
func _barbs(from: Vector3, length: Vector3, parent: Node3D) -> void:
	var steps := int(length.length() / 0.12)
	for k in steps:
		var barb := _box(Vector3(0.07, 0.012, 0.012), from + length * (k + 0.5) / steps, Color(0.8, 0.82, 0.86), parent)
		barb.rotation = Vector3(0.0, PI / 2.0 if length.x != 0.0 else 0.0, PI / 4.0 if k % 2 == 0 else -PI / 4.0)


func _build_floor(ringside_floor: StageBlock) -> void:
	var top := to_3d(ringside_floor.global_position)
	var width := ringside_floor.width / PIXELS_PER_METER
	var floor_depth := ringside_floor.depth / PIXELS_PER_METER
	_box(Vector3(width, 0.2, floor_depth), top + Vector3(0, -0.1, 0), Color(0.22, 0.22, 0.28))
	# Blue padded mats inside the barricades.
	var inner := Rect2(_walls.position / PIXELS_PER_METER, _walls.size / PIXELS_PER_METER)
	var mid := Vector3((inner.get_center().x - ORIGIN_2D.x / PIXELS_PER_METER), top.y, inner.get_center().y)
	_box(Vector3(inner.size.x, 0.03, inner.size.y), mid + Vector3(0, 0.015, 0), Color(0.15, 0.22, 0.45))
	# Barricades all the way round (see Wrestler.walls): steel crowd fences
	# on padded black bases. The front one is low and see-through, so it
	# doesn't get in the camera's way.
	var fence := Color(0.5, 0.52, 0.58)
	var x0 := inner.position.x - ORIGIN_2D.x / PIXELS_PER_METER
	var x1 := inner.end.x - ORIGIN_2D.x / PIXELS_PER_METER
	for z in [inner.position.y - 0.08, inner.end.y + 0.08]:
		var front: bool = z > 0.0
		var h := 0.5 if front else 1.0
		if front or _ring == null or _ring.width <= 0.0:
			var panel := _box(Vector3(inner.size.x + 0.16, h, 0.06), Vector3(mid.x, top.y + h / 2.0, z), fence)
			if front:
				_see_through(panel, 0.35)
			_box(Vector3(inner.size.x + 0.16, 0.12, 0.1), Vector3(mid.x, top.y + h, z), Color(0.08, 0.08, 0.1))
			continue
		# The back one has a gate in it, where the runway comes in.
		var gap_x := (_ring.global_position.x - ORIGIN_2D.x) / PIXELS_PER_METER
		var gap := RUNWAY_HALF_WIDTH / PIXELS_PER_METER
		for span in [Vector2(x0 - 0.08, gap_x - gap), Vector2(gap_x + gap, x1 + 0.08)]:
			var length: float = span.y - span.x
			var cx: float = (span.x + span.y) / 2.0
			_box(Vector3(length, h, 0.06), Vector3(cx, top.y + h / 2.0, z), fence)
			_box(Vector3(length, 0.12, 0.1), Vector3(cx, top.y + h, z), Color(0.08, 0.08, 0.1))
		entrance_gate = Node3D.new()  # Slides open behind the left-hand panel.
		entrance_gate.name = "EntranceGate"
		entrance_gate.position = Vector3(gap_x - gap, top.y, z - 0.07)
		add_child(entrance_gate)
		_box(Vector3(gap * 2.0, h * 0.9, 0.05), Vector3(gap, h * 0.45 + 0.03, 0), fence.darkened(0.15), entrance_gate)
		_box(Vector3(gap * 2.0, 0.08, 0.08), Vector3(gap, h * 0.9, 0), Color(0.95, 0.75, 0.2), entrance_gate)
	for x in [x0 - 0.08, x1 + 0.08]:
		_box(Vector3(0.06, 1.0, inner.size.y), Vector3(x, top.y + 0.5, mid.z), fence)
		_box(Vector3(0.1, 0.12, inner.size.y + 0.16), Vector3(x, top.y + 1.0, mid.z), Color(0.08, 0.08, 0.1))
	# The way out from the back (see Entrance), when there's a ring to walk to.
	if _ring and _ring.width > 0.0:
		_build_runway(top.y, inner.position.y - 0.08)
	# The arena floor beyond the barricades, where the crowd sits.
	_box(Vector3(60.0, 0.2, 40.0), Vector3(0, top.y - 0.3, 0), _venue.get("floor", Color(0.07, 0.065, 0.09)))


## A prop at ringside (the announce table) or backstage (crates, road
## cases...), from its StageBlock. Most have a whole and a broken look; the
## announce table caves in for real (see _build_announce_table()).
func _build_prop(block: StageBlock) -> void:
	var whole := Node3D.new()
	var broken := Node3D.new()
	add_child(whole)
	add_child(broken)
	_prop_views[block] = [whole, broken]
	if block.kind == "roof":
		_hoisted.append_array([whole, broken])
	var top := to_3d(block.global_position, block.depth_center)
	var size := Vector3(block.width, block.thickness, block.depth) / PIXELS_PER_METER
	var debris := {"announce_table": [Color(0.12, 0.16, 0.4), Color(0.12, 0.12, 0.14), Color(0.95, 0.75, 0.2), Color(0.05, 0.05, 0.06)],
			"crate": [Color(0.62, 0.45, 0.26), Color(0.4, 0.29, 0.17)]}
	if debris.has(block.kind):
		# Through it: the bits fly (and stay on the floor), like the tables. See Splinters.
		block.broke.connect(func():
			var floor_y := top.y - size.y
			fx.table_break(top, 1.0)
			Splinters.burst(self, top, size, debris[block.kind], floor_y, 1.0, 16))
	match block.kind:
		"announce_table":
			_build_announce_table(block, top, size, whole)
		"crate":
			# Planks with a darker frame. Broken: a pile of planks.
			var wood := Color(0.62, 0.45, 0.26)
			_box(size, top + Vector3(0, -size.y / 2.0, 0), wood, whole)
			for y in [0.0, -size.y + 0.05]:
				_box(Vector3(size.x + 0.01, 0.06, size.z + 0.01), top + Vector3(0, y - 0.03, 0), wood.darkened(0.35), whole)
			for x in [-size.x / 2.0, size.x / 2.0]:
				_box(Vector3(0.06, size.y, size.z + 0.01), top + Vector3(x, -size.y / 2.0, 0), wood.darkened(0.35), whole)
			var stencil := Label3D.new()
			stencil.text = "FRAGILE"
			stencil.font_size = 40
			stencil.pixel_size = 0.004
			stencil.modulate = Color(0.25, 0.1, 0.05)
			stencil.position = top + Vector3(0, -size.y / 2.0, size.z / 2.0 + 0.01)
			whole.add_child(stencil)
			var floor_y := top.y - size.y
			for i in 6:
				var plank := _box(Vector3(size.x * 0.9, 0.04, 0.12), Vector3(top.x + randf_range(-0.3, 0.3),
						floor_y + 0.03 + i * 0.03, top.z + randf_range(-0.3, 0.3)), wood if i % 2 else wood.darkened(0.2), broken)
				plank.rotation = Vector3(randf_range(-0.2, 0.2), randf_range(0, PI), randf_range(-0.3, 0.3))
		"casket":
			_build_casket(block, top, size, whole)
		"pod":
			_build_pod(block, top, size, whole)
		"steps":
			# One tread of the steel ring steps (main.gd stacks three).
			var steel := Color(0.55, 0.56, 0.6)
			_box(Vector3(size.x, size.y - 0.04, size.z), top + Vector3(0, -size.y / 2.0 - 0.02, 0), steel, whole)
			_box(Vector3(size.x, 0.04, size.z), top + Vector3(0, -0.02, 0), Color(0.12, 0.12, 0.14), whole)  # Rubber tread.
			for x in [-1, 1]:
				_box(Vector3(0.03, size.y, size.z + 0.01), top + Vector3(x * (size.x / 2.0 - 0.015), -size.y / 2.0, 0),
						steel.darkened(0.3), whole)
		"road_case":
			# Black flight cases with steel corners, stacked up.
			var layers := maxi(1, roundi(size.y / 0.75))
			for i in layers:
				var h := size.y / layers
				var y := top.y - size.y + h * (i + 0.5)
				_box(Vector3(size.x - i * 0.08, h - 0.02, size.z), Vector3(top.x, y, top.z), Color(0.08, 0.08, 0.09), whole)
				for x in [-1, 1]:
					_box(Vector3(0.06, h - 0.02, size.z + 0.02), Vector3(top.x + x * (size.x - i * 0.08) / 2.0, y, top.z),
							Color(0.6, 0.62, 0.66), whole)
				_box(Vector3(0.2, 0.05, 0.02), Vector3(top.x, y, top.z + size.z / 2.0 + 0.01), Color(0.6, 0.62, 0.66), whole)
		"roof":
			# A panel of the shed roof: chain link on a steel frame. Broken:
			# a ragged hole with a flap of mesh hanging down into it.
			var steel := Color(0.3, 0.32, 0.36)
			_mesh_panel(Vector2(size.x, size.z), top, Vector3(-PI / 2.0, 0, 0), 0.6, whole)
			_see_through(_box(Vector3(size.x, 0.02, size.z), top + Vector3(0, -0.015, 0), Color(0.4, 0.4, 0.46), whole), 0.2)
			for x in [-size.x / 2.0, size.x / 2.0]:
				_see_through(_box(Vector3(0.04, 0.04, size.z), top + Vector3(x, -0.02, 0), steel, whole), 0.5)
			var flap := _mesh_panel(Vector2(size.x * 0.8, size.z * 0.35), top + Vector3(0, -size.z * 0.17, -size.z / 2.0 + 0.05),
					Vector3(-0.3, 0, 0), 0.6, broken)
			flap.rotation.z = 0.15
		_:
			if not StreetSet.build_prop(block.kind, top, size, whole):
				_box(size, top + Vector3(0, -size.y / 2.0, 0), block.side_color, whole)


## No Holds Barred: the corridor out the back, off to one side of the arena
## (`walls` is where it is, x and depth, in 2D), for when the fight spills
## through the gate. The arena's lights stay as they are.
func add_backstage_area(floor_y: float, walls: Rect2) -> void:
	_build_backstage(to_3d(Vector2(0, floor_y)).y, walls, false)


## Backstage: a concrete corridor with brick walls, hanging strip lights,
## doors and signs (and no ring). `walls` is the corridor (2D x and depth);
## `dim` turns the arena lights down (Backstage Brawl: nothing else to see).
func _build_backstage(floor_top: float, walls: Rect2, dim: bool) -> void:
	var top := Vector3(0, floor_top, 0)
	var inner := Rect2(walls.position / PIXELS_PER_METER, walls.size / PIXELS_PER_METER)
	var mid := Vector3(inner.get_center().x - ORIGIN_2D.x / PIXELS_PER_METER, top.y, inner.get_center().y)
	var height := 4.0
	_box(Vector3(inner.size.x + 2.0, 0.2, inner.size.y + 4.0), mid + Vector3(0, -0.1, 1.0), Color(0.36, 0.36, 0.37))  # Concrete.
	# Yellow safety lines along the floor.
	for z in [inner.position.y + 0.5, inner.end.y - 0.5]:
		_box(Vector3(inner.size.x - 0.4, 0.01, 0.08), Vector3(mid.x, top.y + 0.005, z), Color(0.85, 0.7, 0.1))
	var brick := Color(0.42, 0.22, 0.18)
	_box(Vector3(inner.size.x + 0.4, height, 0.3), Vector3(mid.x, top.y + height / 2.0, inner.position.y - 0.15), brick)
	for x in [inner.position.x - ORIGIN_2D.x / PIXELS_PER_METER - 0.15, inner.end.x - ORIGIN_2D.x / PIXELS_PER_METER + 0.15]:
		_box(Vector3(0.3, height, inner.size.y + 0.3), Vector3(x, top.y + height / 2.0, mid.z), brick.darkened(0.2))
	# Mortar lines on the back wall.
	for i in 12:
		_box(Vector3(inner.size.x + 0.4, 0.02, 0.01), Vector3(mid.x, top.y + 0.3 + i * 0.32, inner.position.y + 0.005), brick.darkened(0.4))
	# Pipes along the top of the back wall.
	for i in 2:
		var pipe := _cylinder(0.06 + i * 0.03, inner.size.x, Vector3(mid.x, top.y + 3.3 + i * 0.2, inner.position.y + 0.15),
				Color(0.45, 0.47, 0.5))
		pipe.rotation.z = PI / 2.0
	# Doors with signs, and the curtain to the arena (the way out to the ring).
	var doors := [[-3.2, "LOCKER ROOM", Color(0.25, 0.3, 0.38)], [1.0, "CATERING", Color(0.3, 0.28, 0.25)],
			[4.2, "ARENA  >>", Color(0.05, 0.05, 0.06)]]
	for d in doors:
		var x: float = mid.x + d[0]
		_box(Vector3(1.2, 2.0, 0.06), Vector3(x, top.y + 1.0, inner.position.y + 0.03), d[2])
		var sign := Label3D.new()
		sign.text = d[1]
		sign.font_size = 48
		sign.pixel_size = 0.005
		sign.outline_size = 8
		sign.modulate = Color(1.0, 0.95, 0.8)
		sign.position = Vector3(x, top.y + 2.2, inner.position.y + 0.07)
		add_child(sign)
	# Strip lights hanging from the ceiling, and a cool light to see by.
	for x in [mid.x - 4.0, mid.x, mid.x + 4.0]:
		var lamp := _box(Vector3(1.4, 0.06, 0.18), Vector3(x, top.y + 3.6, mid.z - 0.5), Color(0.9, 0.95, 1.0))
		(lamp.mesh.material as StandardMaterial3D).emission_enabled = true
		(lamp.mesh.material as StandardMaterial3D).emission = Color(0.9, 0.95, 1.0)
		var light := OmniLight3D.new()
		light.position = Vector3(x, top.y + 3.3, mid.z)
		light.light_color = Color(0.85, 0.92, 1.0)
		light.light_energy = 1.4
		light.omni_range = 7.0
		add_child(light)
	for n in ["CrowdLight", "WarmFill", "CoolFill"] if dim else []:
		var l := get_node_or_null(n) as Light3D
		if l:
			l.light_energy *= 0.4


## Story mode: the back street, lit by streetlamps and moonlight.
func _build_street(ringside_floor: StageBlock) -> void:
	var street_set := StreetSet.new()
	street_set.name = "Street"
	add_child(street_set)
	var inner := Rect2(_walls.position / PIXELS_PER_METER, _walls.size / PIXELS_PER_METER)
	street_set.build(to_3d(ringside_floor.global_position).y, inner, ORIGIN_2D.x / PIXELS_PER_METER)
	var spot := get_node_or_null("RingSpotlight") as SpotLight3D
	if spot:  # Moonlight instead of the ring lights.
		spot.light_color = Color(0.55, 0.65, 1.0)
		spot.light_energy = 0.6
	for n in ["WarmFill", "CoolFill", "CrowdLight"]:
		var l := get_node_or_null(n) as Light3D
		if l:
			l.light_energy *= 0.3
	var env := ($WorldEnvironment as WorldEnvironment).environment.duplicate() as Environment
	env.background_color = Color(0.02, 0.03, 0.07)
	env.ambient_light_color = Color(0.3, 0.35, 0.6)
	env.fog_light_color = Color(0.06, 0.07, 0.14)
	$WorldEnvironment.environment = env


## A puff of white from a fire extinguisher, in front of `w`.
func spray_cloud(w: Wrestler) -> void:
	puff_cloud(w.global_position + Vector2(w.facing * 30.0, -70.0), w.depth, w.facing)


## A white cloud from `at` (2D, at that depth), blowing out toward `dir`
## (a manager's handful of salt, an extinguisher).
func puff_cloud(at: Vector2, at_depth: float, dir: int) -> void:
	for i in 7:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.25
		sphere.height = 0.5
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.95, 1.0, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sphere.material = m
		puff.mesh = sphere
		var start := to_3d(at, at_depth)
		puff.position = start
		add_child(puff)
		var end := start + Vector3(dir * (0.4 + i * 0.22), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		var tween := create_tween().set_parallel()
		tween.tween_property(puff, "position", end, 0.5).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "scale", Vector3.ONE * (1.5 + i * 0.25), 0.9)
		tween.tween_property(m, "albedo_color:a", 0.0, 0.9).set_delay(0.2)
		tween.chain().tween_callback(puff.queue_free)


func _build_crowd(ringside_floor: StageBlock) -> void:
	if crowd_texture == null:
		return
	var top := to_3d(ringside_floor.global_position)
	var rows := int(_venue.get("rows", crowd_rows))
	var side_rows := int(_venue.get("side_rows", crowd_rows - 1))
	var half_x: float = _venue.get("half_x", 9.0)
	var fill: float = _venue.get("fill", 1.0)
	var strip_width := crowd_texture.get_width() * 0.02
	var piece := 64.0 * 0.02  # One bunch of fans from the strip (a quarter of it).
	for row in rows:
		var z := _walls.position.y / PIXELS_PER_METER - 0.6 - row * 0.9
		var y := top.y + 0.4 + row * 0.45
		_add_back_stand(half_x, y, z, row)
		var x := -half_x + (row % 2) * 0.7
		while x < half_x:
			if fill >= 1.0:  # Packed: whole strips.
				if not _runway_gap(x, x + strip_width):
					_add_fans(Vector3(x + strip_width / 2.0, y, z), -1, row)
				x += strip_width
				continue
			if not _runway_gap(x, x + piece) and randf() < fill:  # Here and there.
				_add_fans(Vector3(x + piece / 2.0, y, z), randi_range(0, 3), row)
			x += piece
	# Stands along both sides too, rising away from the barricades.
	var side_x := (_walls.end.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var z0 := _walls.position.y / PIXELS_PER_METER
	var z1 := _walls.end.y / PIXELS_PER_METER
	for side in [-1, 1]:
		for row in side_rows:
			var x: float = side * (side_x + 0.9 + row * 0.75)
			var y := top.y + 0.4 + row * 0.45
			_stands.append({"center": Vector3(x, y, (z0 + z1) / 2.0), "size": Vector3(0.75, 0, z1 - z0), "row": row + 1})
			var z := z0 + 0.4 + (row % 2) * 0.35
			while z < z1:
				if randf() < fill:
					_add_fans(Vector3(x, y, z), randi_range(0, 3), row + 1)
				z += 0.7
		if not _venue.get("upper", false):
			continue
		# An upper deck over the side stands, past a balcony.
		var deck_x: float = side_x + 0.9 + side_rows * 0.75 + 0.6
		var deck_y := top.y + 0.4 + side_rows * 0.45 + 2.4
		_box(Vector3(0.4, 0.8, z1 - z0 + 4.0), Vector3(side * deck_x, deck_y - 0.6, (z0 + z1) / 2.0), Color(0.05, 0.05, 0.08))
		var band := _box(Vector3(0.05, 0.12, z1 - z0 + 4.0), Vector3(side * (deck_x - 0.21), deck_y - 0.5, (z0 + z1) / 2.0),
				Color(0.4, 0.5, 1.0))
		_glow(band, Color(0.3, 0.45, 1.0), 1.5)
		for row in int(_venue.get("upper_rows", 5)):
			var x: float = side * (deck_x + 0.6 + row * 0.75)
			var y := deck_y + row * 0.5
			_stands.append({"center": Vector3(x, y, (z0 + z1) / 2.0), "size": Vector3(0.75, 0, z1 - z0 + 4.0), "row": 3})
			var z := z0 - 2.0 + 0.4 + (row % 2) * 0.35
			while z < z1 + 2.0:
				var fans := _add_fans(Vector3(x, y, z), randi_range(0, 3), mini(row + 3, 6))
				fans.set_meta("upper", true)
				z += 0.7


## A row of seats behind the ring, from -`half_x` to `half_x`, split where the runway comes through.
func _add_back_stand(half_x: float, y: float, z: float, row: int) -> void:
	if _ring == null or _ring.width <= 0.0:
		_stands.append({"center": Vector3(0, y, z), "size": Vector3(half_x * 2.0, 0, 0.9), "row": row})
		return
	var rx := (_ring.global_position.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var gap := RUNWAY_HALF_WIDTH / PIXELS_PER_METER + 0.3
	for span in [Vector2(-half_x, rx - gap), Vector2(rx + gap, half_x)]:
		_stands.append({"center": Vector3((span.x + span.y) / 2.0, y, z), "size": Vector3(span.y - span.x, 0, 0.9), "row": row})


## One bunch of fans (a Sprite3D of the crowd strip): `region` picks a
## quarter of it (-1 = the whole strip). Further back rows are darker.
func _add_fans(pos: Vector3, region: int, row: int) -> Sprite3D:
	var fans := Sprite3D.new()
	fans.texture = crowd_texture
	if region >= 0:
		fans.region_enabled = true
		fans.region_rect = Rect2(region * 64, 0, 64, crowd_texture.get_height())
	fans.pixel_size = 0.02
	fans.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fans.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	fans.modulate = Color(1, 1, 1).darkened(minf(0.15 + row * 0.12, 0.8))  # Back rows in the dark.
	fans.position = pos
	fans.set_meta("base_y", pos.y)
	add_child(fans)
	_crowd.append(fans)
	_crowd_row.append(row)
	return fans


## Everything else round the stands (scripts/venue.gd), and the venue's
## lights and sky.
func _build_venue(ringside_floor: StageBlock) -> void:
	var top := to_3d(ringside_floor.global_position)
	var inner := Rect2(_walls.position / PIXELS_PER_METER, _walls.size / PIXELS_PER_METER)
	inner.position.x -= ORIGIN_2D.x / PIXELS_PER_METER
	venue_set = Venue.new()
	venue_set.name = "Venue"
	add_child(venue_set)
	venue_set.build(venue, top.y - 0.2, inner, _stands, TUNNEL_DEPTH / PIXELS_PER_METER - 0.35)
	var lights: Dictionary = _venue.get("lights", {})
	spotlight.light_energy *= float(lights.get("spot", 1.0))
	for pair in [["WarmFill", "warm"], ["CoolFill", "cool"], ["CrowdLight", "crowd"]]:
		var l := get_node_or_null(pair[0]) as Light3D
		if l:
			l.light_energy *= float(lights.get(pair[1], 1.0))
	if venue == "tv":
		return  # The scene's own sky.
	var env := ($WorldEnvironment as WorldEnvironment).environment.duplicate() as Environment
	env.background_color = _venue["sky"]
	env.ambient_light_color = _venue["ambient"]
	env.ambient_light_energy = _venue["ambient_energy"]
	env.fog_enabled = float(_venue["fog"]) > 0.0
	env.fog_density = _venue["fog"]
	env.fog_light_color = (_venue["sky"] as Color).lightened(0.08)
	$WorldEnvironment.environment = env


## Does a strip of the back stands from `x0` to `x1` (3D) sit on the runway?
func _runway_gap(x0: float, x1: float) -> bool:
	if _ring == null or _ring.width <= 0.0:
		return false
	var rx := (_ring.global_position.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var half := RUNWAY_HALF_WIDTH / PIXELS_PER_METER + 0.3
	return x1 > rx - half and x0 < rx + half


## The stage behind the back stands, with the tunnel in it and a big screen
## over it, and the runway from there to the gate (at `gate_z`, 3D).
func _build_runway(floor_y: float, gate_z: float) -> void:
	var rx := (_ring.global_position.x - ORIGIN_2D.x) / PIXELS_PER_METER
	var half := RUNWAY_HALF_WIDTH / PIXELS_PER_METER
	var deck_y := floor_y + RUNWAY_HEIGHT / PIXELS_PER_METER
	var tunnel_z := TUNNEL_DEPTH / PIXELS_PER_METER
	var ramp_z := gate_z - RAMP_LENGTH / PIXELS_PER_METER  # Where the deck ends and the slope begins.
	var deck_len := ramp_z - tunnel_z
	var black := Color(0.06, 0.06, 0.08)
	_box(Vector3(half * 2.0, deck_y - floor_y, deck_len), Vector3(rx, (floor_y + deck_y) / 2.0, tunnel_z + deck_len / 2.0), black)
	_box(Vector3(half * 2.0 - 0.06, 0.02, deck_len), Vector3(rx, deck_y + 0.01, tunnel_z + deck_len / 2.0), Color(0.2, 0.2, 0.26))
	var ramp_len := Vector2(ramp_z - gate_z, deck_y - floor_y).length()
	var ramp := _box(Vector3(half * 2.0 - 0.06, 0.04, ramp_len), Vector3(rx, (floor_y + deck_y) / 2.0, (ramp_z + gate_z) / 2.0),
			Color(0.2, 0.2, 0.26))
	ramp.rotation.x = atan2(deck_y - floor_y, gate_z - ramp_z)
	# Light strips down both edges.
	for side in [-1, 1]:
		var strip := _box(Vector3(0.05, 0.05, deck_len), Vector3(rx + side * (half - 0.03), deck_y + 0.025, tunnel_z + deck_len / 2.0),
				Color(0.9, 0.8, 0.5))
		_glow(strip, Color(0.9, 0.75, 0.4), 1.5)
	# The stage wall, the tunnel mouth (dark inside) in a lit frame, and the screen.
	var wall_z := tunnel_z - 0.35
	var stage: Array = _venue.get("stage", [20.0, 6.0, Color(0.04, 0.04, 0.06)])
	_box(Vector3(stage[0], stage[1], 0.3), Vector3(rx, floor_y + stage[1] / 2.0, wall_z), stage[2])
	_box(Vector3(half * 2.0 + 0.4, 2.7, 0.05), Vector3(rx, deck_y + 1.35, wall_z + 0.17), Color(0.0, 0.0, 0.0))
	for side in [-1, 1]:
		var post := _box(Vector3(0.14, 2.8, 0.14), Vector3(rx + side * (half + 0.27), deck_y + 1.4, wall_z + 0.2), Color(0.9, 0.8, 0.5))
		_glow(post, Color(0.9, 0.75, 0.4), 2.0)
	var lintel := _box(Vector3(half * 2.0 + 0.68, 0.14, 0.14), Vector3(rx, deck_y + 2.8, wall_z + 0.2), Color(0.9, 0.8, 0.5))
	_glow(lintel, Color(0.9, 0.75, 0.4), 2.0)
	var screen_size: Vector2 = _venue.get("screen", Vector2(5.0, 2.2))
	if screen_size == Vector2.ZERO:
		return  # No big screen in a gym.
	var screen_y := deck_y + 3.2 + screen_size.y / 2.0
	var screen := _box(Vector3(screen_size.x, screen_size.y, 0.05), Vector3(rx, screen_y, wall_z + 0.17), Color(0.1, 0.12, 0.2))
	screen.name = "TunnelScreen"
	tunnel_screen = screen.mesh.material as StandardMaterial3D
	_glow(screen, Color(0.15, 0.2, 0.4), 1.0)
	if show_title != "":  # The show's name over the screen.
		var title := Label3D.new()
		title.name = "StageTitle"
		title.text = show_title.to_upper()
		title.font_size = 96
		title.pixel_size = 0.006 * screen_size.x / 5.0
		title.outline_size = 12
		title.modulate = Color(1.0, 0.92, 0.6)
		title.position = Vector3(rx, screen_y + screen_size.y / 2.0 + 0.3 * screen_size.x / 5.0, wall_z + 0.2)
		add_child(title)


func _glow(node: MeshInstance3D, color: Color, energy: float) -> void:
	var m := node.mesh.material as StandardMaterial3D
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy


## Haul the cage (or Satan's Shed) up into the rafters, or lower it back
## down, over `seconds`: the entrances happen with it out of the way.
func hoist(up: bool, seconds := 0.0) -> void:
	for node in _hoisted:
		if not node.has_meta("rest_y"):
			node.set_meta("rest_y", node.position.y)
		var y: float = node.get_meta("rest_y") + (8.0 if up else 0.0)
		if seconds <= 0.0:
			node.position.y = y
		else:
			create_tween().tween_property(node, "position:y", y, seconds).set_trans(Tween.TRANS_SINE)


## The back barricade, where the runway comes in through the gate (2D depth).
func gate_depth() -> float:
	return _walls.position.y


## Slide the gate in the back barricade open (or shut).
func open_gate(open: bool, seconds := 0.4) -> void:
	if entrance_gate:
		if not entrance_gate.has_meta("rest_x"):
			entrance_gate.set_meta("rest_x", entrance_gate.position.x)
		var x: float = entrance_gate.get_meta("rest_x") - (RUNWAY_HALF_WIDTH * 2.0 / PIXELS_PER_METER if open else 0.0)
		if seconds <= 0.0:
			entrance_gate.position.x = x
		else:
			create_tween().tween_property(entrance_gate, "position:x", x, seconds)


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


## The announce table: a long desk with a skirt, a gold stripe, two monitors
## on top and the commentators' chairs. Each half is hinged at its outer
## bottom edge, so when someone goes through it the middle caves in to the
## floor in a V, the monitors fly off and the chairs go over (with the
## splinters, see _build_prop()). It all stays like that.
func _build_announce_table(block: StageBlock, top: Vector3, size: Vector3, whole: Node3D) -> void:
	var long_x := size.x >= size.z  # Which way the table runs.
	var along := size.x if long_x else size.z
	var floor_y := top.y - size.y
	var axis := Vector3.RIGHT if long_x else Vector3.BACK  # Along the table.
	var halves: Array[Node3D] = []
	var flying: Array[Node3D] = []
	var chairs: Array[Node3D] = []
	for i in [-1, 1]:
		var half := Node3D.new()
		half.position = Vector3(top.x, floor_y, top.z) + axis * (i * along / 2.0)
		whole.add_child(half)
		halves.append(half)
		var mid: Vector3 = -axis * (i * along / 4.0)  # The middle of this half, from its hinge.
		var cross: Vector3 = Vector3(along / 2.0, 0, 0) if long_x else Vector3(0, 0, along / 2.0)
		var deep: Vector3 = Vector3(0, 0, size.z) if long_x else Vector3(size.x, 0, 0)
		var top_box := _box(cross + deep + Vector3(0, 0.06, 0), mid + Vector3(0, size.y - 0.03, 0), Color(0.12, 0.12, 0.14), half)
		top_box.name = "Top"
		var skirt := _box(cross - axis * 0.02 + deep - (deep.normalized() * 0.04) + Vector3(0, size.y - 0.06, 0),
				mid + Vector3(0, (size.y - 0.06) / 2.0, 0), Color(0.12, 0.16, 0.4), half)
		skirt.name = "Skirt"
		_box(cross + deep + deep.normalized() * 0.005 + Vector3(0, 0.05, 0), mid + Vector3(0, size.y - 0.15, 0), Color(0.95, 0.75, 0.2), half)
		# The broken edge in the middle: hidden inside the desk until it snaps,
		# then jagged bits of the top and the skirt stick out of the break.
		for j in 4:
			var shard := _box(Vector3(0.05, 0.04, 0.12 + j * 0.05) if long_x else Vector3(0.12 + j * 0.05, 0.04, 0.05),
					-axis * (i * (along / 2.0 - 0.06)) + Vector3(0, size.y - 0.04 - j * 0.12, 0)
					+ (Vector3(0, 0, (j - 1.5) * size.z / 4.5) if long_x else Vector3((j - 1.5) * size.x / 4.5, 0, 0)),
					Color(0.12, 0.12, 0.14) if j == 0 else Color(0.12, 0.16, 0.4), half)
			shard.rotation = Vector3(0.4 * (j - 1.5), 0.3 * j, -i * (0.5 + 0.2 * j))
		# A monitor at each seat, facing the ring. It flies off when the table goes.
		var monitor := Node3D.new()
		monitor.position = Vector3(top.x, top.y, top.z) + axis * (i * along / 4.0)
		whole.add_child(monitor)
		flying.append(monitor)
		_box(Vector3(0.36, 0.24, 0.04) if long_x else Vector3(0.04, 0.24, 0.36), Vector3(0, 0.14, 0), Color(0.05, 0.05, 0.06), monitor)
		var glow := _box(Vector3(0.3, 0.18, 0.045) if long_x else Vector3(0.045, 0.18, 0.3), Vector3(0, 0.15, 0), Color(0.3, 0.6, 0.9), monitor)
		(glow.mesh.material as StandardMaterial3D).emission_enabled = true
		(glow.mesh.material as StandardMaterial3D).emission = Color(0.2, 0.45, 0.8)
		# The commentators' chairs: on the ring side at the front table, so
		# they sit facing the camera (see Commentators).
		var back: Vector3 = Vector3(0, 0, -signf(top.z) * (size.z / 2.0 + 0.3)) if long_x \
				else Vector3(signf(top.x) * (size.x / 2.0 + 0.3), 0, 0)
		var chair := Node3D.new()
		chair.position = Vector3(top.x, floor_y, top.z) + axis * (i * along / 4.0) + back
		whole.add_child(chair)
		chairs.append(chair)
		_box(Vector3(0.4, 0.06, 0.4), Vector3(0, 0.45, 0), Color(0.1, 0.1, 0.1), chair)
		_box(Vector3(0.06, 0.45, 0.06), Vector3(0, 0.22, 0), Color(0.2, 0.2, 0.22), chair)
	# (No self-shadowing: tipped over, the long flat boxes striped themselves.)
	for half in halves:
		for mesh in half.get_children():
			(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.broke.connect(func():
		var t := create_tween().set_parallel()
		for k in 2:
			var i: int = -1 if k == 0 else 1
			# The middle drops: each half tips in on its outer edge and crumples.
			var tip := Basis(axis.cross(Vector3.UP).normalized(), i * 0.3)
			t.tween_property(halves[k], "basis", tip, 0.22) \
					.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			# Monitors: up, out and down onto the floor, tumbling.
			var m := flying[k]
			var land: Vector3 = m.position + axis * (i * randf_range(0.5, 0.9)) + Vector3(0, floor_y - m.position.y, randf_range(0.3, 0.7))
			t.tween_property(m, "position:x", land.x, 0.5)
			t.tween_property(m, "position:z", land.z, 0.5)
			t.tween_property(m, "position:y", m.position.y + 0.7, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			t.tween_property(m, "position:y", land.y, 0.3).set_delay(0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_property(m, "rotation", Vector3(-PI / 2.0, randf_range(-0.6, 0.6), i * 0.4), 0.5)
			# The chairs go over backwards.
			t.tween_property(chairs[k], "rotation", Vector3(1.3 * i, 0.5, 0.3), 0.35).set_delay(0.05) \
					.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT))
	_prop_views[block].append("animated")


func _see_through(node: MeshInstance3D, alpha: float) -> void:
	var m := node.mesh.material as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = alpha


func _cylinder(radius: float, length: float, pos: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node
