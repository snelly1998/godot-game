class_name ImpactFx
extends Node3D
## Hit sparks, contact flashes, shockwaves and light pops: everything that
## makes a hit or a slam LAND. Arena owns one; wrestler_view.gd calls it when
## its wrestler gets struck or hits the canvas. It's all looks: nothing here
## touches the gameplay.
##
## The art is drawn in code at a low resolution and shown with nearest
## filtering, so the flashes are chunky pixels like the wrestlers.

const STAR_FRAMES := 4       ## The starburst is a little 4-frame flipbook.
const STAR_SIZE := 32        ## Pixels per starburst frame.
const RING_SIZE := 48

const HIT_COLOR := Color(1.0, 0.92, 0.55)
const HEAVY_COLOR := Color(1.0, 0.55, 0.2)
const BLOCK_COLOR := Color(0.45, 0.85, 1.0)
const SLAM_COLOR := Color(1.0, 0.95, 0.85)
const FINISHER_COLOR := Color(1.0, 0.8, 0.25)

## Every effect set off (hit, slam, finisher, camera_flash) with its
## arguments, so the instant replay can set it off again.
signal played(method: StringName, args: Array)

static var _star_tex: Texture2D
static var _ring_tex: Texture2D
static var _beam_tex: Texture2D
static var _spark_mesh: Mesh
var _real_time: bool = false  ## Play on real time, not the slow motion (the finisher's flashes).


func _ready() -> void:
	if _star_tex == null:
		_star_tex = ImageTexture.create_from_image(_draw_starburst())
		_ring_tex = ImageTexture.create_from_image(_draw_ring())
		_beam_tex = ImageTexture.create_from_image(_draw_beam())
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.05, 0.05)
		_spark_mesh = box


## A strike connected at `where`. `power` is roughly the damage (3 for a jab,
## 15 for a lariat). `dir` is +1 or -1: which way the hit was going.
func hit(where: Vector3, power: float, dir: int, blocked: bool = false) -> void:
	played.emit(&"hit", [where, power, dir, blocked])
	if blocked:
		_flash(where, 0.6, BLOCK_COLOR, 0.14)
		_ring(where, 0.25, 0.9, BLOCK_COLOR, 0.18, true)
		_sparks(where, 6, dir, BLOCK_COLOR, 2.5)
		return
	var heavy := power >= 9.0
	var size := clampf(0.45 + power * 0.05, 0.5, 1.4)
	var color := HEAVY_COLOR if heavy else HIT_COLOR
	_flash(where, size, color, 0.16 if heavy else 0.11)
	_flash(where, size * 0.55, Color(1.6, 1.6, 1.6), 0.06)  # White-hot core.
	_ring(where, size * 0.4, size * 1.6, color, 0.2 if heavy else 0.14, true)
	_sparks(where, clampi(int(power * 1.4), 5, 24), dir, color, 3.0 + power * 0.25)
	if heavy:
		_light(where, color, 2.0 + power * 0.25, 0.16)


## Hit the canvas (or the floor) with `strength` (bounce speed: ~400-800 for
## slams, 900 for a finisher). `where` is on the mat under the wrestler.
func slam(where: Vector3, strength: float) -> void:
	played.emit(&"slam", [where, strength])
	if strength < 250.0:
		return  # A little thud: the dust is enough.
	var k := clampf((strength - 250.0) / 550.0, 0.0, 1.0)
	_ring(where + Vector3(0, 0.03, 0), 0.3, 1.6 + k * 1.6, SLAM_COLOR, 0.32 + k * 0.15, false)
	_ring(where + Vector3(0, 0.035, 0), 0.2, 0.9 + k * 1.0, SLAM_COLOR, 0.22, false)
	_flash(where + Vector3(0, 0.35, 0), 0.8 + k * 0.7, SLAM_COLOR, 0.14)
	_sparks(where + Vector3(0, 0.1, 0), 8 + int(k * 14), 0, Color(0.95, 0.9, 0.8), 3.5 + k * 2.0)
	_light(where + Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.75), 2.5 + k * 3.0, 0.2)


