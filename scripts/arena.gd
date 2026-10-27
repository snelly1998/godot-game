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
const ROPE_COLORS := [Color(0.85, 0.15, 0.2), Color(0.95, 0.95, 0.95), Color(0.2, 0.3, 0.85)]

@export var wrestler_view_scene: PackedScene
@export var crowd_texture: Texture2D
@export var crowd_rows: int = 5

var _side_ropes: Array[Node3D] = []   ## Left and right rope sets, which wobble.
var _depth_ropes: Array[Node3D] = []  ## Back and front rope sets.
var _ring: StageBlock
var _crowd: Array[Sprite3D] = []
var _cheer: float = 0.0
var _briefcase: Node2D
var _briefcase_view: Node3D
var _cable: MeshInstance3D
var _flash_left: float = 0.0          ## Finisher: crowd camera flashes keep going off this long.
var _next_flash: float = 0.0
var _spotlight_energy: float = 3.0
var _dim: float = 0.0                 ## 0 = normal lights, 1 = dark arena with one spotlight (finishers).
var _fill_energy: Dictionary = {}
var house_lights: float = 1.0          ## Story mode turns the whole place down with this (1 = normal).
var _walls := Rect2()                 ## The barricades, in 2D: x, and depth as y.
var _prop_views := {}                 ## StageBlock -> [whole Node3D, broken Node3D].
var backstage: bool = false           ## Backstage Brawl: a corridor, no ring or crowd. Set by main.gd.
var street: bool = false              ## Story mode: a back street at night (see street_set.gd). Set by main.gd.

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
	if street:
		_build_street(ringside_floor)
	elif backstage:
		_build_backstage(ringside_floor)
	else:
		_build_ring(ring)
		_build_floor(ringside_floor)
		_build_crowd(ringside_floor)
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


## Show a wrestler (main.gd calls this for Over the Top's late entrants too).
func add_wrestler(w: Wrestler) -> void:
	var view: WrestlerView = wrestler_view_scene.instantiate()
	view.wrestler = w
	add_child(view)
	camera.wrestlers.append(w)


## Cash Grab: a silver briefcase on a cable over the ring. It follows the 2D
## `briefcase` node, and the cable goes once someone pulls it down.
func add_briefcase(briefcase: Node2D) -> void:
	_briefcase = briefcase
	_briefcase_view = Node3D.new()
	add_child(_briefcase_view)
	var case := _box(Vector3(0.5, 0.36, 0.14), Vector3.ZERO, Color(0.75, 0.77, 0.8))
	case.reparent(_briefcase_view, false)
	(case.mesh.material as StandardMaterial3D).metallic = 0.8
	(case.mesh.material as StandardMaterial3D).roughness = 0.3
	var trim := _box(Vector3(0.52, 0.05, 0.16), Vector3(0, 0.05, 0), Color(0.2, 0.55, 0.25))
	trim.reparent(_briefcase_view, false)
	var handle := _box(Vector3(0.16, 0.06, 0.04), Vector3(0, 0.22, 0), Color(0.1, 0.1, 0.1))
	handle.reparent(_briefcase_view, false)
	_cable = _cylinder(0.012, 4.0, Vector3(0, 2.25, 0), Color(0.15, 0.15, 0.15), _briefcase_view)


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
## in the front wall and a sign. `shed` is x and depth, `top_y` the roof (2D).
func add_shed(shed: Rect2, top_y: float, door_x: float, floor_y: float) -> void:
	var node := Node3D.new()
	node.name = "Shed"
	add_child(node)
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
	var door_sign := Label3D.new()
	door_sign.text = "STAFF ONLY\n(SATAN)"
	door_sign.font_size = 36
	door_sign.pixel_size = 0.005
	door_sign.modulate = Color(1.0, 0.85, 0.3)
	door_sign.position = Vector3(dx, bottom + door_h + 0.22, z1 + 0.05)
	node.add_child(door_sign)
	# A sign on the back wall, up by the roof.
	var shed_sign := Label3D.new()
	shed_sign.text = "SATAN'S SHED"
	shed_sign.font_size = 80
	shed_sign.pixel_size = 0.01
	shed_sign.outline_size = 24
	shed_sign.modulate = Color(1.0, 0.25, 0.1)
	shed_sign.position = Vector3(mid.x, 2.0, z0 + 0.05)
	node.add_child(shed_sign)
	var small := Label3D.new()
	small.text = "no refunds. no exits. no idea why we built this."
	small.font_size = 32
	small.pixel_size = 0.01
	small.modulate = Color(1.0, 0.8, 0.6)
	small.position = Vector3(mid.x, 1.35, z0 + 0.05)
	node.add_child(small)
	camera.max_height = roof + 0.8
	camera.max_z = z1 + 0.6  # Round the front of the shed too.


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


