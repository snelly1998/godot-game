extends SceneTree
# Checks saved highlights: Save Highlight in the instant replay writes a clip
# to user://highlights, finishers don't save themselves, the oldest go once
# there are too many, and the
# menu's Highlights screen lists them, plays one back and deletes it. Run
# from this folder with:
#   godot --headless -s tests/highlights_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func wait_ms(ms: int) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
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

func clear_highlights() -> void:
	for info in HighlightStore.list():
		HighlightStore.delete(info["id"])
	DirAccess.remove_absolute(HighlightStore.INDEX)

func _run() -> void:
	clear_highlights()
	check(HighlightStore.list().is_empty(), "no highlights to start")
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.slots[0] = "CPU Hard"; settings.slots[1] = "CPU Hard"
	settings.characters.assign(["boulder", "rayo"])
	settings.stocks = 5  # (So the match is still on for the big moments.)
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	var replay: Replay = main.replay
	await wait_ms(9000)

	# Save Highlight from the instant replay.
	await press("menu")
	main.pause_menu._replay_button.pressed.emit()
	await wait(30)
	check(replay.active and replay._save_button != null, "the instant replay has a Save Highlight button")
	replay._save_button.pressed.emit()
	await wait(5)
	var list := HighlightStore.list()
	check(list.size() == 1, "Save Highlight keeps one (%d)" % list.size())
	check(replay._save_button.text == "Saved!" and replay._save_button.disabled, "...and says so")
	if list.size() > 0:
		check(list[0]["title"] == "Instant Replay", "titled Instant Replay")
		check(list[0]["match"] == "Sunny Tavita vs El Rayo", "says who was in it (%s)" % list[0]["match"])
		check(list[0]["length"] > 5.0, "the whole replay (%.1f s)" % list[0]["length"])
		check(FileAccess.file_exists(HighlightStore.path(list[0]["id"])), "the clip's file is there")
	check(replay.active, "still watching the replay after saving")
	await press("menu")
	await press("menu")
	await wait(3)
	check(not paused, "back to the match")
	# Big moments don't save themselves (that stalled the match for a moment).
	main.p1.finisher_impact.emit("Test Bomb")
	main.p2.table_broken.emit()
	await wait_ms(4500)
	check(HighlightStore.list().size() == 1, "finishers and table spots don't save themselves (%d)" % HighlightStore.list().size())
	main.queue_free()
	await wait(5)

	# The Highlights screen.
	var screen = load("res://scenes/highlights.tscn").instantiate()
	root.add_child(screen)
	await wait(5)
	var rows: Array = screen._list.get_children()
	check(rows.size() == 1, "the Highlights screen lists it (%d)" % rows.size())
	check(not screen._empty.visible, "no empty message")
	var mine: Button = null
	for r in rows:
		if (r.get_child(0) as Button).text.begins_with("Instant Replay"):
			mine = r.get_child(0)
	check(mine != null, "the one you saved is there")
	mine.pressed.emit()
	await wait(5)
	var hl: Replay = screen._replay
	check(hl != null and hl.active and not screen._ui.visible, "picking one plays it")
	check(hl._save_button == null and hl._title_label.text == "Instant Replay", "titled, no Save button")
	var cam: Camera3D = screen.get_viewport().get_camera_3d()
	check(cam != null and screen._stage.is_ancestor_of(cam), "seen through the highlight's own camera")
	# The wrestlers move in it.
	var sprite: Sprite3D = null
	for id in hl._view_ids:
		var v := instance_from_id(id) as Node3D
		if v:
			sprite = v.get_node_or_null("Pivot/Sprite3D")
			break
	check(sprite != null, "the wrestler views came along")
	var spots := {}
	var frames := {}
	hl._seek(hl._frames[-1]["t"] - 5.0)
	hl.playing = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and sprite:
		await process_frame
		spots[sprite.global_position.snapped(Vector3.ONE * 0.05)] = true
		frames[sprite.frame] = true
	check(spots.size() > 3 and frames.size() > 1, "the wrestlers move and animate in it (%d spots, %d frames)" % [spots.size(), frames.size()])
	check(sprite != null and sprite.texture != null, "with their sprites")
	hl._camera_button.pressed.emit()
	await wait(5)
	check(hl.camera_index == 1, "the cameras work in it")
	await press("menu")
	await wait(3)
	check(screen._replay == null and screen._ui.visible and screen._stage == null, "Esc goes back to the list")
	await wait(3)
	# Delete: press twice.
	var row: Control = screen._list.get_child(0)
	var del: Button = row.get_child(1)
	del.pressed.emit()
	check(HighlightStore.list().size() == 1 and del.text == "Sure?", "Delete asks first")
	del.pressed.emit()
	await wait(3)
	check(HighlightStore.list().is_empty(), "...then deletes it")
	screen.queue_free()
	await wait(3)

	# Too many: the oldest go.
	for i in HighlightStore.MAX_CLIPS + 3:
		var n := Node3D.new()
		var ps := PackedScene.new()
		ps.pack(n)
		n.free()
		ps.set_meta("info", {"title": "Filler %d" % i, "match": "", "length": 1.0})
		HighlightStore.write(ps)
	list = HighlightStore.list()
	check(list.size() == HighlightStore.MAX_CLIPS, "never more than %d (%d)" % [HighlightStore.MAX_CLIPS, list.size()])
	clear_highlights()
	print("DONE, %d failures" % fails)
	quit(fails)
