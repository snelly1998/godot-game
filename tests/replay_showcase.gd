extends SceneTree
# A clip of the instant replay: a CPU match, then pause, Instant Replay, the
# TV camera at full speed, then Ringside in slow motion. Needs a display:
#   xvfb-run godot --rendering-driver opengl3 --write-movie /full/path/replay.avi --fixed-fps 60 -s tests/replay_showcase.gd

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func _initialize() -> void:
	var settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.slots[0] = "CPU Hard"; settings.slots[1] = "CPU Hard"
	settings.characters.assign(["boulder", "rayo"])
	_run()

func _run() -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(600)
	main.pause_menu.open()
	await wait(30)
	main.pause_menu._replay_button.grab_focus()
	await wait(30)
	main.pause_menu._replay_button.pressed.emit()
	var replay: Replay = main.replay
	replay._seek(replay._frames[-1]["t"] - 6.0)
	await wait(200)
	replay._camera_button.pressed.emit()
	replay._speed_button.pressed.emit()
	replay._seek(replay._frames[-1]["t"] - 4.0)
	replay.playing = true
	await wait(300)
	replay._camera_button.pressed.emit()
	await wait(180)
	replay.stop()
	await wait(40)
	quit()
