extends SceneTree
# Checks the pause menu's instant replay: it records the last seconds of a
# CPU match, plays them back (the wrestlers move, the hit flashes go off),
# scrubs, changes speed and camera, and puts everything back after. Run
# from this folder with:
#   godot --headless -s tests/replay_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await wait(2)
	e = e.duplicate(); e.pressed = false
	Input.parse_input_event(e)
	await wait(2)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func view_of(main, w: Wrestler) -> WrestlerView:
	for c in main.arena.get_children():
		if c is WrestlerView and c.wrestler == w: return c
	return null

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.slots[0] = "CPU Hard"; settings.slots[1] = "CPU Hard"
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	var replay: Replay = main.replay
	check(replay != null and not replay.has_footage(), "a replay recorder, empty at the start")
	await wait(2)

	# Let the CPUs fight for a while (15 s: more than the replay keeps).
	var hits := [0]
	main.arena.fx.played.connect(func(m, _a): if m == &"hit": hits[0] += 1)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000 and hits[0] < 8:
		await wait(10)
	await wait(120)
	check(hits[0] > 0, "the CPUs landed hits (%d)" % hits[0])
	check(replay.has_footage(), "footage recorded")
	check(replay.length() <= Replay.SECONDS + 0.1, "keeps at most %.0f s (%.1f)" % [Replay.SECONDS, replay.length()])

	await press("menu")
	check(paused and main.pause_menu.is_open(), "paused")
	var v1 := view_of(main, main.p1)
	var live_pos := v1.position
	var live_frame := v1.sprite.frame
	var cam_live: Transform3D = main.arena.camera.global_transform
	var p1_pos: Vector2 = main.p1.global_position

	main.pause_menu._replay_button.pressed.emit()
	await wait(2)
	check(replay.active and replay.visible, "Instant Replay starts the replay")
	check(not main.pause_menu._main_page.visible, "the pause page hides meanwhile")
	var replay_fx := [0]
	main.arena.fx.child_entered_tree.connect(func(_n): if replay.active: replay_fx[0] += 1)
	# The last 5 seconds have the fighting in (the start can be the countdown).
	replay._seek(replay._frames[-1]["t"] - 5.0)
	replay.playing = true
	var positions := {}
	var frames := {}
	var t_play := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_play < 4500:
		await process_frame
		positions[v1.position.snapped(Vector3.ONE * 0.05)] = true
		frames[v1.sprite.frame] = true
	check(positions.size() > 3, "the wrestler moves in the replay (%d spots)" % positions.size())
	check(frames.size() > 1, "...and animates (%d frames)" % frames.size())
	check(main.p1.global_position == p1_pos, "the match itself stays paused")
	check(replay_fx[0] > 0, "hit flashes go off again in the replay (%d)" % replay_fx[0])

	# Scrub, slow motion, cameras.
	replay._timeline.value = 0.5
	await wait(2)
	check(not replay.playing and absf(replay._t - replay._frames[0]["t"] - 0.5) < 0.05, "the timeline scrubs (and pauses)")
	replay._speed_button.pressed.emit()
	check(is_equal_approx(Engine.time_scale, 0.5), "Speed: 1/2x slows it down")
	replay._play_button.pressed.emit()
	var t_before: float = replay._t
	await wait(30)
	check(replay.playing and replay._t > t_before, "Play carries on")
	for i in Replay.CAMERAS.size() - 1:
		replay._camera_button.pressed.emit()
		await wait(10)
		check(main.arena.camera.global_transform.origin.distance_to(cam_live.origin) > 0.01, "camera: %s" % Replay.CAMERAS[replay.camera_index])
	replay._camera_button.pressed.emit()
	check(replay.camera_index == 0, "cameras cycle back to TV")
	# Play to the end: it stops there, and Play starts it again.
	replay._speed_button.pressed.emit(); replay._speed_button.pressed.emit()
	replay._seek(replay._frames[-1]["t"] - 0.1)
	replay.playing = true
	await wait(20)
	check(not replay.playing, "stops at the end")
	replay.toggle_play()
	check(replay.playing and replay._t < replay._frames[0]["t"] + 0.1, "Play at the end starts it over")

	# Esc: back to the pause menu, everything where it was.
	await press("menu")
	check(not replay.active and main.pause_menu._main_page.visible and paused, "Esc goes back to the pause menu")
	check(v1.position.is_equal_approx(live_pos) and v1.sprite.frame == live_frame, "the wrestler is back where the match is")
	check(main.arena.camera.global_transform.origin.is_equal_approx(cam_live.origin), "so is the camera")
	check(is_equal_approx(Engine.time_scale, 1.0), "normal speed again")
	await press("menu")
	await wait(3)
	check(not paused, "Esc again resumes the match")
	var p2_pos: Vector2 = main.p2.global_position
	var t_on := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_on < 1500: await wait(5)
	check(main.p1.global_position != p1_pos or main.p2.global_position != p2_pos, "the match carries on")

	# Resume straight from inside the replay (the touch pause button) is safe too.
	await press("menu")
	main.pause_menu._replay_button.pressed.emit()
	await wait(5)
	main.pause_menu.resume()
	await wait(4)
	check(not paused and not replay.active, "resuming from the replay closes it")

	# Training: an empty recorder says so instead of opening.
	settings.mode = settings.Mode.TRAINING
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	paused = false
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	main.pause_menu.open()
	main.pause_menu._replay_button.pressed.emit()
	check(not main.replay.active and main.pause_menu._status.text.begins_with("Nothing"), "nothing to replay yet")
	paused = false
	print("DONE, %d failures" % fails)
	quit(fails)
