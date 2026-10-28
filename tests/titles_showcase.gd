extends SceneTree
# Title belts: the champion walks out wearing the World title, holds it up,
# the ref shows it off, and a new champion holds it up at the end. Record with:
#   godot --write-movie /full/path/titles.avi --fixed-fps 30 -s tests/titles_showcase.gd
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
	Titles.use_file("user://showcase_titles.cfg")
	Titles.crown_vs("world", ["hank"])
	var settings = root.get_node("GameSettings")
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.title_match = "world"
	settings.interference = 0
	settings.slots = ["CPU Normal", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = "clint"
	settings.characters[1] = "hank"
	settings.entrances = true
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	await wait(90)
	main.entrance.skip()  # Just a taste of the challenger.
	while main.entrance != null and frame < 30 * 40:
		await wait(1)
	await wait(30 * 6)
	main._end_match(main.p1, "PINFALL")
	await wait(30 * 5)
	quit()
