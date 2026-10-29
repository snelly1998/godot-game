extends SceneTree
# godot --headless --fixed-fps 60 -s tests/touch_test.gd
# The on-screen touch controls: several fingers at once, the analog stick
# (walk, depth, flick twice to run), the buttons (short hop / full jump,
# taunt, the Finisher button lighting up), letting go on pause, and the
# layout editor saving where you put things.
var main
var p1: Wrestler
var p2: Wrestler
var touch: TouchControls
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: failures += 1

func finger(index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index; e.position = root.get_final_transform() * pos; e.pressed = down
	Input.parse_input_event(e)

func drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index; e.position = root.get_final_transform() * pos  # (A headless window is tiny.)
	Input.parse_input_event(e)

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func button(id: String) -> Vector2:
	return touch.layout[id]["pos"]

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	_run()

func _run() -> void:
	await process_frame
	DirAccess.remove_absolute(TouchControls.LAYOUT_FILE)
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = "hank"; gs.characters[1] = "duke"
	gs.touch_mode = "auto"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	main.get_node("HUD/Controls").hide()
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	touch = main.get_node("TouchControls")
	await wait(2)
	check(not touch.visible, "no touchscreen here: hidden on Auto")
	gs.touch_mode = "on"
	await wait(2)
	check(touch.visible, "shown when Touch Controls is On")
	gs.touch_mode = "auto"
	touch.force_show = true
	while not p1.can_act: await wait(1)
	p1.global_position = Vector2(400, 470); p2.global_position = Vector2(900, 470)
	await wait(10)

	# A light push walks slowly, a full one at full speed.
	var stick_at := Vector2(200, 540)
	finger(0, stick_at, true)
	drag(0, stick_at + Vector2(45, 0))
	await wait(30)
	var slow := p1.velocity.x
	var strength := Input.get_action_strength("p1_right")
	drag(0, stick_at + Vector2(200, 0))
	await wait(30)
	var fast := p1.velocity.x
	check(slow > 0.0 and fast > slow * 1.5, "light push walks slowly, full push faster (%.0f, %.0f)" % [slow, fast])
	check(strength < 0.7 and is_equal_approx(Input.get_action_strength("p1_right"), 1.0), "the stick is analog (%.2f then %.2f)" % [strength, Input.get_action_strength("p1_right")])
	check(touch._stick_center.x > stick_at.x, "a floating stick follows a thumb that slides past its edge")

	# Hold the stick and press a button with another finger.
	p1.set_meter(Wrestler.METER_MAX)
	finger(1, button("attack"), true)
	await wait(2)
	p1.has_finisher = true
	p1.finisher_ready_changed.emit(true)
	await shot("touch_match")
	var prompt := ""
	for l in main.find_children("*", "Label", true, false):
		if l.text.begins_with("FINISHER!"): prompt = l.text
	check(prompt == "FINISHER!", "the finisher prompt doesn't name a key on touch (%s)" % prompt)
	p1.has_finisher = false
	p1.finisher_ready_changed.emit(false)
	check(Input.is_action_pressed("p1_right") and Input.is_action_pressed("p1_attack"), "two fingers at once: stick held while Strike is pressed")
	check(p1.state == Wrestler.State.ATTACK, "...and the strike comes out (%s)" % Wrestler.State.keys()[p1.state])
	finger(1, button("attack"), false)
	finger(0, stick_at, false)
	await wait(2)
	check(not Input.is_action_pressed("p1_right") and not Input.is_action_pressed("p1_attack"), "lifting the fingers lets go")
	while p1.state != Wrestler.State.NORMAL: await wait(1)
	await wait(20)

	# Up on the stick walks away from the camera.
	var depth_before := p1.depth
	finger(0, stick_at, true)
	drag(0, stick_at + Vector2(0, -110))
	await wait(30)
	finger(0, stick_at + Vector2(0, -110), false)
	check(p1.depth < depth_before - 20.0, "up on the stick walks around the ring (depth %.0f -> %.0f)" % [depth_before, p1.depth])
	await wait(20)

	# Flick it sideways twice: run.
	p1.global_position = Vector2(500, 470)
	await wait(10)
	finger(0, stick_at, true)
	drag(0, stick_at + Vector2(-100, 0))
	await wait(2)
	drag(0, stick_at)
	await wait(2)
	drag(0, stick_at + Vector2(-100, 0))
	await wait(3)
	check(p1.state == Wrestler.State.RUNNING, "flicking the stick twice runs (%s)" % Wrestler.State.keys()[p1.state])
	finger(0, stick_at + Vector2(-100, 0), false)
	for i in 600:  # (Off the ropes it keeps running a while.)
		if p1.state == Wrestler.State.NORMAL and p1.is_on_floor(): break
		await wait(1)
	await wait(20)

	# Jump: a tap is a short hop, a hold a full jump.
	var floor_y := p1.global_position.y
	finger(2, button("jump"), true); await wait(2); finger(2, button("jump"), false)
	var hop := 0.0
	for i in 60:
		await wait(1)
		hop = maxf(hop, floor_y - p1.global_position.y)
	while not p1.is_on_floor(): await wait(1)
	await wait(10)
	finger(2, button("jump"), true)
	var full := 0.0
	for i in 60:
		await wait(1)
		full = maxf(full, floor_y - p1.global_position.y)
	finger(2, button("jump"), false)
	check(hop > 10.0 and full > hop * 1.4, "tap Jump short hops, hold it for a full jump (%.0f vs %.0f)" % [hop, full])
	while not p1.is_on_floor(): await wait(1)
	await wait(20)

	# Taunt.
	p1.global_position = Vector2(500, 470)
	await wait(10)
	finger(3, button("taunt"), true); await wait(2); finger(3, button("taunt"), false)
	await wait(1)
	check(p1.state == Wrestler.State.TAUNT, "the Taunt button taunts")
	while p1.state != Wrestler.State.NORMAL: await wait(1)

	# The Finisher button drives p1_finisher.
	finger(4, button("finisher"), true); await wait(1)
	check(Input.is_action_pressed("p1_finisher"), "the Finisher button presses finisher")
	finger(4, button("finisher"), false); await wait(1)

	# Slide a finger from Grab onto Heavy: Heavy's pressed instead.
	finger(4, button("grab"), true); await wait(1)
	drag(4, button("heavy")); await wait(1)
	check(Input.is_action_pressed("p1_heavy") and not Input.is_action_pressed("p1_grab"), "sliding from one button to another switches to it")
	finger(4, button("heavy"), false); await wait(1)
	check(not Input.is_action_pressed("p1_heavy"), "...and lifting lets go")
	while p1.state != Wrestler.State.NORMAL: await wait(1)
	await wait(10)

	# Pausing lets go of everything.
	finger(0, stick_at, true)
	drag(0, stick_at + Vector2(100, 0))
	await wait(2)
	paused = true
	await process_frame; await process_frame
	check(not Input.is_action_pressed("p1_right"), "pausing lets go of the stick")
	paused = false
	await wait(2)

	# The layout editor: drag Strike somewhere else, make it bigger, save.
	touch.edit()
	check(touch.editing and touch._toolbar.visible, "the layout editor opens")
	var from := button("attack")
	finger(5, from, true)
	drag(5, from + Vector2(-300, -100))
	finger(5, from + Vector2(-300, -100), false)
	await wait(3)
	check(button("attack").distance_to(from + Vector2(-300, -100)) < 1.0, "dragging moves the button")
	touch._resize(0.2)
	check(is_equal_approx(touch.layout["attack"]["scale"], 1.2), "Size + makes the tapped button bigger")
	await shot("touch_layout_editor")
	touch._change_opacity(0.1)
	touch.finish_editing()
	var loaded: TouchControls = load("res://scenes/touch_controls.tscn").instantiate()
	loaded.load_layout()
	check(loaded.layout["attack"]["pos"].distance_to(from + Vector2(-300, -100)) < 1.0 and is_equal_approx(loaded.layout["attack"]["scale"], 1.2)
			and is_equal_approx(loaded.opacity, 0.65), "the layout is saved and loads back")
	loaded.free()
	finger(6, button("attack"), true); await wait(2)
	check(Input.is_action_pressed("p1_attack"), "Strike works where it was moved to")
	finger(6, button("attack"), false)
	touch.reset_layout(); touch.save_layout()
	DirAccess.remove_absolute(TouchControls.LAYOUT_FILE)

	print("ALL PASS" if failures == 0 else "%d FAILED" % failures)
	quit(failures)
