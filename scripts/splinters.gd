class_name Splinters
extends Node3D
## The wreckage of a table someone went through: chunks of the top, shards of
## wood and bits of the frame flying out, then lying where they land for the
## rest of the match. All looks (nothing here touches the gameplay).
##
## Every piece is made before the burst goes into the arena, so the instant
## replay can record them (see Replay._watch()). Make one with burst().

const GRAVITY := 9.8
const KEEP := 4        ## Wrecks lying about at once. The oldest one clears away after that.

static var _all: Array[Splinters] = []

var _pieces: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _spin: Array[Vector3] = []
var _floor_y: float = 0.0
var _blocks: Array = []    ## The stage (ring, floor, props) to land on, see _ground_at().
var _time: float = 0.0


## Blow a table apart at `where` (the middle of its top) and leave the bits on
## the floor at `floor_y`. `size` is the table (meters), `colors` what it's
## made of (the first is the top), `power` 0 to 1 how hard it went.
static func burst(parent: Node, where: Vector3, size: Vector3, colors: Array, floor_y: float,
		power: float = 1.0, count: int = 18) -> Splinters:
	var s := Splinters.new()
	s._floor_y = floor_y
	if parent.is_inside_tree():
		s._blocks = parent.get_tree().get_nodes_in_group("stage_blocks")
	for i in count:
		var color: Color = colors[0] if i % 3 != 2 else colors[(i / 3) % colors.size()]
		var shard := i % 4 != 0  # Mostly long thin shards, some chunks of the top.
		var piece_size := Vector3(randf_range(0.18, 0.45), 0.03, randf_range(0.04, 0.08)) if shard \
				else Vector3(randf_range(0.2, 0.32), 0.04, randf_range(0.14, 0.24))
		var mesh := BoxMesh.new()
		mesh.size = piece_size * clampf(size.x / 1.5, 0.6, 1.4)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color.darkened(randf_range(0.0, 0.25))
		mat.roughness = 0.9
		mesh.material = mat
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.position = where + Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.05, 0.05),
				randf_range(-0.5, 0.5) * size.z)
		piece.rotation = Vector3(randf_range(-0.4, 0.4), randf_range(0.0, TAU), randf_range(-0.4, 0.4))
		s.add_child(piece)
		s._pieces.append(piece)
		# Out from the middle and up, harder the bigger the bump.
		var out := Vector3(piece.position.x - where.x, 0.0, piece.position.z - where.z)
		if out.length() < 0.05:
			out = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		out = out.normalized() * randf_range(0.5, 1.8) * (0.6 + power * 0.5)
		s._vel.append(out + Vector3(0, randf_range(1.2, 3.0) * (0.6 + power * 0.5), 0))
		s._spin.append(Vector3(randf_range(-14, 14), randf_range(-8, 8), randf_range(-14, 14)))
	parent.add_child(s)
	_all = _all.filter(func(w): return is_instance_valid(w))
	_all.append(s)
	if _all.size() > KEEP:
		_all.pop_front().clear_away()
	return s


func _process(delta: float) -> void:
	_time += delta
	var moving := false
	for i in _pieces.size():
		var p := _pieces[i]
		var v := _vel[i]
		if v == Vector3.ZERO:
			continue
		moving = true
		v.y -= GRAVITY * delta
		p.position += v * delta
		p.rotation += _spin[i] * delta
		var rest := _ground_at(p.position) + (p.mesh as BoxMesh).size.y / 2.0
		if p.position.y <= rest and v.y < 0.0:
			p.position.y = rest
			if v.y < -2.5:
				# Bounce once, then settle flat on the floor.
				v = Vector3(v.x * 0.4, -v.y * 0.25, v.z * 0.4)
				_spin[i] *= 0.4
			else:
				v = Vector3.ZERO
				p.rotation = Vector3(randf_range(-0.08, 0.08), p.rotation.y, randf_range(-0.08, 0.08))
		_vel[i] = v
	if not moving and _time > 0.5:
		set_process(false)


## The highest bit of stage under `at` that's below it (off the apron, a
## piece drops to the floor instead of hanging in the air).
func _ground_at(at: Vector3) -> float:
	var best := -INF
	var x := at.x * Arena.PIXELS_PER_METER + Arena.ORIGIN_2D.x
	var z := at.z * Arena.PIXELS_PER_METER
	for b in _blocks:
		var block := b as StageBlock
		if not is_instance_valid(block) or block.broken or block.kind == "roof" or not block.covers(x, z):
			continue
		var top := (Arena.ORIGIN_2D.y - block.global_position.y) / Arena.PIXELS_PER_METER
		if top <= at.y + 0.05 and top > best:
			best = top
	return best if best > -INF else _floor_y


## Too many wrecks about: this one gets swept away (it sinks out of sight).
func clear_away() -> void:
	set_process(false)
	var tween := create_tween()
	tween.tween_property(self, "position:y", -0.3, 1.0)
	tween.tween_callback(queue_free)