## The finisher lands. Everything at once, twice as big.
func finisher(where: Vector3) -> void:
	played.emit(&"finisher", [where])
	# The impact goes off in slow motion; the flashes don't, so they pop and
	# clear and you see the bump.
	_real_time = true
	var mat := where + Vector3(0, 0.03, 0)
	for i in 3:
		_ring(mat + Vector3(0, i * 0.005, 0), 0.3, 2.2 + i * 1.3, FINISHER_COLOR if i != 1 else SLAM_COLOR, 0.35 + i * 0.12, false)
	_flash(where + Vector3(0, 0.45, 0), 2.4, FINISHER_COLOR, 0.24)
	_flash(where + Vector3(0, 0.45, 0), 1.3, Color(1.8, 1.8, 1.8), 0.1)
	_ring(where + Vector3(0, 0.45, 0), 0.5, 3.2, FINISHER_COLOR, 0.3, true)
	_sparks(where + Vector3(0, 0.2, 0), 40, 0, FINISHER_COLOR, 6.0)
	_light(where + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.5), 9.0, 0.45)
	# A column of light shooting up off the mat, the canvas dust blown out in
	# a cloud, sparks spraying sideways, and a second shockwave a beat later.
	_beam(mat, FINISHER_COLOR, 0.45)
	_dust(mat + Vector3(0, 0.05, 0), 30)
	_sparks(where + Vector3(0, 0.15, 0), 12, 1, SLAM_COLOR, 6.0)
	_sparks(where + Vector3(0, 0.15, 0), 12, -1, SLAM_COLOR, 6.0)
	var echo := create_tween().set_ignore_time_scale()
	echo.tween_interval(0.16)
	echo.tween_callback(func():
		_real_time = true
		_ring(mat + Vector3(0, 0.02, 0), 0.5, 5.0, SLAM_COLOR, 0.5, false)
		_real_time = false)
	_real_time = false


## Someone went through a table at `where` (the middle of its top): a flash
## of light, wood chips spraying everywhere and a cloud of dust. (The big
## pieces are Splinters, which stay.) `power` 0 to 1.
func table_break(where: Vector3, power: float = 1.0) -> void:
	played.emit(&"table_break", [where, power])
	_flash(where + Vector3(0, 0.15, 0), 1.2 + power * 0.6, Color(1.0, 0.85, 0.6), 0.14)
	_flash(where + Vector3(0, 0.15, 0), 0.6, Color(1.6, 1.6, 1.6), 0.06)
	_ring(where + Vector3(0, 0.02, 0), 0.3, 2.4 + power, SLAM_COLOR, 0.35, false)
	_sparks(where, 26, 1, Color(0.85, 0.62, 0.36), 4.5)
	_sparks(where, 26, -1, Color(0.7, 0.5, 0.28), 4.5)
	_sparks(where + Vector3(0, 0.2, 0), 14, 0, Color(1.0, 0.95, 0.85), 5.0)
	_dust(where + Vector3(0, -0.2, 0), 26)
	_light(where + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.6), 4.0 + power * 3.0, 0.22)


## A camera flash going off somewhere in the crowd (during finishers).
func camera_flash(where: Vector3) -> void:
	played.emit(&"camera_flash", [where])
	_flash(where, randf_range(0.18, 0.3), Color(1.4, 1.4, 1.5), 0.09, false)


# ------------------------------------------------------------ the pieces

## A starburst that pops, flips through its frames and fades.
func _flash(where: Vector3, size: float, color: Color, life: float, burst := true) -> void:
	var quad := _quad(_star_tex, color, true, size)
	quad.position = where
	if burst and randf() < 0.5:
		quad.scale.x = -1.0  # Mirror half of them so they don't all look the same.
	var mat: StandardMaterial3D = quad.material_override
	mat.uv1_scale = Vector3(1.0 / STAR_FRAMES, 1.0, 1.0)
	var tween := quad.create_tween().set_parallel().set_ignore_time_scale(_real_time)
	var mirror := Vector3(quad.scale.x, 1, 1)
	tween.tween_property(quad, "scale", mirror * 1.25, life).from(mirror * 0.6) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(f: float):
		mat.uv1_offset.x = floorf(f) / STAR_FRAMES, 0.0, float(STAR_FRAMES) - 0.01, life)
	tween.tween_property(mat, "albedo_color:a", 0.0, life * 0.5).set_delay(life * 0.5)
	tween.chain().tween_callback(quad.queue_free)


