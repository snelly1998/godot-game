extends SceneTree
# Create a Wrestler: drawing sheets in the game, saving, the select screen
# and the match picking them up, and editing a built-in. Run with:
#   godot --headless -s tests/creator_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	# Saves go to their own file, so the test doesn't touch your wrestlers.
	Roster.use_save_file("user://test_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()

	# The in-game drawing matches the art made by tools/gen_sprites.py (a
	# handful of pixels can differ: the game rounds a little differently).
	for sheet_name in ["hank_a", "rayo_a", "johnny_b", "mangler_a"]:
		var img := SpriteMaker.sheet(SpriteMaker.builtin_look(sheet_name))
		var ref := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % sheet_name))
		ref.convert(Image.FORMAT_RGBA8)
		var diff := 0
		for y in ref.get_height():
			for x in ref.get_width():
				if ref.get_pixel(x, y) != img.get_pixel(x, y):
					diff += 1
		check(img.get_size() == ref.get_size() and diff < 30, "%s drawn in the game matches the art (%d pixels differ)" % [sheet_name, diff])

	# Make a wrestler in the editor.
	var creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	check(creator.editing == "", "the editor starts on a new wrestler")
	creator._set_name("Test Tornado")
	creator._set_head("mask")
	creator._set_outfit("suit")
	creator._set_prop("guitar")
	creator._step_points("power", 1)  # 4 + 3 + 3 = 10: that's all the points.
	creator._step_points("speed", 1)
	check(creator.build["power"] == 4 and creator.build["speed"] == 3, "stat points run out at %d" % creator.POINTS)
	creator._step_points("air", -1)
	creator._step_points("power", 1)
	check(creator.build["power"] == 5 and creator.build["air"] == 2, "take one off to put one on")
	creator.build["size"] = 4  # Giant.
	creator.entry["finisher"] = "tombstone_drop"
	creator.entry["entrance"]["style"] = "dark"
	for tab in creator.TABS.size():
		creator._show_tab(tab)  # Every tab builds without errors.
	await wait(2)
	var id: String = creator.save()
	check(id.begins_with(Roster.CUSTOM_PREFIX) and Roster.is_custom(id), "saved as a made-up wrestler (%s)" % id)
	check(FileAccess.file_exists(Roster.save_path), "saved to disk")
	creator.queue_free()
	await wait(2)

	# It's still there after a restart.
	Roster.reload_saves()
	check(Roster.ids().has(id) and Roster.info(id)["name"] == "Test Tornado", "loads back from disk")
	var d := Roster.info(id)
	check(d["tag"] == "TORNADO" and d["finisher"] == "tombstone_drop" and d["jumps"] is int, "name, finisher and stats saved")
	var sheet := Roster.sheet(id)
	check(sheet != null and Vector2i(sheet.get_size()) == SpriteMaker.sheet_size(), "their sprite sheet is drawn")
	check(Roster.sheet(id, true) != sheet, "mirror matches get other colors")

	# Character select shows them, and the match uses them.
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "Human"
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	check(select._ids.size() == Roster.ORDER.size() + 1 and select._ids[-1] == id, "on the character select screen")
	select._cursor[0] = select._ids.find(id)
	select._pick(0)
	select._cursor[1] = 0
	select._pick(1)
	check(settings.characters[0] == id, "picked them")
	check(settings.entrance_pending, "picking starts the entrances")
	select.queue_free()
	await wait(2)
	settings.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	var p1: Wrestler = main.get_node("Gameplay/Player1")
	check(p1.character == id and p1.finisher == "tombstone_drop" and p1.sprite_scale > 1.2, "the match uses them (a giant with the Tombstone)")
	check(main.get_node("HUD/P1Name").text == "TORNADO", "HUD shows the short name (%s)" % main.get_node("HUD/P1Name").text)
	main.queue_free()
	await wait(2)

	# Edit a built-in: only what changed is saved, and Reset puts it back.
	creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	creator.open("hank")
	check(creator.build["size"] == 2 or creator.build["size"] == 3, "Hank's size worked out from his stats")
	creator.entry["name"] = "Hulking Hank"
	creator.save()
	check(Roster.is_edited("hank") and Roster.info("hank")["name"] == "Hulking Hank", "renamed a built-in")
	check(Roster.info("hank")["power"] == Roster.original("hank")["power"], "untouched stats stay exactly as they were")
	check(Roster.sheet("hank").resource_path.ends_with("hank_a.png"), "untouched look keeps the original art")
	creator._set_look("hair", "long")
	creator.save()
	check(not Roster.sheet("hank").resource_path.ends_with("hank_a.png"), "a changed look is drawn")
	creator._delete()
	creator._delete()  # Press twice to be sure.
	check(not Roster.is_edited("hank") and Roster.info("hank")["name"] == "Hurricane Hank", "reset to the original")
	creator.open(id)
	creator._delete()
	creator._delete()
	check(not Roster.has(id), "deleted the made-up one")
	creator.queue_free()
	await wait(2)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("\n%d failed" % fails if fails else "\nAll creator tests passed")
	quit(1 if fails else 0)
