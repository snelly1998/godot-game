extends SceneTree
# Face/heel and run-ins (scripts/interference.gd): every wrestler has a side,
# the menu setting, who runs in and who they help, that they can't be pinned
# or win, and that they leave again. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/interference_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String, chars: Array, percent: int):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.interference = percent
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"
	settings.slots[2] = "Off"; settings.slots[3] = "Off"
	for i in chars.size():
		settings.characters[i] = chars[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	while not main._started:
		await wait(1)
	return main

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.stocks = 1
	settings.entrances = false

	# --- Faces and heels ---
	var sides := {"face": 0, "heel": 0}
	var all_set := true
	for id in Roster.ORDER:
		var a = Roster.WRESTLERS[id].get("align", "")
		all_set = all_set and (a == "face" or a == "heel")
		sides[Roster.alignment(id)] += 1
	check(all_set, "every built-in wrestler is a face or a heel")
	check(sides["face"] > 0 and sides["heel"] > 0, "there are both (%d faces, %d heels)" % [sides["face"], sides["heel"]])
	check(Roster.alignment("hank") == "face" and Roster.alignment("mcmann") == "heel", "Hank's a face, McMann's a heel")

	# --- The menu ---
	check(settings.interference == 20, "interference is 20% by default")
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	settings.match_type = "standard"
	menu._refresh()
	check(menu._interference_button.text.contains("20%") and menu._interference_button.visible, "the Vs page shows it (%s)" % menu._interference_button.text)
	menu._cycle_interference()
	check(settings.interference == 30, "pressing it goes up to 30%")
	for i in 4:
		menu._cycle_interference()
	check(settings.interference == 0 and menu._interference_button.text.contains("Off"), "...and round to Off")
	settings.match_type = "rumble"
	menu._refresh()
	check(not menu._interference_button.visible, "hidden for Over the Top")
	menu.queue_free()

	# --- Off means never ---
	# (Wrestlers in no stable or tag team: their stablemates would come instead, see tag_teams_test.)
	var main = await start_match("standard", ["rayo", "silas"], 0)
	check(main.interference == null, "0%: no run-ins")
	main = await start_match("standard", ["rayo", "silas"], 100)
	check(main.interference != null and main.interference.will_happen(), "100%: someone will run in")

	# --- Face vs heel: they help their own kind ---
	var w: Wrestler = main.interference.run_in()
	var helping: Wrestler = main.interference.helping
	check(w != null and w.run_in and w.is_inside_tree(), "someone runs in (%s)" % (w.character if w else "nobody"))
	check(helping != null and Roster.alignment(w.character) == Roster.alignment(helping.character),
			"a %s comes to help the %s (%s)" % [Roster.alignment(w.character), Roster.alignment(helping.character) if helping else "-", helping.character if helping else "-"])
	check(w.team == helping.team and w.is_foe(main.wrestlers[1 - main.wrestlers.find(helping)]), "on their team, against the other one")
	check(not main.wrestlers.has(w) and w.character != "rayo" and w.character != "silas", "not one of the wrestlers in the match")
	check(not w.pins_allowed, "a run-in can't pin anyone")
	var other: Wrestler = main.wrestlers[1 - main.wrestlers.find(helping)]
	await wait(30)
	# Lay the run-in out next to the other wrestler: no pinning them.
	w.global_position = other.global_position + Vector2(30, 0)
	w.depth = other.depth
	w._knock_down(true, Vector2.ZERO)
	await wait(40)
	other.global_position = w.global_position + Vector2(20, 0)
	check(other._pin_target() != w, "nobody can pin a run-in")

	# They leave once their time's up.
	main.interference._stay_left = 0.0
	var frames := 0
	while w.state != Wrestler.State.OUT and frames < 60 * 14:
		await wait(1)
		frames += 1
	check(w.state == Wrestler.State.OUT and not main.arena.camera.wrestlers.has(w), "they leave again (%.1fs)" % (frames / 60.0))
	check(frames < 60 * 11 or main.interference._leave_time > 0.0, "walked out or timed out")

	# --- Everyone's a face: a heel comes to spoil it ---
	main = await start_match("standard", ["rayo", "clover"], 100)
	w = main.interference.run_in()
	check(w != null and Roster.alignment(w.character) == "heel" and main.interference.helping == null, "all faces: a heel runs in (%s)" % (w.character if w else "nobody"))
	check(w.is_foe(main.wrestlers[0]) and w.is_foe(main.wrestlers[1]), "...against both of them")

	# --- A match with a run-in still finishes, and the run-in never wins ---
	main = await start_match("standard", ["boulder", "ronan"], 100)
	main.interference._time_left = 1.0
	frames = 0
	while not main._game_over and frames < 60 * 240:
		await wait(1)
		frames += 1
	var ran: Wrestler = main.interference.wrestler
	check(ran != null, "the run-in happened in a CPU match")
	check(main._game_over, "the CPU match still finished (%.0fs)" % (frames / 60.0))
	await wait(60 * 12)
	check(ran == null or ran.state == Wrestler.State.OUT, "the run-in has gone once it's over")

	# --- Create a Wrestler: pick a side ---
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var creator = load("res://scenes/creator.tscn").instantiate()
	root.add_child(creator)
	await wait(2)
	check(creator._align() == "face", "a new wrestler starts as a face")
	creator._toggle_align()
	check(creator.make_entry().get("align") == "heel", "...and can be made a heel")

	print("\n%s (%d failed)" % ["ALL PASSED" if fails == 0 else "SOME FAILED", fails])
	quit(1 if fails > 0 else 0)
