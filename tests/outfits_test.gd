extends SceneTree
# Alternate outfits: everyone has some, picking one on character select, the
# match wearing it (and mirror matches), and saving outfits in Create a
# Wrestler. Run with:
#   godot --headless -s tests/outfits_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(2)
	Input.action_release(action)
	await wait(2)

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
	Roster.use_save_file("user://test_outfits_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()

	# Everyone has their two sheets and at least two extras, all different.
	for id in Roster.ORDER:
		var count := Roster.outfit_count(id)
		var looks := []
		for n in count:
			looks.append(JSON.stringify(Roster.outfit_look(id, n), "", true))
		var unique := {}
		for l in looks:
			unique[l] = true
		check(count >= 4 and unique.size() == count, "%s: %d outfits, all different" % [id, count])
		var face: Image = SpriteMaker.frame(Roster.outfit_look(id, 2), 0)
		check(face.get_width() == 48 and not face.is_invisible(), "%s: '%s' draws" % [id, Roster.outfit_name(id, 2)])
	var alt := Roster.outfit_look("hank", 2)
	check(alt["look"]["skin"] == Roster.look_of("hank")["look"]["skin"], "an outfit keeps their skin")
	check(Roster.outfit_look("mangler", 2)["mask"] == null, "the Mangler can take the mask off")

	# Character select: Heavy changes the outfit.
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "Human"
	settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hank"; settings.characters[1] = "hank"
	settings.outfits.assign([0, 0, 0, 0])
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	check(select._worn(0) == 0 and select._worn(1) == 1, "both on Hank: P2 shows the alternate")
	await tap("p1_heavy"); await tap("p1_heavy")
	check(select._outfit[0] == 2, "P1 pressed Heavy twice: outfit 3")
	check(select._info[0]["outfit"].text.contains(Roster.outfit_name("hank", 2)), "P1's panel names it (%s)" % select._info[0]["outfit"].text)
	check(select._worn(1) == 0, "P2 is back in the main gear")
	await tap("p2_heavy"); await tap("p2_heavy")
	check(select._worn(1) == 3, "P2 picks the same outfit: they get the next one (%d)" % select._worn(1))
	await tap("p1_right"); await tap("p1_left")
	check(select._outfit[0] == 0, "moving off and back puts the main gear on")
	await tap("p1_heavy"); await tap("p1_heavy")
	await tap("p1_jump"); await tap("p2_jump")
	check(select._starting and settings.outfits[0] == 2 and settings.outfits[1] == 2, "outfits saved (%s)" % [settings.outfits])
	select.queue_free()
	await wait(2)

	# The match wears them.
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	var p1: Wrestler = main.get_node("Gameplay/Player1")
	var p2: Wrestler = main.get_node("Gameplay/Player2")
	check(p1.sprite_sheet == Roster.outfit_sheet("hank", 2), "P1 wears outfit 3")
	check(p2.get_meta("outfit") == 3 and p2.sprite_sheet == Roster.outfit_sheet("hank", 3), "P2 wears outfit 4")
	check(Vector2i(p1.sprite_sheet.get_size()) == SpriteMaker.sheet_size(), "the whole sheet is drawn")
	main.queue_free()
	await wait(2)
	settings.outfits.assign([0, 0, 0, 0])

	# Create a Wrestler: add an outfit, change it, save.
	var creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	creator._set_name("Outfit Tester")
	creator._set_color("trunks", [220, 50, 50, 255])
	creator._show_tab(1)
	creator._add_outfit()
	check(creator.gear.size() == 2 and creator.wearing == 1, "added an outfit and put it on")
	creator._set_color("trunks", [40, 90, 210, 255])
	creator._step_skin(1)  # The body changes on every outfit.
	var skin: Array = (creator.look["look"]["skin"] as Array).map(func(v): return int(v))
	for tab in creator.TABS.size():
		creator._show_tab(tab)
	var id: String = creator.save()
	creator.queue_free()
	await wait(2)
	Roster.reload_saves()
	check(Roster.outfit_count(id) == 3, "saved with one extra outfit (%d)" % Roster.outfit_count(id))
	check(Roster.outfit_look(id, 2)["trunks"] == [40.0, 90.0, 210.0, 255.0], "the extra outfit has blue trunks")
	check(Roster.outfit_look(id, 0)["trunks"] == [220.0, 50.0, 50.0, 255.0], "the main gear is still red")
	check((Roster.outfit_look(id, 0)["look"]["skin"] as Array).map(func(v): return int(v)) == skin, "changing the skin in the extra outfit changed the main look too")

	# Taking it off again.
	creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	creator.open(id)
	check(creator.gear.size() == 2, "the editor opens their outfits")
	creator._wear(1)
	creator._remove_outfit()
	creator.save()
	creator.queue_free()
	await wait(2)
	Roster.reload_saves()
	check(Roster.outfit_count(id) == 2, "outfit removed: just the main gear and alternate")

	# A built-in: editing one of their outfits keeps the rest.
	creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	creator.open("clint")
	check(creator.gear.size() == Roster.outfit_count("clint") - 1, "Hollis's outfits are in the editor")
	creator._wear(1)
	creator._set_color("boots", [240, 240, 240, 255])
	creator.save()
	creator.queue_free()
	await wait(2)
	Roster.reload_saves()
	check(Roster.outfit_look("clint", 2)["boots"] == [240.0, 240.0, 240.0, 255.0], "Hollis's outfit 3 got white boots")
	check(Roster.sheet("clint").resource_path.ends_with("clint_a.png"), "his main gear still uses the original art")
	Roster.remove("clint")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