## An expanding ring: facing the camera (a shockwave in the air), or flat on
## the mat (a slam's shockwave rolling out across the canvas).
func _ring(where: Vector3, from: float, to: float, color: Color, life: float, upright: bool) -> void:
	var quad := _quad(_ring_tex, color, upright, 1.0)
	quad.position = where
	var mat: StandardMaterial3D = quad.material_override
	if not upright:
		quad.rotation.x = -PI / 2.0
		mat.no_depth_test = false  # Lies on the mat, so wrestlers stand in front of it.
	var tween := quad.create_tween().set_parallel().set_ignore_time_scale(_real_time)
	tween.tween_property(quad, "scale", Vector3.ONE * to, life).from(Vector3.ONE * from) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, life).from(color.a).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(quad.queue_free)


## Chunky sparks flying off the contact point (dir 0 = all around).
func _sparks(where: Vector3, count: int, dir: int, color: Color, speed: float) -> void:
	var p := CPUParticles3D.new()
	add_child(p)
	p.position = where
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(count, 1)
	p.lifetime = 0.35
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	var mesh: BoxMesh = _spark_mesh.duplicate()
	mesh.material = mat
	p.mesh = mesh
	p.direction = Vector3(dir, 0.6, 0) if dir != 0 else Vector3(0, 1, 0)
	p.spread = 55.0 if dir != 0 else 85.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.2, false).timeout.connect(p.queue_free)


## Confetti coming down over `where` (a title win, a big show's main event):
## little squares in every color, fluttering down for a few seconds.
func confetti(where: Vector3, seconds: float = 4.0) -> void:
	played.emit(&"confetti", [where, seconds])
	var p := CPUParticles3D.new()
	add_child(p)
	p.position = where
	p.amount = 220
	p.lifetime = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.5, 0.2, 1.8)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.07)
	quad.material = mat
	p.mesh = quad
	p.direction = Vector3(0, -1, 0)
	p.spread = 25.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -1.2, 0)
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.particle_flag_rotate_y = true
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.17, 0.34, 0.5, 0.67, 0.84])
	colors.colors = PackedColorArray([Color(1.0, 0.85, 0.2), Color(0.95, 0.2, 0.25), Color(0.25, 0.55, 1.0),
			Color(0.95, 0.95, 0.95), Color(0.3, 0.85, 0.4), Color(0.85, 0.35, 0.9)])
	p.color_initial_ramp = colors
	p.emitting = true
	get_tree().create_timer(seconds, false).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)
	get_tree().create_timer(seconds + p.lifetime + 0.2, false).timeout.connect(p.queue_free)


## A column of light shooting up from the mat, thinning out as it fades.
func _beam(where: Vector3, color: Color, life: float) -> void:
	var quad := _quad(_beam_tex, color, true, 1.0)
	var mat: StandardMaterial3D = quad.material_override
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y  # Stands straight up, turned to the camera.
	(quad.mesh as QuadMesh).size = Vector2(0.6, 7.0)
	(quad.mesh as QuadMesh).center_offset = Vector3(0, 3.5, 0)
	quad.position = where
	var tween := quad.create_tween().set_parallel().set_ignore_time_scale(_real_time)
	tween.tween_property(quad, "scale", Vector3(0.15, 1.0, 1.0), life).from(Vector3(1.4, 0.4, 1.0)) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, life).from(1.0).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(quad.queue_free)


