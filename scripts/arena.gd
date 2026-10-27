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

@onready var camera: RingCamera = $Camera3D
@onready var fx: ImpactFx = ImpactFx.new()
@onready var spotlight: SpotLight3D = $RingSpotlight


## Turn a 2D gameplay position (plus a depth in pixels, + toward the camera,
## see Wrestler.depth) into a 3D position.
static func to_3d(p: Vector2, depth: float = 0.0) -> Vector3:
	return Vector3((p.x - ORIGIN_2D.x) / PIXELS_PER_METER, (ORIGIN_2D.y - p.y) / PIXELS_PER_METER, depth / PIXELS_PER_METER)


## Called by main.gd once the 2D gameplay nodes exist.
func setup(ring: StageBlock, ringside_floor: StageBlock, wrestlers: Array) -> void:
	add_child(fx)
	_spotlight_energy = spotlight.light_energy
	for light in [$WarmFill, $CoolFill, $CrowdLight]:
		_fill_energy[light] = light.light_energy
	_ring = ring
	_build_ring(ring)
	_build_floor(ringside_floor)
	_build_crowd(ringside_floor)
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
	if _ring:
		var wobble := sin(Time.get_ticks_msec() / 25.0) * 0.08 * _ring.rope_shake
		_side_ropes[0].position.x = -wobble
		_side_ropes[1].position.x = wobble
		_depth_ropes[0].position.z = -wobble
		_depth_ropes[1].position.z = wobble
	# Finishers: dim the house lights and pop camera flashes in the stands.
	for light in _fill_energy:
		light.light_energy = _fill_energy[light] * (1.0 - 0.75 * _dim)
	spotlight.light_energy = _spotlight_energy * (1.0 + 0.6 * _dim)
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
	var ring_depth := _ring.depth / PIXELS_PER_METER
	_box(Vector3(width, 0.2, floor_depth), top + Vector3(0, -0.1, 0), Color(0.22, 0.22, 0.28))
	# Blue padded mats around the ring.
	_box(Vector3(width - 1.0, 0.03, ring_depth + 2.0), top + Vector3(0, 0.015, 0), Color(0.15, 0.22, 0.45))
	# Barricade along the back (Wrestler.BARRICADE_DEPTH: you can't walk past it).
	_box(Vector3(width, 0.9, 0.15), top + Vector3(0, 0.45, Wrestler.BARRICADE_DEPTH / PIXELS_PER_METER - 0.1),
			Color(0.1, 0.1, 0.12))


func _build_crowd(ringside_floor: StageBlock) -> void:
	if crowd_texture == null:
		return
	var top := to_3d(ringside_floor.global_position)
	var strip_width := crowd_texture.get_width() * 0.02
	for row in crowd_rows:
		var z := Wrestler.BARRICADE_DEPTH / PIXELS_PER_METER - 0.6 - row * 0.9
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


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)
	return node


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
