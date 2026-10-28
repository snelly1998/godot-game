extends SceneTree
# A clip of a run-in: a face vs heel CPU match, then someone from the back
# runs in to help one of them, brawls, and leaves. Needs a display:
#   xvfb-run godot --rendering-driver opengl3 --write-movie /full/path/run_in.avi --fixed-fps 60 -s tests/interference_showcase.gd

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
	settings.interference = 100
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"
	settings.characters.assign(["hank", "ronan", "", ""])
	_run()

func _run() -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started:
		await wait(1)
	await wait(240)
	main.interference.run_in()
	main.interference._stay_left = 14.0
	await wait(60 * 22)
	quit()