## Show a chair, table or ladder that just dropped into the match.
func add_item_view(item: Item) -> void:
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


func lights_up() -> void:
	_flash_left = 0.0
	create_tween().tween_property(self, "_dim", 0.0, 0.5)


func _process(delta: float) -> void:
	# Side ropes wobble after someone bounces off them.
	if _ring and not _side_ropes.is_empty():
		var wobble := sin(Time.get_ticks_msec() / 25.0) * 0.08 * _ring.rope_shake
		_side_ropes[0].position.x = -wobble
		_side_ropes[1].position.x = wobble
		_depth_ropes[0].position.z = -wobble
		_depth_ropes[1].position.z = wobble
	# Finishers: dim the house lights and pop camera flashes in the stands.
	for light in _fill_energy:
		light.light_energy = _fill_energy[light] * (1.0 - 0.75 * _dim) * house_lights
	spotlight.light_energy = _spotlight_energy * (1.0 + 0.6 * _dim) * house_lights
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
	var t := Time.get_ticks_msec() / 1000.0
	for i in _crowd.size():
		var row_bob := absf(sin(t * (2.0 + _cheer * 8.0) + i * 1.7)) * (0.03 + _cheer * 0.25)
		_crowd[i].position.y = _crowd[i].get_meta("base_y") + row_bob
	for block in _prop_views:
		var views: Array = _prop_views[block]
		(views[0] as Node3D).visible = not block.broken
		(views[1] as Node3D).visible = block.broken
	if _briefcase:
		var hanging: bool = _briefcase.get_meta("hanging", true)
		_briefcase_view.position = to_3d(_briefcase.global_position) + Vector3(0, 0.18, 0)
		_briefcase_view.rotation.z = sin(t * 1.3) * 0.05 if hanging else 0.0  # Swings a little on its cable.
		_cable.visible = hanging


# ------------------------------------------------------------ building

func _build_ring(ring: StageBlock) -> void:
	var center := to_3d(ring.global_position)  # Top-middle of the mat.
	var width := ring.width / PIXELS_PER_METER
	var height := ring.thickness / PIXELS_PER_METER
	var rope_x := (ring.width / 2.0 - StageBlock.ROPE_INSET) / PIXELS_PER_METER
	var ring_depth := ring.depth / PIXELS_PER_METER  # Front to back.
	var post_z := ring_depth / 2.0 - StageBlock.ROPE_INSET / PIXELS_PER_METER

	_box(Vector3(width, 0.08, ring_depth), center + Vector3(0, -0.04, 0), Color(0.7, 0.7, 0.75))  # Mat.
	_box(Vector3(width - 0.02, height - 0.08, ring_depth - 0.02),
			center + Vector3(0, -0.08 - (height - 0.08) / 2.0, 0), Color(0.45, 0.12, 0.18))  # Apron skirt.

	var post_height := StageBlock.ROPE_HEIGHT / PIXELS_PER_METER + 0.1
	for x in [-rope_x, rope_x]:
		for z in [-post_z, post_z]:
			_cylinder(0.06, post_height, center + Vector3(x, post_height / 2.0, z), Color(0.3, 0.3, 0.35))
			_box(Vector3(0.14, 0.14, 0.14), center + Vector3(x, post_height - 0.05, z), Color(0.95, 0.75, 0.2))

	for side in [-1, 1]:  # Back and front ropes run left to right. They wobble too.
		var holder := Node3D.new()
		add_child(holder)
		_depth_ropes.append(holder)
		for i in StageBlock.ROPE_HEIGHTS.size():
			var y: float = StageBlock.ROPE_HEIGHTS[i] / PIXELS_PER_METER
			var rope := _cylinder(0.025, rope_x * 2.0, center + Vector3(0, y, side * post_z),
					ROPE_COLORS[i % ROPE_COLORS.size()], holder)
			rope.rotation.z = PI / 2.0
	for side in [-1, 1]:  # Side ropes run front to back.
		var holder := Node3D.new()
		add_child(holder)
		_side_ropes.append(holder)
		for i in StageBlock.ROPE_HEIGHTS.size():
			var y: float = StageBlock.ROPE_HEIGHTS[i] / PIXELS_PER_METER
			var rope := _cylinder(0.025, post_z * 2.0, center + Vector3(side * rope_x, y, 0),
					ROPE_COLORS[i % ROPE_COLORS.size()], holder)
			rope.rotation.x = PI / 2.0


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
		var panel := _box(Vector3(inner.size.x + 0.16, h, 0.06), Vector3(mid.x, top.y + h / 2.0, z), fence)
		if front:
			_see_through(panel, 0.35)
		_box(Vector3(inner.size.x + 0.16, 0.12, 0.1), Vector3(mid.x, top.y + h, z), Color(0.08, 0.08, 0.1))
	for x in [x0 - 0.08, x1 + 0.08]:
		_box(Vector3(0.06, 1.0, inner.size.y), Vector3(x, top.y + 0.5, mid.z), fence)
		_box(Vector3(0.1, 0.12, inner.size.y + 0.16), Vector3(x, top.y + 1.0, mid.z), Color(0.08, 0.08, 0.1))
	# Ring steps in two corners, and the timekeeper's bell table (just for show).
	if _ring and _ring.width > 0.0:
		var ring_top := to_3d(_ring.global_position)
		var half_w := _ring.width / 2.0 / PIXELS_PER_METER
		var half_d := _ring.depth / 2.0 / PIXELS_PER_METER
		for corner in [Vector2(-1, 1), Vector2(1, 1)]:
			var steps := Vector3(ring_top.x + corner.x * (half_w + 0.25), top.y, half_d + 0.25)
			for i in 3:
				var h := (ring_top.y - top.y) * (i + 1) / 3.0
				_box(Vector3(0.5, h, 0.5 - i * 0.15), steps + Vector3(0, h / 2.0, -i * 0.075 + 0.1), Color(0.55, 0.56, 0.6))
	# The arena floor beyond the barricades, where the crowd sits.
	_box(Vector3(30.0, 0.2, 30.0), Vector3(0, top.y - 0.3, 0), Color(0.07, 0.065, 0.09))


