extends SceneTree
# Managers at ringside (scripts/managers.gd, scripts/manager.gd): who's who,
# who comes out with whom, the select screen's pick, every trick (the ref
# distracted and not counting, a weapon slid in, salt, a cheap shot, a rally),
# the entrance walk, and their career storylines. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/manager_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String, chars: Array, picks: Array = ["auto", "auto"], entrances := false):
	for c in root.get_children():
		if c.name != "GameSettings" and c.name != "Audio": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.interference = 0
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"
	settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.entrances = entrances
	settings.entrance_pending = entrances
	for i in chars.size():
		settings.characters[i] = chars[i]
		settings.managers[i] = picks[i] if i < picks.size() else "auto"
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	return main

func until_started(main) -> void:
	var n := 0
	while not main._started and n < 60 * 90:
		await wait(1)
		n += 1

## Both wrestlers stand still (no CPU thinking) so a trick can be set up by hand.
func freeze(main) -> void:
	for w in main.wrestlers:
		w.can_act = false
		w.velocity = Vector2.ZERO

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.stocks = 1

	# --- Who's who ---
	check(Managers.ids().size() == 7, "seven managers")
	var sheets_ok := true
	for id in Managers.ids():
		var tex := Managers.sheet(id)
		sheets_ok = sheets_ok and tex != null and WrestlerView.sheet_grid(tex).x * WrestlerView.sheet_grid(tex).y >= WrestlerView.Frame.size()
		sheets_ok = sheets_ok and Managers.sheet(id, true) != null
	check(sheets_ok, "every manager has a full sheet (and one without their prop)")
	check(Managers.default_for("digger") == "bearer" and Managers.default_for("bjorn") == "heyman"
			and Managers.default_for("hunter") == "steph" and Managers.default_for("duke") == "liz"
			and Managers.default_for("johnny") == "jimmy" and Managers.default_for("brent") == "jimmy"
			and Managers.default_for("rex") == "heenan" and Managers.default_for("jacques") == "heenan",
			"each manager comes out with the right wrestlers")
	check(Managers.default_for("hank") == "", "Hank has nobody")
	check(Managers.resolve("auto", "bjorn") == "heyman" and Managers.resolve("", "bjorn") == ""
			and Managers.resolve("fuji", "hank") == "fuji", "a pick resolves: own, none, or anyone")
	check(Managers.next_pick("auto") == "" and Managers.next_pick("") == "bearer" and Managers.next_pick("heenan") == "auto",
			"Taunt cycles own, none, then each of them")
	for kind in [Item.Kind.URN, Item.Kind.MEGAPHONE, Item.Kind.CANE, Item.Kind.SLEDGEHAMMER]:
		check(Item.WEAPONS.has(kind) and ItemView.TEXTURES.has(kind), "%s is a weapon with art" % Item.WEAPONS[kind]["name"])

	# --- Who comes out ---
	var main = await start_match("standard", ["digger", "hank"])
	await until_started(main)
	check(main.managers.size() == 1 and main.managers[0].id == "bearer" and main.managers[0].client == main.wrestlers[0],
			"Night Warden vs Hank: Mortimer Gloom, with the Night Warden")
	var m: Manager = main.managers[0] if not main.managers.is_empty() else null
	if m:
		check(not main.ring.inside_ropes(m.position.x, m.depth) and absf(m.position.y - main.get_node("Gameplay/Floor").global_position.y) < 1.0,
				"he waits on the floor at ringside")
		check(m.puppet.is_inside_tree() and m.puppet.visible, "and you can see him")

	main = await start_match("standard", ["digger", "hank"], ["", "fuji"])
	await until_started(main)
	check(main.managers.size() == 1 and main.managers[0].id == "fuji" and main.managers[0].client == main.wrestlers[1],
			"picks: nobody for the Night Warden, Mr. Asama for Hank")

	main = await start_match("standard", ["rex", "jacques"])
	await until_started(main)
	check(main.managers.size() == 1, "Rex and Magnus are both Beckett's: he can only be in one corner")

	settings.managers_on = false
	main = await start_match("standard", ["digger", "bjorn"])
	await until_started(main)
	check(main.managers.is_empty(), "Managers off in Settings: nobody")
	settings.managers_on = true

	main = await start_match("rumble", ["digger", "bjorn"])
	await wait(10)
	check(main.managers.is_empty(), "no managers in Over the Top")

	# --- The tricks ---
	main = await start_match("standard", ["bjorn", "hank"])
	await until_started(main)
	freeze(main)
	m = main.managers[0]
	var bjorn: Wrestler = main.wrestlers[0]
	var hank: Wrestler = main.wrestlers[1]
	var done := []
	m.trick.connect(func(kind): done.append(kind))
	m._start("distract", null)
	var n := 0
	while not main.referee.distracted() and n < 240:
		await wait(1)
		n += 1
	check(main.referee.distracted(), "Sterling gets up on the apron and distracts the ref")
	check(absf(m.position.y - main.ring.global_position.y) < 1.0, "...standing on the apron")
	check(not main.referee.ready_for(hank), "no count while he's arguing")
	while main.referee.distracted() and n < 600:
		await wait(1)
		n += 1
	await wait(40)
	check(not main.referee.distracted() and m.mode == "ringside", "then he's back on the floor")

	m._start("weapon", null)
	var before: int = main.get_tree().get_nodes_in_group("items").size()
	n = 0
	while not "weapon" in done and n < 300:
		await wait(1)
		n += 1
	var chairs: Array = main.get_tree().get_nodes_in_group("items").filter(func(it): return it.kind == Item.Kind.CHAIR)
	check("weapon" in done and chairs.size() >= 1, "he slides a chair into the ring")
	await wait(60)
	if not chairs.is_empty():
		check(main.ring.inside_ropes(chairs[0].global_position.x, chairs[0].depth), "...and it's in the ring")

	# Asama: salt and a cane shot, at Hank on the floor next to him.
	main = await start_match("standard", ["hank", "yokohama" if Roster.has("yokohama") else "colossus"], ["", "fuji"])
	await until_started(main)
	freeze(main)
	m = main.managers[0]
	hank = main.wrestlers[0]
	done = []
	m.trick.connect(func(kind): done.append(kind))
	hank.global_position = Vector2(m.position.x - m._side * 70.0, main.get_node("Gameplay/Floor").global_position.y)
	hank.depth = m.depth
	hank.state = Wrestler.State.NORMAL
	await wait(2)
	check(m._target_for("salt") == hank, "Hank on the floor by Asama is in reach")
	m._start("salt", hank)
	n = 0
	while not "salt" in done and n < 240:
		await wait(1)
		n += 1
	check("salt" in done and hank.state == Wrestler.State.DIZZY, "salt in Hank's eyes: dazed")
	await wait(150)
	hank.state = Wrestler.State.NORMAL
	hank.global_position = Vector2(m.position.x - m._side * 60.0, main.get_node("Gameplay/Floor").global_position.y)
	hank.depth = m.depth
	var was: float = hank.percent
	m._start("shot", hank)
	n = 0
	while not "shot" in done and n < 240:
		await wait(1)
		n += 1
	check("shot" in done and hank.percent > was, "a cane shot: %.0f%% -> %.0f%%" % [was, hank.percent])
	m._start("weapon", null)
	n = 0
	while not "weapon" in done and n < 300:
		await wait(1)
		n += 1
	check(main.get_tree().get_nodes_in_group("items").any(func(it): return it.kind == Item.Kind.CANE),
			"he slides his cane in")
	check(not m.has_item and m.puppet.texture == Managers.sheet("fuji", true), "...and he's empty-handed now")
	check(not m._allowed("shot"), "no more cane shots")

	# Lady Grace gets the crowd behind Duke.
	main = await start_match("standard", ["duke", "colossus"])
	await until_started(main)
	freeze(main)
	m = main.managers[0]
	var duke: Wrestler = main.wrestlers[0]
	check(m.id == "liz", "Lady Grace comes out with Duke")
	check(not m._allowed("rally"), "no rally while Duke's fresh")
	duke.percent = 90.0
	check(m._allowed("rally"), "...but there is once he's hurt")
	done = []
	m.trick.connect(func(kind): done.append(kind))
	m._start("rally", null)
	n = 0
	while not "rally" in done and n < 300:
		await wait(1)
		n += 1
	check(duke.is_fired_up(), "she bangs on the apron and Duke fires up")

	# Their man's pinned: up on the apron to save him.
	main = await start_match("standard", ["johnny", "hank"])
	await until_started(main)
	m = main.managers[0]
	var saves := 0
	var counts := 0
	for k in 12:
		freeze(main)
		var j: Wrestler = main.wrestlers[0]
		var h: Wrestler = main.wrestlers[1]
		await wait(5)
		m._save_left = 0.0
		m.mode = "ringside"
		main.referee.stop_distraction()
		j.state = Wrestler.State.PINNED
		await wait(3)
		if m.mode == "approach" and m._act == "distract":
			saves += 1
		j.state = Wrestler.State.NORMAL
		m.mode = "ringside"
		m._act = ""
		counts += 1
	check(saves >= 4, "Lenny Loud jumps up to save Johnny from a pin most times (%d of %d)" % [saves, counts])

	# --- The entrance ---
	main = await start_match("standard", ["bjorn", "hank"], ["auto", "auto"], true)
	await wait(5)
	check(main.entrance != null, "the entrances are on")
	m = main.managers[0] if not main.managers.is_empty() else null
	var close := 0
	var seen := 0
	n = 0
	while main.entrance != null and n < 60 * 40:
		var w: Wrestler = main.wrestlers[0]
		if m and m.puppet.visible and w.state != Wrestler.State.OUT and w.depth < main.arena.gate_depth():
			seen += 1
			if Vector2(m.position.x - w.global_position.x, m.depth - w.depth).length() < 120.0:
				close += 1
		if n == 60 * 14:
			main.entrance.skip(true)
		await wait(1)
		n += 1
	check(seen > 0 and close > seen * 0.8, "Sterling walks down the runway right behind Bjorn (%d/%d frames)" % [close, seen])
	await until_started(main)
	await wait(30)
	if m:
		check(m.mode == "ringside" and not main.ring.inside_ropes(m.position.x, m.depth), "then waits at ringside for the bell")

	# --- A whole match: they get involved, nothing breaks ---
	main = await start_match("standard", ["johnny", "bjorn"])
	await until_started(main)
	var involved := []  # (A lambda can't add to a local int: it gets a copy.)
	for mm in main.managers:
		mm.trick.connect(func(k): involved.append(k))
	n = 0
	while not main._game_over and n < 60 * 75:
		await wait(1)
		n += 1
	check(main.managers.size() == 2, "Johnny vs Bjorn: Lenny Loud and Nate Sterling")
	check(involved.size() >= 2, "they got involved %d times in %.0f s (%s)" % [involved.size(), n / 60.0, ", ".join(involved)])

	# --- Character select ---
	for c in root.get_children():
		if c.name != "GameSettings" and c.name != "Audio": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Player"; settings.slots[1] = "CPU Normal"
	settings.characters[0] = "bjorn"
	settings.managers[0] = "auto"
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(3)
	check(select._info[0]["manager"].text.contains("Nate Sterling"), "select shows Bjorn's manager (%s)" % select._info[0]["manager"].text)
	select._next_manager(0)
	check(select._info[0]["manager"].text.contains("none"), "Taunt: nobody")
	select._next_manager(0)
	check(select._info[0]["manager"].text.contains("Mortimer Gloom"), "then Mortimer Gloom")
	select._pick(0)
	select._pick(1)
	await wait(5)
	check(settings.managers[0] == "bearer", "the pick goes into the match")
	select.queue_free()

	# --- Career storylines ---
	var arcs_with := {}
	for id in CareerStory.ARCS:
		var mgr: String = CareerStory.ARCS[id].get("manager", "")
		if mgr != "":
			arcs_with[mgr] = id
	check(arcs_with.size() == 7, "every manager has a storyline (%s)" % ", ".join(arcs_with.values()))
	var career := Career.create("hank")
	career.popularity = 40
	for arc in arcs_with.values():
		career.alignment = "heel" if arc in ["mouth", "family"] else "face"
		career.manager = ""
		career.arc = {}
		CareerStory.start(career, arc)
		var ok := true
		for beat_i in CareerStory.beats(career).size():
			var card := {"kind": "tv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
			CareerStory.book(career, card)
			for f in card["foes"]:
				ok = ok and Roster.has(f)
			for line in card["scene"]:
				ok = ok and (Roster.has(line[0]) or Managers.has(line[0]) or line[0] == career.wrestler) and not line[1].contains("{")
			if card.has("foe_manager"):
				ok = ok and Managers.has(card["foe_manager"])
			career.card = card
			var lineup := career.lineup()
			ok = ok and lineup.size() >= 2
			career.arc["beat"] = beat_i + 1
		check(ok, "%s: every beat books real people and fills its lines" % CareerStory.ARCS[arc]["name"])
	career.arc = {}
	career.alignment = "face"
	career.manager = ""
	CareerStory.start(career, "advocate")
	check(career.manager == "heyman", "The Advocate: Nate Sterling becomes your manager")
	career.card = {"kind": "tv", "foes": ["goon"]}
	check(career.your_manager() == "heyman", "...and he's in your corner")
	career.arc["beat"] = 3
	var last := {"kind": "ppv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
	CareerStory.book(career, last)
	career.card = last
	var lineup := career.lineup()
	check(lineup[0]["manager"] == "" and lineup[1]["manager"] == "heyman", "the last beat: he's in the other guy's corner")
	last["arc"] = "advocate"
	CareerStory.result(career, true)
	check(career.manager == "", "...and he isn't your manager after it")

	print("\n%d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
