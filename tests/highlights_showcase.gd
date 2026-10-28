extends SceneTree
# A clip of saved highlights: a CPU match, Save Highlight from the instant
# replay, then the menu's Highlights screen playing it back (TV camera, then
# Close-Up in slow motion). Needs a display:
#   xvfb-run godot --rendering-driver opengl3 --write-movie /full/path/highlights.avi --fixed-fps 60 -s tests/highlights_showcase.gd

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
	settings.stocks = 3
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
	await wait(720)
	main.pause_menu.open()
	await wait(20)
	main.pause_menu._replay_button.pressed.emit()
	await wait(90)
	main.replay._save_button.grab_focus()
	await wait(30)
	main.replay._save_button.pressed.emit()
	await wait(60)
	main.replay.stop()
	paused = false
	main.queue_free()
	await wait(2)
	var screen = load("res://scenes/highlights.tscn").instantiate()
	root.add_child(screen)
	await wait(120)
	var first: Button = screen._list.get_child(0).get_child(0)
	first.pressed.emit()
	await wait(300)
	var hl: Replay = screen._replay
	hl._camera_button.pressed.emit(); hl._camera_button.pressed.emit()  # Close-Up
	hl._speed_button.pressed.emit()  # 1/2x
	hl._seek(hl._frames[-1]["t"] - 4.0)
	hl.playing = true
	await wait(240)
	hl.stop()
	await wait(90)
	quit(0)