## An announce table: a long desk with a skirt, monitors and two chairs
## behind it. Broken: it lies snapped in the middle.
func _build_prop(block: StageBlock) -> void:
	var whole := Node3D.new()
	var broken := Node3D.new()
	add_child(whole)
	add_child(broken)
	_prop_views[block] = [whole, broken]
	var top := to_3d(block.global_position, block.depth_center)
	var size := Vector3(block.width, block.thickness, block.depth) / PIXELS_PER_METER
	match block.kind:
		"announce_table":
			_box(Vector3(size.x, 0.06, size.z), top + Vector3(0, -0.03, 0), Color(0.12, 0.12, 0.14), whole)
			var skirt := _box(Vector3(size.x - 0.04, size.y - 0.06, size.z - 0.04), top + Vector3(0, -size.y / 2.0, 0),
					Color(0.12, 0.16, 0.4), whole)
			skirt.name = "Skirt"
			var long_x := size.x >= size.z  # Which way the table runs.
			var along := size.x if long_x else size.z
			for i in [-1, 1]:
				# A gold stripe and a monitor at each seat, facing the ring.
				var o := Vector3(i * along / 4.0, 0, 0) if long_x else Vector3(0, 0, i * along / 4.0)
				_box(Vector3(0.36, 0.24, 0.04) if long_x else Vector3(0.04, 0.24, 0.36),
						top + o + Vector3(0, 0.14, 0), Color(0.05, 0.05, 0.06), whole)
				var glow := _box(Vector3(0.3, 0.18, 0.045) if long_x else Vector3(0.045, 0.18, 0.3),
						top + o + Vector3(0, 0.15, 0), Color(0.3, 0.6, 0.9), whole)
				(glow.mesh.material as StandardMaterial3D).emission_enabled = true
				(glow.mesh.material as StandardMaterial3D).emission = Color(0.2, 0.45, 0.8)
				# The commentators' chairs, on the side away from the ring.
				var back := Vector3(0, 0, signf(top.z) * (size.z / 2.0 + 0.3)) if long_x \
						else Vector3(signf(top.x) * (size.x / 2.0 + 0.3), 0, 0)
				_box(Vector3(0.4, 0.06, 0.4), top + o + back + Vector3(0, -size.y + 0.45, 0), Color(0.1, 0.1, 0.1), whole)
				_box(Vector3(0.06, 0.5, 0.06), top + o + back + Vector3(0, -size.y + 0.22, 0), Color(0.2, 0.2, 0.22), whole)
			var stripe := Vector3(size.x - 0.02, 0.05, size.z + 0.005)
			_box(stripe, top + Vector3(0, -0.15, 0), Color(0.95, 0.75, 0.2), whole)
			# Snapped in two, both halves folded in, the monitors on the floor.
			var floor_y := top.y - size.y
			for i in [-1, 1]:
				var half := _box(Vector3(size.x / 2.0, 0.06, size.z) if long_x else Vector3(size.x, 0.06, size.z / 2.0),
						Vector3(top.x, floor_y + 0.25, top.z) + (Vector3(i * size.x / 4.0, 0, 0) if long_x else Vector3(0, 0, i * size.z / 4.0)),
						Color(0.12, 0.16, 0.4), broken)
				if long_x:
					half.rotation.z = -i * 0.5
				else:
					half.rotation.x = i * 0.5
				var screen := _box(Vector3(0.36, 0.04, 0.24), Vector3(top.x, floor_y + 0.03, top.z)
						+ (Vector3(i * along / 2.4, 0, 0.2) if long_x else Vector3(0.2, 0, i * along / 2.4)), Color(0.05, 0.05, 0.06), broken)
				screen.rotation.y = i * 0.4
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


