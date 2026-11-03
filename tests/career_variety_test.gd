extends SceneTree
# Checks Career mode's match variety: the office books Triple Threats,
# Fatal 4-Ways and gimmick matches, a title can change hands in a Triple
# Threat, a ladder match's contract makes you number one, storylines have
# three-ways, and El Rayo's story has his mask over the ring and ends Mask
# vs Hair. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_variety_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func fresh() -> Career:
	var c := Career.create("hank", "normal")
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	c.arc_break = 99  # (No storylines in the way.)
	return c

func card_of(type: String, foes: Array, title := "") -> Dictionary:
	return {"kind": "tv", "match": type, "foes": foes, "partner": "", "title": title, "run_in": {}, "note": ""}

func _init() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	Career.save_path = "user://career_variety_test.cfg"
	Career.delete_saved()

	# The office's bookings, over lots of weeks.
	var c := fresh()
	var seen := {}
	var sizes_ok := true
	for i in 400:
		c.week = i % 2
		c.card = {}
		c.pick_card()
		var type := c.match_type()
		seen[type] = int(seen.get(type, 0)) + 1
		if type == "triple" and c.foes().size() != 2 or type == "fatal4" and c.foes().size() != 3:
			sizes_ok = false
	print("bookings: ", seen)
	check(int(seen.get("triple", 0)) >= 40, "Lots of Triple Threats (%d of 400)" % int(seen.get("triple", 0)))
	check(int(seen.get("fatal4", 0)) >= 10, "Some Fatal 4-Ways (%d of 400)" % int(seen.get("fatal4", 0)))
	check(sizes_ok, "Triple Threats have 2 foes, Fatal 4-Ways 3")
	var gimmicks := 0
	for t in Career.VARIETY:
		gimmicks += int(seen.get(t, 0))
	check(gimmicks >= 20 and seen.size() >= 6, "...and other match types now and then (%d, %d kinds)" % [gimmicks, seen.size()])
	check(int(seen.get("standard", 0)) >= 100, "Still mostly one-on-one")

	# Never the same opponent two weeks running (the office's bookings).
	c = fresh()
	var repeats := []
	for i in 120:
		c.event = {}
		c.arc = {}
		var before: Array = c.last_foes()
		c.pick_card()
		if not c.match_type() in ["rumble", "chamber", "gauntlet"] and not c.card.has("cash_in"):
			for f in c.foes():
				if f in before:
					repeats.append("%s (%s, %s)" % [f, c.match_type(), c.card.get("note", "")])
		c.report(randf() < 0.5, "PINFALL")
	check(repeats.is_empty(), "No opponent two weeks in a row (%s)" % [repeats])

	# Everyone for themselves: their own teams in the lineup.
	c.card = card_of("triple", ["duke", "rayo"])
	var teams := []
	for e in c.lineup():
		teams.append(e["team"])
	check(teams == [0, 1, 2], "A Triple Threat lineup: three teams")

	# A title changes hands in a Triple Threat.
	c = fresh()
	c.belts["tv"] = ["duke"]
	c.card = card_of("triple", ["duke", "rayo"], "tv")
	c.card["winner"] = "rayo"
	c.report(false, "PINFALL")
	check(c.champion_of("tv") == ["rayo"], "Rayo pins Duke in a TV title Triple Threat: Rayo's the champion")
	c = fresh()
	c.belts["tv"] = [c.wrestler]
	c.card = card_of("triple", ["duke", "rayo"], "tv")
	c.card["winner"] = "rayo"
	c.report(false, "PINFALL")
	check(c.champion_of("tv") == ["rayo"], "Lose your TV title in a Triple Threat: to whoever got the fall")

	# Title Triple Threats get booked.
	c = fresh()
	c.belts["tv"] = [c.wrestler]
	var triple_titles := 0
	for i in 200:
		var t := card_of("standard", [])
		t["kind"] = "tv"
		c._book_title(t, "tv")
		if t["match"] == "triple" and t["foes"].size() == 2 and not t["foes"].has(c.wrestler):
			triple_titles += 1
	check(triple_titles >= 20, "Some title matches are Triple Threats (%d of 200)" % triple_titles)

	# Pull down the contract: number one.
	c = fresh()
	c.card = card_of("tlc", ["duke"])
	c.card["prize"] = "contract"
	c.report(true, "BRIEFCASE")
	var d := c.division()
	check(d != "" and c.rank_of(d) == 1, "Win a ladder match for the contract: #1 for the %s title" % d)

	# Storylines have three-ways.
	var multi := 0
	for arcs in [CareerStory.ARCS, CareerOffers.ARCS, CareerLegends.ARCS]:
		for id in arcs:
			for beat in arcs[id]["beats"]:
				if beat.get("match", "") in Career.MULTI:
					multi += 1
	check(multi >= 25, "Storylines have Triple Threats and Fatal 4-Ways (%d beats)" % multi)
	c = fresh()
	CareerStory.start(c, "mentor", {"villain": "duke"})
	c.arc["beat"] = 2
	var t3 := card_of("standard", [])
	CareerStory.book(c, t3)
	check(t3["match"] == "triple" and t3["foes"].size() == 2 and t3["foes"].has("duke") and t3["foes"][0] != t3["foes"][1],
			"The Mentor: a Triple Threat with the villain in it (%s)" % [t3["foes"]])

	# El Rayo: his mask over the ring, then Mask vs Hair.
	c = fresh()
	CareerStory.start(c, "legend_rayo")
	c.arc["beat"] = 2
	var ladder := card_of("standard", [])
	CareerStory.book(c, ladder)
	check(ladder["match"] == "tlc" and ladder.get("prize", "") == "mask" and ladder["foes"] == ["rayo"],
			"El Rayo: a ladder match with his mask hanging over the ring")
	c.card = ladder
	c.arc["beat"] = 3
	var hair := card_of("standard", [])
	c.month = 8
	c.week = 1
	CareerStory.book(c, hair)
	check("Mask vs Hair" in hair["note"], "...and it ends Mask vs Hair (%s)" % hair["note"])
	c.card = hair
	c.report(true, "PINFALL")
	check(c.news.any(func(n): return "mask" in n), "Win it and he takes off his mask (%s)" % [c.news])

	# Who's next, by name.
	c = fresh()
	c.card = card_of("triple", ["duke", "rayo"])
	check(c.matchup() == "%s vs %s vs %s" % [Career.name_of(c.wrestler), Career.name_of("duke"), Career.name_of("rayo")],
			"The next match, by name: %s" % c.matchup())
	c.card = card_of("tag", ["duke", "rayo"])
	c.card["partner"] = "boulder"
	check(c.matchup().begins_with("%s & %s vs " % [Career.name_of(c.wrestler), Career.name_of("boulder")]), "...a tag match: %s" % c.matchup())

	# The go-home show: a promo in the ring with whoever you meet at the big show.
	c = fresh()
	CareerStory.start(c, "legend_mangler")
	c.arc["beat"] = 2
	var home := card_of("standard", [])
	CareerStory.book(c, home)
	check(home.get("promo", false) and home["scene"][0][0] == c.wrestler and home["scene"][1][0] == "mangler",
			"The Mangler's go-home show: you call him out, he comes down (%s)" % [home["scene"].slice(0, 2)])
	check(home["scene"].all(func(l): return not "{" in l[1]), "...every promo line filled in")
	c = fresh()
	CareerStory.start(c, "tag_team", {"friend": "boulder"}, {"belt": "tag"})
	c.arc["beat"] = 2
	var tag_home := card_of("standard", [])
	CareerStory.book(c, tag_home)
	var speakers := []
	for l in tag_home["scene"]:
		speakers.append(l[0])
	check(tag_home.get("promo", false) and "boulder" in speakers, "A tag story's promo: your partner talks too")
	var first_card := card_of("standard", [])
	c.arc["beat"] = 0
	CareerStory.book(c, first_card)
	check(not first_card.get("promo", false), "...and no promo before the earlier matches")

	# In a real match: a Triple Threat, and someone else gets the fall.
	gs.mode = gs.Mode.CAREER
	gs.entrance_pending = false
	c = fresh()
	c.belts["tv"] = ["duke"]
	c.card = card_of("triple", ["duke", "rayo"], "tv")
	gs.career = c
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.wrestlers.size() == 3 and main.wrestlers[1].team != main.wrestlers[2].team, "Triple Threat: three wrestlers, everyone on their own")
	main._end_match(main.wrestlers[2], "PINFALL")
	await create_timer(4.5).timeout
	check(c.history[-1]["won"] == false and c.champion_of("tv") == ["rayo"], "Rayo gets the fall: he's the TV champion")
	main.queue_free()
	await wait(2)

	# ...and El Rayo's mask over the ring.
	c = fresh()
	c.card = ladder
	gs.career = c
	main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.briefcase != null and main._win_words("BRIEFCASE") == "GRABS THE MASK", "The mask hangs over the ring: grab it to win")
	main.queue_free()
	await wait(2)

	Career.delete_saved()
	Roster.align_override = {}
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_variety_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
