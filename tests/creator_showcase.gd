extends SceneTree
# A clip of Create a Wrestler, then the new wrestler's ring entrance and
# their opponent's. Record it with:
#   godot --write-movie /abs/path/clip.avi --fixed-fps 30 --resolution 1280x720 -s tests/creator_showcase.gd

var settings

func wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += 1.0 / 30.0

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	if root.get_node_or_null("Audio") == null:
		var audio = load("res://scripts/audio.gd").new()
		audio.name = "Audio"
		root.add_child(audio)
	_run()

func _run() -> void:
	Roster.use_save_file("user://showcase_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	seed(11)
	var c = load("res://scenes/creator.tscn").instantiate()
	root.add_child(c)
	await wait(1.0)
	# Build "Mad Dog Malone" step by step.
	c._set_name("Mad Dog Malone")
	c._build_rows()
	c.look = {"trunks": [40, 90, 210, 255], "boots": [30, 30, 36, 255], "mask": null,
			"look": {"skin": [214, 156, 112, 255], "skin_d": [170, 116, 80, 255], "hair": "none", "torso": 10}}
	c._look_dirty()
	c._refresh()
	await wait(0.8)
	for step in [["hair", 3], ["face", 1]]:
		for i in step[1]:
			if step[0] == "hair":
				c._set_look("hair", c._step_pick(c.HAIRS, c.look["look"].get("hair", "top"), 1))
			else:
				c._set_face(c._step_pick(c.FACES, c._face(), 1))
			c._refresh()
			await wait(0.45)
	c._set_color("hair_color", [210, 90, 40, 255])
	c._set_face("both")
	c._set_color("beard_color", [210, 90, 40, 255])
	c._refresh()
	await wait(0.8)
	c._show_tab(1)
	await wait(0.5)
	for col in [[220, 50, 50, 255], [240, 200, 60, 255], [30, 140, 140, 255]]:
		c._set_color("trunks", col)
		c._refresh()
		await wait(0.4)
	c._set_color("cuffs", [240, 200, 60, 255])
	c._set_head("hat")
	c._set_color("head_color", [30, 30, 36, 255])
	c._set_color("head_trim", [240, 200, 60, 255])
	c._set_color("glasses", [30, 30, 36, 255])
	c._set_prop("cans")
	c._build_rows()
	await wait(1.3)
	c._show_tab(2)
	c.build["size"] = 3
	c._stats_changed = true
	c._step_points("power", 1)
	c._refresh()
	await wait(1.2)
	c._show_tab(3)
	c.entry["finisher"] = "ice_cold_stunner"
	c.entry["signature"] = "signature_flying_forearm"
	c.entry["signature_name"] = "MAD DOG KICK"
	c._build_rows()
	await wait(1.2)
	c._show_tab(4)
	c.entry["theme"] = "boulder"
	c.entry["entrance"] = {"style": "pyro", "pyro": "Gold", "pose": "toast"}
	c._build_rows()
	await wait(1.2)
	var id: String = c.save()
	await wait(1.0)
	c.queue_free()

	# The match: Mad Dog vs the Night Warden, entrances on.
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = id
	settings.characters[1] = "digger"
	settings.entrance_pending = true
	settings.items = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var t := 0.0
	while not main._started and t < 60.0:
		await wait(0.1)
		t += 0.1
	await wait(1.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	quit()