## Backstage: a concrete corridor with brick walls, hanging strip lights,
## doors and signs (and no ring).
func _build_backstage(ringside_floor: StageBlock) -> void:
	var top := to_3d(ringside_floor.global_position)
	var inner := Rect2(_walls.position / PIXELS_PER_METER, _walls.size / PIXELS_PER_METER)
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
		var x: float = d[0]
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
	for x in [-4.0, 0.0, 4.0]:
		var lamp := _box(Vector3(1.4, 0.06, 0.18), Vector3(x, top.y + 3.6, mid.z - 0.5), Color(0.9, 0.95, 1.0))
		(lamp.mesh.material as StandardMaterial3D).emission_enabled = true
		(lamp.mesh.material as StandardMaterial3D).emission = Color(0.9, 0.95, 1.0)
		var light := OmniLight3D.new()
		light.position = Vector3(x, top.y + 3.3, mid.z)
		light.light_color = Color(0.85, 0.92, 1.0)
		light.light_energy = 1.4
		light.omni_range = 7.0
		add_child(light)
	for n in ["CrowdLight", "WarmFill", "CoolFill"]:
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
		var start := to_3d(w.global_position + Vector2(w.facing * 30.0, -70.0), w.depth)
		puff.position = start
		add_child(puff)
		var end := start + Vector3(w.facing * (0.4 + i * 0.22), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		var tween := create_tween().set_parallel()
		tween.tween_property(puff, "position", end, 0.5).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "scale", Vector3.ONE * (1.5 + i * 0.25), 0.9)
		tween.tween_property(m, "albedo_color:a", 0.0, 0.9).set_delay(0.2)
		tween.chain().tween_callback(puff.queue_free)


func _build_crowd(ringside_floor: StageBlock) -> void:
	if crowd_texture == null:
		return
	var top := to_3d(ringside_floor.global_position)
	var strip_width := crowd_texture.get_width() * 0.02
	for row in crowd_rows:
		var z := _walls.position.y / PIXELS_PER_METER - 0.6 - row * 0.9
		var y := top.y + 0.4 + row * 0.45
		var x := -9.0 + (row % 2) * 0.7
		while x < 9.0:
			var fans := Sprite3D.new()
			fans.texture = crowd_texture
			fans.pixel_size = 0.02
			fans.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			fans.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			fans.modulate = Color(1, 1, 1).darkened(0.15 + row * 0.12)  # Back rows in the dark.
			fans.position = Vector3(x + strip_width / 2.0, y, z)
			fans.set_meta("base_y", y)
			add_child(fans)
			_crowd.append(fans)
			x += strip_width
	# Stands along both sides too, rising away from the barricades.
	var side_x := (_walls.end.x - ORIGIN_2D.x) / PIXELS_PER_METER
	for side in [-1, 1]:
		for row in crowd_rows - 1:
			var x: float = side * (side_x + 0.9 + row * 0.75)
			var y := top.y + 0.4 + row * 0.45
			var z := _walls.position.y / PIXELS_PER_METER + 0.4 + (row % 2) * 0.35
			while z < _walls.end.y / PIXELS_PER_METER:
				var fans := Sprite3D.new()
				fans.texture = crowd_texture
				fans.region_enabled = true
				fans.region_rect = Rect2(randi_range(0, 3) * 64, 0, 64, crowd_texture.get_height())
				fans.pixel_size = 0.02
				fans.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				fans.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				fans.modulate = Color(1, 1, 1).darkened(0.25 + row * 0.12)
				fans.position = Vector3(x, y, z)
				fans.set_meta("base_y", y)
				add_child(fans)
				_crowd.append(fans)
				z += 0.7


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
