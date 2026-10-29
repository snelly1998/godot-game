extends SceneTree
# Tag teams and stables (scripts/tag_teams.gd): the data, team names in tag
# matches, every double-team finisher (the partner comes off the apron and
# goes back), joint entrances, stablemate run-ins, CPUs leaving stablemates
# alone, and the affiliations on character select. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/tag_teams_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String, chars: Array, entrances := false):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.entrances = entrances
	settings.entrance_pending = entrances
	for i in 4:
		settings.slots[i] = "Human" if i == 0 else ("CPU Easy" if i < chars.size() else "Off")
		settings.characters[i] = chars[i] if i < chars.size() else "hank"
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	return main

func wait_for_go(main, max_frames := 600) -> void:
	var n := 0
	while not main._started and n < max_frames:
		await wait(1)
		n += 1

func by_char(main, id: String) -> Wrestler:
	for w: Wrestler in main.wrestlers:
		if w.character == id:
			return w
	return null

## The legal man of `team` hits his finisher on the other team's legal man
## in the middle of the ring. Returns [helper came in, helper back where they
## were, damage done].
func team_finish(main, lead: Wrestler, foe: Wrestler) -> Array:
	var ring = main.ring
	for w in [lead, foe]:
		w.state = Wrestler.State.NORMAL
		w.velocity = Vector2.ZERO
		w._invincible_left = 0.0
		w.depth = ring.depth_center
	lead.global_position = Vector2(ring.global_position.x - 30.0, ring.global_position.y)
	foe.global_position = Vector2(ring.global_position.x + 30.0, ring.global_position.y)
	lead.facing = 1
	foe.facing = -1
	await wait(3)
	var helper: Wrestler = lead.team_partner
	var was: Wrestler.State = helper.state
	var before := foe.percent
	lead._start_finisher(foe)
	await wait(2)
	var came := lead.in_team_finisher() and helper.is_assisting() and helper.state == Wrestler.State.FINISHER
	var frames := 0
	while lead.state == Wrestler.State.FINISHER and frames < 900:
		await wait(1)
		frames += 1
	await wait(2)
	var back: bool = helper.state == was and helper._assisting == null and helper.pose_override == ""
	return [came, back, foe.percent - before]

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.interference = 0
	settings.partners_together = false  # P1 & P3 vs P2 & P4.

	# --- The data ---
	var ok := true
	for key in TagTeams.TEAMS:
		var t: Dictionary = TagTeams.TEAMS[key]
		var fin: Dictionary = Finishers.TIMELINES.get(t["finisher"], {})
		if fin.is_empty() or not fin.has("partner") or not ResourceLoader.exists("res://audio/music/%s.ogg" % t["entrance"]["theme"]):
			print("   bad team ", key); ok = false
		for m in t["members"]:
			if not Roster.has(m): print("   no wrestler ", m); ok = false
	for key in TagTeams.STABLES:
		var st: Dictionary = TagTeams.STABLES[key]
		if not ResourceLoader.exists("res://audio/music/%s.ogg" % st["entrance"]["theme"]):
			print("   no theme for ", key); ok = false
		for m in st["members"]:
			if not Roster.has(m): print("   no wrestler ", m); ok = false
	check(ok, "every team and stable: real wrestlers, a theme, and (teams) a finisher with a partner part")
	ok = true
	for id in ["marty", "anvil", "owen", "bulldog", "kojo", "bigeli", "xander"]:
		var d := Roster.info(id)
		if not Finishers.TIMELINES.has(d["finisher"]) or WrestlerView.sheet_grid(Roster.sheet(id)).x * WrestlerView.sheet_grid(Roster.sheet(id)).y < SpriteMaker.poses().size() \
				or not ResourceLoader.exists("res://audio/music/theme_%s.ogg" % id) or not ResourceLoader.exists("res://audio/voice/name_%s.ogg" % id):
			print("   bad wrestler ", id); ok = false
	check(ok, "the seven new wrestlers have a finisher, a full sheet, a theme and a name call")
	check(TagTeams.team_of("hank", "duke") == "mega_powers" and TagTeams.team_of("hayden", "hunter") == "degeneration"
			and TagTeams.team_of("kojo", "xander") == "new_day" and TagTeams.team_of("hank", "hunter") == "",
			"team_of finds real pairs only")
	check(TagTeams.stable_of("hunter", "rex") == "evolution" and TagTeams.stable_of("owen", "bulldog") == "hart_foundation"
			and TagTeams.stable_of("hank", "duke") == "", "stable_of finds stablemates")
	var swapped := Finishers.team_show("mega_powers_drop", true)
	check((swapped["attacker"][0][1] as Vector2).x == 0.0 and swapped["partner"][4][2] == "point"
			and absf(float(swapped["rope"]) - (-150.0 + 30.0)) < 0.01,
			"from the partner's side, the tracks swap and shift (rope %.0f)" % float(swapped["rope"]))

	# --- A tag match: the Superstars ---
	var main = await start_match("tag", ["hank", "rayo", "duke", "boulder"])
	await wait_for_go(main)
	var hank := by_char(main, "hank")
	var duke := by_char(main, "duke")
	var rayo := by_char(main, "rayo")
	check(main.tag_team_of.get(0, "") == "mega_powers" and main._team_name(0) == "THE SUPERSTARS",
			"Hank and Duke are billed as THE SUPERSTARS (%s)" % main._team_name(0))
	check(main._team_name(1) != "" and not main.tag_team_of.has(1), "Rayo and Sunny Tavita aren't a team (%s)" % main._team_name(1))
	check(hank.team_finisher == "mega_powers_drop" and not hank.team_swap and duke.team_swap and hank.team_partner == duke,
			"both get the team finisher; Duke plays the partner part")
	check(duke.state == Wrestler.State.APRON, "Duke starts on the apron")
	var r: Array = await team_finish(main, hank, rayo)
	check(r[0], "Hank's finisher brings Duke in off the apron for the Superstars Drop")
	check(r[1] and duke.global_position.distance_to(duke.apron_spot()) < 2.0, "Duke goes back out to the apron after")
	check(r[2] > 15.0 and rayo.state == Wrestler.State.KNOCKDOWN, "it lands (%.0f%%) and leaves him down" % r[2])

	# The partner part: Duke legal, Hank comes in.
	main = await start_match("tag", ["duke", "rayo", "hank", "boulder"])
	await wait_for_go(main)
	duke = by_char(main, "duke")
	hank = by_char(main, "hank")
	r = await team_finish(main, duke, by_char(main, "rayo"))
	check(r[0] and r[1] and r[2] > 15.0, "from Duke's side too (Hank comes in and goes back out)")

	# Every team finisher plays out, both ways round.
	for key in TagTeams.TEAMS:
		var members: Array = TagTeams.TEAMS[key]["members"]
		for flip in [false, true]:
			var a: String = members[1] if flip else members[0]
			var b: String = members[0] if flip else members[1]
			main = await start_match("tag", [a, "rayo", b, "santos"])
			await wait_for_go(main)
			var lead := by_char(main, a)
			r = await team_finish(main, lead, by_char(main, "rayo"))
			check(r[0] and r[1] and r[2] > 15.0, "%s: %s leads, %s helps (%.0f%%)" % [TagTeams.TEAMS[key]["name"], a, b, r[2]])

	# Tornado Tag: the partner's already in the ring, and stays in it.
	main = await start_match("tornado", ["hayden", "rayo", "marty", "santos"])
	await wait_for_go(main)
	var hayden := by_char(main, "hayden")
	var marty := by_char(main, "marty")
	marty.global_position = Vector2(main.ring.global_position.x - 120.0, main.ring.global_position.y)
	marty.depth = main.ring.depth_center + 30.0
	await wait(10)
	r = await team_finish(main, hayden, by_char(main, "rayo"))
	check(r[0] and marty.state == Wrestler.State.NORMAL and r[2] > 15.0, "Tornado Tag: Trent comes over for the Stereo Superkicks")

	# Stablemates who aren't a team: the stable's name, no team finisher.
	main = await start_match("tag", ["hunter", "rayo", "rex", "santos"])
	await wait_for_go(main)
	check(main._team_name(0) == "THE DARWINS" and by_char(main, "hunter").team_finisher == "", "Royce and Rex go by THE DARWINS")
	# Big Bruno's not there: Kwame and Felix are Tomorrow, no Daybreak.
	main = await start_match("tag", ["kojo", "rayo", "xander", "santos"])
	await wait_for_go(main)
	check(main._team_name(0) == "TOMORROW" and by_char(main, "kojo").team_finisher == "", "Kwame and Felix: TOMORROW, no Daybreak without Big Bruno")

	# --- Entrances: the team comes out together ---
	main = await start_match("tag", ["brent", "rayo", "anvil", "santos"], true)
	var saw_pair := [false]
	var frames := 0
	while not main._started and frames < 3000:
		await wait(1)
		frames += 1
		var e = main.entrance
		if e and e._name_label.text == "THE FAMILY BUSINESS":
			var b := by_char(main, "brent")
			var an := by_char(main, "anvil")
			if b.state == Wrestler.State.FINISHED and an.state == Wrestler.State.FINISHED \
					and b.global_position.distance_to(an.global_position) < 80.0:
				saw_pair[0] = true
	check(saw_pair[0], "the Family Business come out together under the team's name")
	check(main._started and by_char(main, "anvil").state == Wrestler.State.APRON and by_char(main, "brent").state == Wrestler.State.NORMAL,
			"after the entrances: Bram in the ring, the Forge on the apron (%d frames)" % frames)

	# --- Stablemates ---
	settings.interference = 100
	main = await start_match("standard", ["hank", "rayo"])
	await wait_for_go(main)
	var inter := Interference.new()
	inter.setup(main, 100)
	var mates := 0
	for k in 40:
		var pick: Dictionary = inter._pick()
		if pick.get("helping") and pick["helping"].character == "hank" \
				and (TagTeams.stablemates("hank", pick["id"]) or TagTeams.team_of("hank", pick["id"]) != ""):
			mates += 1
	inter.free()
	check(mates > 10, "run-ins: Hank's stablemates and partner come to help him most of the time (%d/40)" % mates)
	settings.interference = 0

	main = await start_match("triple", ["rayo", "hank", "santos"])
	await wait_for_go(main)
	var cpu_hank := by_char(main, "hank")
	var santos := by_char(main, "santos")
	rayo = by_char(main, "rayo")
	cpu_hank.global_position = Vector2(500, main.ring.global_position.y)
	santos.global_position = Vector2(540, main.ring.global_position.y)
	rayo.global_position = Vector2(760, main.ring.global_position.y)
	for w in [cpu_hank, santos, rayo]:
		w.depth = main.ring.depth_center
		w.velocity = Vector2.ZERO
	await wait(2)
	check(cpu_hank.opponent == rayo, "Triple Threat: CPU Hank goes after Rayo, not his The Takeover buddy right next to him")

	# --- Character select: the affiliations ---
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = "tag"
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hank"; settings.characters[1] = "owen"
	var select = load("res://scenes/character_select.tscn").instantiate()
	root.add_child(select)
	await wait(3)
	select._cursor[0] = select._ids.find("hank")
	select._cursor[1] = select._ids.find("owen")
	select._fill_info(0)
	select._fill_info(1)
	var t0: String = select._info[0]["team"].text
	var t1: String = select._info[1]["team"].text
	check("SUPERSTARS (w/ DUKE)" in t0 and "TAKEOVER" in t0 and select._info[0]["team"].visible, "Hank's panel: %s" % t0)
	check(t1 == "FAMILY BUSINESS", "Ozzie's panel: %s" % t1)
	select._cursor[0] = select._ids.find("rayo")
	select._fill_info(0)
	check(not select._info[0]["team"].visible, "Rayo has no affiliations: nothing shown")

	print("\n%s (%d failed)" % ["ALL PASSED" if fails == 0 else "FAILURES", fails])
	quit(fails)
