extends SceneTree
# Custom entrances: the Entrance tab in Create a Wrestler, then two made-up
# wrestlers' entrances (runway flames, strobe, blue lights, a slide under the
# ropes and fireworks; then lights out in purple, stepping over the top rope).
# Record it with:
#   godot --write-movie /full/path/custom.avi --fixed-fps 30 --resolution 1280x720 -s tests/custom_entrance_showcase.gd
var frame := 0

func wait(n: int) -> void:
	for i in n:
		await process_frame
		frame += 1

func _init() -> void:
	await process_frame
	Roster.use_save_file("user://showcase_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	var settings = root.get_node("GameSettings")

	# The Entrance tab, going through some picks.
	var maker = load("res://scenes/creator.tscn").instantiate()
	root.add_child(maker)
	await wait(5)
	maker.entry["name"] = "Neon Nate"
	maker.entry["entrance"] = {"style": "flyer", "pyro": "Blue", "pose": "", "fx": "", "lights": "", "light": "", "way_in": ""}
	maker._show_tab(4)
	await wait(30)
	for step in [["fx", Entrance.PYRO_KINDS.keys(), 6], ["lights", Entrance.LIGHTS.keys(), 4],
			["light", Entrance.LIGHT_COLORS, 1], ["way_in", Entrance.WAYS_IN.keys(), 2]]:
		for k in step[2]:
			maker._step_entrance(step[0], step[1], 1)
			maker._refresh()
			await wait(8)
		await wait(20)
	var first: String = maker.save()
	await wait(20)
	maker.open("")
	maker.entry["name"] = "The Hollow"
	maker.entry["entrance"] = {"style": "dark", "pyro": "Purple", "pose": "throat_slash", "fx": "posts",
			"lights": "dark", "light": "pyro", "way_in": "over"}
	var second: String = maker.save()
	maker.queue_free()
	await wait(2)

	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots = ["CPU Normal", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = first
	settings.characters[1] = second
	settings.entrances = true
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	while main.entrance != null and frame < 30 * 60:
		await wait(1)
	await wait(45)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	quit()
