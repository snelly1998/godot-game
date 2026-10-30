extends SceneTree
# godot --headless --fixed-fps 60 -s tests/blood_celebration_test.gd
# Screenshots: SHOT_DIR=/abs/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s tests/blood_celebration_test.gd
# Blood (scripts/blood.gd): cuts open from weapons and big hits, get worse
# with every hit, draw on the face and drip on the mat; Settings can turn it
# off. And the winner's celebration after the bell (scripts/celebration.gd).
var settings
var main
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: failures += 1

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _start(blood_mode: String, title := "") -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.interference = 0
	settings.managers_on = false
	settings.title_match = title
	settings.blood = blood_mode
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hank"; settings.characters[1] = "rex"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()

func _end() -> void:
	main.queue_free()
	await wait(5)

func _view_of(w: Wrestler) -> WrestlerView:
	for c in main.arena.get_children():
		if c is WrestlerView and c.wrestler == w: return c
	return null

func _run() -> void:
	Titles.use_file("user://titles_test.cfg")
	# --- Blood on
	await _start("on")
	var p1: Wrestler = main.p1
	var p2: Wrestler = main.p2
	check(main.blood != null and main.blood.mode == "on", "the match has blood on")
	var overlay := Blood.overlay(1)
	check(overlay.get_size() == Vector2(SpriteMaker.sheet_size()), "the blood sheet is the size of a wrestler's sheet")
	var view := _view_of(p2)
	check(not view.blood_sprite.visible, "no blood to start with")
	# A few chair shots (a cut is likely, not certain). Straight to the blood,
	# since a real weapon_hit is a DQ under standard rules.
	for k in 10:
		if p2.blood <= 0.0: main.blood._try_cut(p2, "weapon")
	check(p2.blood > 0.0, "a weapon shot busts them open (%.2f)" % p2.blood)
	await wait(2)
	check(view.blood_sprite.visible and view.blood_sprite.texture == Blood.overlay(1), "a cut shows on the face")
	check(view.blood_sprite.frame == view.sprite.frame, "the blood follows the sprite's frame")
	await wait(30)
	await shot("blood_cut")
	var before := p2.blood
	p2.struck.emit(p2.global_position, 15.0, 1, false)
	check(p2.blood > before, "every hit after that opens it up more")
	main.blood.bleed(p2, 1.0)
	await wait(2)
	check(view.blood_sprite.texture == Blood.overlay(2), "badly enough and it's a crimson mask")
	await wait(200)
	check(main.blood._stains.size() > 0, "it drips onto the mat (%d)" % main.blood._stains.size())
	await shot("blood_mask")
	# --- The celebration
	main._end_match(p1, "PINFALL")
	await wait(45)
	check(not p2.can_act and not p1.can_act, "everyone stops fighting after the bell")
	await wait(105)
	check(main.celebration.poses_played.has("hank"), "the winner celebrates (%s, %s)" % [Wrestler.State.keys()[p1.state], p1.is_on_floor()])
	var poses := []
	for p in Entrance.entrance_of("hank")["poses"]: poses.append(p[0])
	check(p1.pose_override in poses or p1.pose_override == Celebration.ARMS_UP, "with their own poses (%s)" % p1.pose_override)
	await shot("celebration")
	await wait(200)
	check(p1.pose_override == Celebration.ARMS_UP, "then arms up")
	check(not main.celebration.big, "a plain Vs win: no confetti")
	await _end()
	# --- Blood off
	await _start("off")
	for k in 10: main.p1.weapon_hit.emit(main.p2)
	main.p2.struck.emit(main.p2.global_position, 20.0, 1, false)
	check(main.p2.blood == 0.0, "blood off: nobody bleeds")
	await _end()
	# --- Hardcore only: big hits don't cut, chairs can
	await _start("hardcore")
	for k in 30: main.p2.struck.emit(main.p2.global_position, 20.0, 1, false)
	check(main.p2.blood == 0.0, "hardcore only: big hits don't cut")
	for k in 10: main.p2.barbed_wire.emit()
	check(main.p2.blood > 0.0, "hardcore only: barbed wire does")
	await _end()
	# --- A title win: confetti
	await _start("on", "world")
	main._end_match(main.p1, "PINFALL")
	await wait(60)
	check(main.celebration.big, "a title win gets confetti and fireworks")
	await wait(60)
	await shot("title_confetti")
	await _end()
	print("blood and celebration: %d failures" % failures)
	quit(failures)
