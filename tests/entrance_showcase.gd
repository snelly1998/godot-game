extends SceneTree
# The ring entrances: out of the tunnel, down the runway, up the steps. Record it with:
#   godot --write-movie /full/path/entrance.avi --fixed-fps 30 -s tests/entrance_showcase.gd
# Add "shots=/full/path/folder" to save a screenshot every second instead.
var shots_dir := ""
var frame := 0

func wait(n: int) -> void:
	for i in n:
		await process_frame
		frame += 1
		if shots_dir != "" and frame % 30 == 0:
			root.get_texture().get_image().save_png("%s/shot_%03d.png" % [shots_dir, frame / 30])

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots_dir = a.trim_prefix("shots=")
	await process_frame
	var settings = root.get_node("GameSettings")
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots = ["CPU Normal", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = "clint"
	settings.characters[1] = "colossus"
	settings.entrances = true
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	while main.entrance != null and frame < 30 * 40:
		await wait(1)
	await wait(60)
	quit()
