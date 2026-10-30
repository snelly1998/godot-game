extends SceneTree
# godot --headless --fixed-fps 60 -s tests/designer_test.gd
# Screenshots: SHOT_DIR=/abs/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s tests/designer_test.gd
# Ring & Belts (scripts/designer.gd): your own ring's colors and apron
# writing (RingDesign), and your own belt looks (Titles.design).
var settings
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: failures += 1

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _row(screen: Control, name_text: String) -> Button:
	for c in screen._rows.get_children():
		if c is Button and str(c.get_meta("name", "")) == name_text: return c
	return null

func _run() -> void:
	RingDesign.use_file("user://ring_design_test.cfg")
	Titles.use_design_file("user://belt_designs_test.cfg")
	check(not RingDesign.is_on() and RingDesign.color("mat", Color.BLACK) == Color.BLACK, "the game's own ring to start with")
	var screen: Control = load("res://scenes/designer.tscn").instantiate()
	screen.menu_scene = ""
	root.add_child(screen)
	await wait(5)
	# --- The ring
	_row(screen, "Use My Ring").pressed.emit()
	check(RingDesign.is_on(), "Use My Ring turns it on")
	var mat := _row(screen, "Mat")
	mat.pressed.emit()
	check(RingDesign.pick("mat") == "Grey", "pressing the Mat steps its color on (%s)" % RingDesign.pick("mat"))
	var left := InputEventAction.new()
	left.action = "ui_left"
	left.pressed = true
	mat.gui_input.emit(left)
	mat.gui_input.emit(left)
	check(RingDesign.pick("mat") == "White", "left steps it back (%s)" % RingDesign.pick("mat"))
	check("White" in mat.text, "the row shows the color")
	for k in 13: _row(screen, "Top Rope").pressed.emit()
	for k in 3: _row(screen, "Apron").pressed.emit()
	for k in 2: _row(screen, "Turnbuckle Pads").pressed.emit()
	screen._text_edit.text = "JARED'S RING"
	screen._text_edit.text_changed.emit("JARED'S RING")
	check(RingDesign.text == "JARED'S RING" and RingDesign.apron_text() == "JARED'S RING", "the apron writing saves")
	check(RingDesign.color("mat", Color.BLACK) == RingDesign.color_named("White"), "a match uses your colors")
	await wait(10)
	await shot("designer_ring")
	# It's saved: load it again.
	var saved_pick := RingDesign.pick("rope_top")
	RingDesign._loaded = false
	RingDesign.picks = {}
	check(RingDesign.pick("rope_top") == saved_pick and RingDesign.is_on(), "the ring is saved (%s)" % saved_pick)
	# --- A match in it
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.interference = 0
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hank"; settings.characters[1] = "rex"
	screen.hide()
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	check(main.show_title == "JARED'S RING", "Vs: your writing on the apron")
	check(main.arena._rope_color(main.ring, 2) == RingDesign.color_named(saved_pick), "and your top rope's color")
	await wait(30)
	await shot("designer_ring_match")
	main.queue_free()
	await wait(5)
	screen.show()
	# --- The belts
	screen._show("belts")
	await wait(2)
	var before := Titles.held_image("world")
	var plain_sheet: Texture2D = Roster.sheet("hank", false, "world")
	_row(screen, "Plate").pressed.emit()
	_row(screen, "Strap").pressed.emit()
	check(Titles.designed("world") and Titles.design_pick("world", "plate") != "", "the World title has a design now")
	check(Titles.held_image("world").get_data() != before.get_data(), "the belt held up looks different")
	check(Roster.sheet("hank", false, "world") != plain_sheet, "and so does it round a champion's waist")
	_row(screen, "Plate Shape").pressed.emit()
	check(Titles.style_of("world") == "tv", "the plate shape changes (%s)" % Titles.style_of("world"))
	await wait(5)
	await shot("designer_belts")
	_row(screen, "Belt").pressed.emit()
	check(screen.belt == "tv" and not Titles.designed("tv"), "the next belt has its own look")
	screen.belt = "world"
	_row(screen, "Reset This Belt").pressed.emit()
	check(not Titles.designed("world") and Titles.held_image("world").get_data() == before.get_data(), "Reset puts the belt back")
	screen._show("ring")
	_row(screen, "Reset the Ring").pressed.emit()
	check(RingDesign.picks.is_empty() and RingDesign.text == "", "Reset the Ring puts the colors back")
	RingDesign.use_file("user://ring_design_test.cfg")
	Titles.use_design_file("user://belt_designs_test.cfg")
	print("designer: %d failures" % failures)
	quit(failures)