## Big chunky puffs of canvas dust rolling out across the mat.
func _dust(where: Vector3, count: int) -> void:
	var p := CPUParticles3D.new()
	add_child(p)
	p.position = where
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = count
	p.lifetime = 0.8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.92, 0.88, 0.8, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.14, 0.14, 0.14)
	mesh.material = mat
	p.mesh = mesh
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3(0, 0.25, 0)
	p.spread = 180.0
	p.flatness = 0.8  # Out along the mat, not up.
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, 0.4, 0)
	p.damping_min = 4.0
	p.damping_max = 6.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.emitting = true
	var done := create_tween()
	done.tween_interval(p.lifetime + 0.2)
	done.tween_callback(p.queue_free)


## A quick pop of light, so the flash lights up the ring and the wrestlers.
func _light(where: Vector3, color: Color, energy: float, life: float) -> void:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = where + Vector3(0, 0, 0.4)
	light.light_color = color
	light.omni_range = 3.5
	light.shadow_enabled = false
	var tween := light.create_tween().set_ignore_time_scale(_real_time)
	tween.tween_property(light, "light_energy", 0.0, life).from(energy).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


func _quad(texture: Texture2D, color: Color, billboard: bool, size: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = texture
	mat.albedo_color = color
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.no_depth_test = true
	mat.render_priority = 10
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true  # So the pop and grow tweens show.
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# ------------------------------------------------------------ pixel art

## Four frames: a solid burst with spikes, the spikes shooting out, the
## middle burning out, and a few last bits.
static func _draw_starburst() -> Image:
	var img := Image.create(STAR_SIZE * STAR_FRAMES, STAR_SIZE, false, Image.FORMAT_RGBA8)
	var c := Vector2(STAR_SIZE, STAR_SIZE) / 2.0
	var rays := 10
	for f in STAR_FRAMES:
		var core: float = [6.0, 4.5, 0.0, 0.0][f]
		var inner: float = [0.0, 3.0, 8.0, 12.0][f]          # Rays start this far out...
		var outer: float = [11.0, 15.0, 15.5, 15.5][f]      # ...and reach this far.
		var width: float = [0.55, 0.4, 0.28, 0.16][f]       # Radians, at the base.
		for y in STAR_SIZE:
			for x in STAR_SIZE:
				var d := Vector2(x + 0.5, y + 0.5) - c
				var r := d.length()
				var a := 0.0
				if r <= core:
					a = 1.0
				else:
					var ang := fposmod(d.angle(), TAU / rays) - TAU / rays / 2.0
					# Every other ray is shorter.
					var i := int(floorf((d.angle() + PI) / (TAU / rays)))
					var reach: float = outer * (1.0 if i % 2 == 0 else 0.7)
					if r >= inner and r <= reach:
						var taper: float = width * (1.0 - (r - inner) / maxf(reach - inner, 1.0))
						if absf(ang) < taper:
							a = 1.0 if r < reach * 0.8 else 0.6
				if a > 0.0:
					img.set_pixel(f * STAR_SIZE + x, y, Color(1, 1, 1, a))
	return img


static func _draw_ring() -> Image:
	var img := Image.create(RING_SIZE, RING_SIZE, false, Image.FORMAT_RGBA8)
	var c := Vector2(RING_SIZE, RING_SIZE) / 2.0
	for y in RING_SIZE:
		for x in RING_SIZE:
			var r := (Vector2(x + 0.5, y + 0.5) - c).length()
			if r <= RING_SIZE / 2.0 - 0.5 and r >= RING_SIZE / 2.0 - 3.5:
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if r > RING_SIZE / 2.0 - 2.0 else 0.55))
	return img


## A soft column: solid down the middle, fading out to the sides and the top.
static func _draw_beam() -> Image:
	var img := Image.create(8, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 8:
			var side := 1.0 - absf(x - 3.5) / 4.0
			var up := 1.0 - y / 32.0  # Row 0 is the top of the quad.
			var a := side * side * (1.0 - up * up)
			img.set_pixel(x, y, Color(1, 1, 1, snappedf(a, 0.25)))
	return img
