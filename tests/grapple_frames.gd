extends SceneTree
# Key frames of every standard throw and the pin, cropped close, for checking
# that the held wrestler really is in the thrower's arms.
#   xvfb-run -a godot -s tests/grapple_frames.gd -- /abs/out/dir [throw ...]
# Writes one contact sheet per throw (<throw>.png) and pin.png.
var main
var p1: Wrestler
var p2: Wrestler
var out_dir := "user://grapple_frames"

const THROW_TIMES := [0.0, 0.2, 0.4, 0.6, 0.8, 0.97]
const CROP := Vector2i(360, 320)

func wait(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.entrances = false
	gs.characters[0] = "hank"; gs.characters[1] = "duke"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	main.get_node("HUD").hide()
	_run()

func reset() -> void:
	Engine.time_scale = 1.0
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w._held = null; w._holder = null
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.carry_rotation = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w.percent = 20.0; w.no_sell_chance = 0.0
		w.pose_override = ""; w.brain = null
		w._clear_buttons()
	p1.global_position = Vector2(580, 470); p2.global_position = Vector2(630, 470)
	p1.facing = 1; p2.facing = -1
	await wait(30)

## The area round both wrestlers, cut out of the screen.
func shot() -> Image:
	await process_frame
	await process_frame
	var cam := root.get_viewport().get_camera_3d()
	var mid := (p1.global_position + Vector2(0, -60))
	var c := cam.unproject_position(Arena.to_3d(mid, p1.depth))
	var img := root.get_texture().get_image()
	var r := Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	return img.get_region(r)

func sheet(frames: Array, name: String) -> void:
	var w := 0
	var h := 0
	for f in frames:
		w += f.get_width(); h = maxi(h, f.get_height())
	var out := Image.create(w, h, false, frames[0].get_format())
	var x := 0
	for f in frames:
		out.blit_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(x, 0))
		x += f.get_width()
	out.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)

func capture_throw(throw_name: String) -> void:
	await reset()
	p1._start_holding(p2)
	await wait(5)
	if throw_name == "falling_powerbomb":
		p1.velocity.y = p1.jump_velocity
		await wait(12)
	p1._start_throw(throw_name)
	Engine.time_scale = 0.1
	var frames := []
	var dur := float(p1._throw["duration"])
	for t in THROW_TIMES:
		while p1.state == Wrestler.State.THROWING and p1._throw_time < t * dur and not p1._throw_released:
			await physics_frame
		if p1.state != Wrestler.State.THROWING or p1._throw_released:
			break
		frames.append(await shot())
	# Just after letting go, to check nothing jumps.
	while p1.state == Wrestler.State.THROWING and not p1._throw_released:
		await physics_frame
	frames.append(await shot())
	await wait(6)
	frames.append(await shot())
	Engine.time_scale = 1.0
	if frames.size() > 0:
		sheet(frames, throw_name)

## The pin: the dive, then the cover (or, with `cradle`, rolling them up
## from their feet), then the ref down for the count.
func capture_pin(cradle := false) -> void:
	await reset()
	p2.facing = 1 if cradle else -1  # Their head points away from us for a cradle, at us for a cover.
	p2._knock_down(true, Vector2.ZERO)
	await wait(40)
	p1.global_position.x = p2.global_position.x - 60
	p1._start_pin(p2)
	p1._cradle = cradle
	var frames := []
	for i in 3:
		frames.append(await shot())
		await wait(5)
	await wait(60)
	frames.append(await shot())
	sheet(frames, "cradle" if cradle else "pin")
	p1._release_hold()

func capture_submission() -> void:
	await reset()
	p2._knock_down(true, Vector2.ZERO)
	await wait(40)
	p1.global_position.x = p2.global_position.x - 60
	p1._start_submission(p2)
	await wait(20)
	sheet([await shot()], "submission")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	while not p1.can_act: await wait(1)
	await wait(30)
	var throws: Array = args.slice(1) if args.size() > 1 else ["german_suplex", "gorilla_press", "ddt", "hip_toss",
			"back_body_drop", "spinebuster", "superplex", "falling_powerbomb", "sky_toss", "air_suplex"]
	for t in throws:
		if t == "pin" or t == "cradle":
			await capture_pin(t == "cradle")
		else:
			await capture_throw(t)
	if args.size() <= 1:
		await capture_pin()
		await capture_pin(true)
		await capture_submission()
	quit()
