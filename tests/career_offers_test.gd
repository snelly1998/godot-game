extends SceneTree
# Checks Career mode's weekly offers and the wrestlers' own storylines: with
# no storyline going, somebody makes you an offer every week, and yes or no
# starts one (team up: your tag story; no: they're your rival, their own
# story if they have one). Every storyline books real people, fills its
# lines, and ends at the big show. The Mangler's crowd throws chairs in, his
# story ends inside the Shed, and Bram Steele's ends with the boss
# calling for the bell. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_offers_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## A career with nothing going on.
func fresh() -> Career:
	var c := Career.create("hank", "normal")
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	return c

## Start arc `id` and book every beat in turn: real people, lines filled in,
## and the last one at a big show. "" if it's fine, or what went wrong.
func walk(c: Career, id: String, fixed := {}, extra := {}) -> String:
	CareerStory.start(c, id, fixed, extra)
	var n := CareerStory.beats(c).size()
	if n == 0:
		return "no beats"
	if CareerStory.info(id).get("legend", "") != "" and not Roster.has(CareerStory.info(id)["legend"]):
		return "no such wrestler"
	for i in n:
		var card := {"kind": "tv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
		CareerStory.book(c, card)
		if card["foes"].is_empty():
			return "beat %d has nobody to fight" % i
		for f in card["foes"] + ([card["partner"]] if card["partner"] != "" else []):
			if not Roster.has(f) or f == c.wrestler:
				return "beat %d books %s" % [i, f]
		if card["foes"].has(card["partner"]):
			return "beat %d: partner is a foe" % i
		var r: Dictionary = card["run_in"]
		if not r.is_empty() and not Roster.has(r["id"]):
			return "beat %d: run-in %s" % [i, r["id"]]
		for key in ["your_manager", "foe_manager"]:
			if card.has(key) and not Managers.has(card[key]):
				return "beat %d: manager %s" % [i, card[key]]
		for line in card["scene"] + CareerStory.lines(c, CareerStory.current_beat(c).get("after_win", []) + CareerStory.current_beat(c).get("after_loss", [])):
			if "{" in line[1] or not (Roster.has(line[0]) or Managers.has(line[0])):
				return "beat %d line %s" % [i, line]
		if "{" in card["note"]:
			return "beat %d note %s" % [i, card["note"]]
		if not GameSettings.MATCH_NAMES.has(card["match"]):
			return "beat %d match %s" % [i, card["match"]]
		if i == n - 1 and CareerStory.kind_of(c) != "ppv" and not CareerStory.current_beat(c).has("choice"):
			return "the last beat isn't at a big show"
		c.arc["beat"] = i + 1
	return ""

func _init() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	Career.save_path = "user://career_offers_test.cfg"

	# Day one: the boss signs you, before any offer.
	var first := Career.create("hank", "normal")
	check(first.event.get("id", "") == "signing" and first.arc.is_empty(), "A new career starts with the boss's contract, not a storyline")
	check(not first.scene.is_empty() and first.scene.all(func(l): return l[0] == Career.BOSS), "...he does the talking")
	check(CareerCutscene.place_for(first, first.scene) == "office", "...in his office")
	first.answer(0)
	check(first.event.is_empty() and first.arc.is_empty() and first.news.any(func(n): return "signed" in n), "Sign it: no offer yet")
	first.report(true, "PINFALL")
	check(not first.event.is_empty() or not first.arc.is_empty(), "After your first match, the offers start")
	Career.delete_saved()

	var c := Career.create("hank", "normal")

	# Every storyline books real people and ends at the big show.
	var all_ok := true
	for id in CareerOffers.ARCS.keys() + CareerLegends.ARCS.keys() + CareerStory.ARCS.keys():
		c = fresh()
		var fixed := {}
		var extra := {}
		match id:
			"tag_team": extra = {"belt": "tag"}
			"title_chase", "title_spurned": extra = {"belt": "tv"}
			"managed", "client_feud": fixed = {"mgr": "heyman", "client": "bjorn"}
			"stable_feud":
				fixed = {"villain": "hunter", "goon": "vance"}
				extra = {"group": "The Darwins"}
		if id == "stable_war":
			c.stable = {"name": "The Darwins", "members": ["rex"]}
		var why := walk(c, id, fixed, extra)
		if why != "":
			all_ok = false
			print("  %s: %s" % [id, why])
	check(all_ok, "Every storyline books real people, fills its lines and ends at the big show")
	check(CareerLegends.ARCS.size() >= 40, "Most wrestlers have a storyline of their own (%d)" % CareerLegends.ARCS.size())

	# Every kind of offer can come up, and both answers start a storyline.
	for kind in CareerOffers.WEIGHTS:
		for yes in [true, false]:
			c = fresh()
			c.popularity = 60 if kind != "mentor" else 20
			if kind == "tag_gold":
				# (Someone who isn't already a Tag champion: the champs are random.)
				for id in ["duke", "rex", "hank", "vance"]:
					if not c.champion_of("tag").has(id):
						c.partner = id
						break
			if kind == "stable":
				c.alignment = "heel"
			var e := CareerOffers._make(c, kind)
			if e.is_empty():
				check(false, "A %s offer can come up" % kind)
				break
			c.event = e
			c.answer(0 if yes else 1)
			check(not c.arc.is_empty() and c.event.is_empty(), "%s offer, %s: starts %s" % [kind, "yes" if yes else "no", c.arc.get("id", "nothing")])

	# Hank's example: team up and it's your tag story; say no and he's your rival.
	c = fresh()
	c.event = CareerOffers._event("team", "duke", "", ["Team up", "No thanks"], "")
	c.answer(0)
	check(c.arc.get("id", "") == "tag_team" and c.partner == "duke", "Team up: the tag team story, with them as your partner")
	var guard := 0
	while c.arc.get("id", "") == "tag_team" and guard < 10:
		c.event = {}
		c.report(true, "PINFALL")
		guard += 1
	check(c.history[-1]["title"] == "tag" and c.holds("tag"), "...ending in a Tag Team title match at the big show (%s)" % c.history[-1]["show"])
	check(c.event.get("id", "") == "offer" or not c.arc.is_empty(), "...then straight on to the next (%s)" % c.event.get("kind", c.arc.get("id", "")))
	c = fresh()
	c.event = CareerOffers._event("team", "duke", "", ["Team up", "No thanks"], "")
	c.answer(1)
	check(c.arc.get("id", "") == "legend_duke" and c.rival == "duke", "Say no to Duke: his own storyline, as your rival")
	c = fresh()
	c.event = CareerOffers._event("team", "rayo", "", ["Team up", "No thanks"], "")
	c.arcs_done.append("legend_rayo")
	c.answer(1)
	check(c.arc.get("id", "") == "spurned" and c.rival == "rayo", "...and once you've had theirs, the usual rivalry")

	# Number one in the rankings: the champion comes to you, and the shot is
	# at the big show.
	c = fresh()
	var tv_champ: String = c.champion_of("tv")[0]
	c._set_rank("tv", 1)
	CareerOffers.offer(c)
	check(c.event.get("kind", "") == "title" and c.event["who"] == tv_champ, "Number one for the TV title: the champion comes to see you")
	c.answer(0)
	check(c.arc.get("id", "") == "title_shot" and c.arc.get("belt", "") == "tv", "Take the shot: the contender's storyline")
	guard = 0
	while c.arc.get("id", "") == "title_shot" and guard < 10:
		c.event = {}
		c.pick_card()
		if CareerStory.current_beat(c) == CareerStory.beats(c)[-1] and c.card.get("arc", "") == "title_shot":
			check(c.is_ppv() and c.card["title"] == "tv" and c.foes() == c.champion_of("tv"), "...for the TV title, at the big show")
		c.report(true, "PINFALL")
		guard += 1
	check(c.holds("tv"), "...and you win it")

	# A feud with a champion ends with the belt on the line.
	c = fresh()
	var hc: String = c.champion_of("hardcore")[0]
	CareerStory.start(c, "spurned", {"rival": hc})
	c.arc["beat"] = 3
	c.week = 1
	c.month = 8
	c.pick_card()
	check(c.card["title"] == "hardcore" and c.foes() == [hc], "Your rival is the Hardcore champion: the blowoff is for the belt")

	# Turns.
	c = fresh()
	c.event = CareerOffers._make(c, "turn")
	c.answer(0)
	check(c.alignment == "heel" and c.arc.get("id", "") == "heel_turn", "Turn heel: the turn storyline")

	# The weekly rhythm: with no storyline, there's always an offer, and
	# every storyline's last match is at a big show.
	c = fresh()
	var always := true
	var finales_ok := true
	for i in 60:
		if not c.event.is_empty():
			c.answer(randi() % 2)
		if i > 0 and c.arc.is_empty() and c.event.is_empty() and not c.card.has("cash_in"):
			always = false
			print("  nothing going on: ", c.news, " ", c.month, " w", c.week)
		var arc_id: String = c.card.get("arc", "")
		if arc_id != "" and arc_id == c.arc.get("id", "") and int(c.arc["beat"]) == CareerStory.beats(c).size() - 1 \
				and not CareerStory.current_beat(c).has("choice") and not c.is_ppv():
			finales_ok = false
		c.injury = 0
		c.sim()
	check(always, "There's always a storyline going, or an offer waiting")
	check(finales_ok, "Every storyline ends at the big show")

	# The Mangler: chairs from the crowd, then the Shed.
	c = fresh()
	CareerStory.start(c, "legend_mangler")
	c.pick_card()
	check(c.card.get("crowd", "") == "chairs" and c.foes() == ["mangler"] and c.match_type() == "standard",
			"The Mangler: your first one-on-one match, with the crowd ready to throw chairs")
	var mangler_card := c.card.duplicate()
	c.arc["beat"] = 3
	c.week = 1
	c.month = 8
	c.pick_card()
	check(c.match_type() == "shed" and c.is_ppv(), "...and it ends inside the Shed, at the big show")

	# Bram Steele: the World title, and the boss calls for the bell.
	c = fresh()
	CareerStory.start(c, "legend_brent")
	check(c.champion_of("world") == ["brent"], "Bram Steele's storyline makes him the World champion")
	c.arc["beat"] = 3
	c.week = 1
	c.month = 8
	c.pick_card()
	check(c.card.get("screwjob", false) and c.card["title"] == "world" and c.foes() == ["brent"],
			"...and ends in a World title match where the boss calls for the bell")
	var brent_card := c.card.duplicate(true)
	var brent_brand := c.brand_of("brent")
	c.report(true, "SCREWJOB")
	check(c.holds("world") and c.brand_of("brent") == brent_brand, "Win it: you're the World champion, and Bram stays")

	# In a real match: the crowd's chairs.
	c = fresh()
	c.card = mangler_card
	c.card["run_in"] = {}
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	main._end_match(main.wrestlers[0], "PINFALL")
	await create_timer(3.0).timeout
	var chairs := root.get_tree().get_nodes_in_group("items").filter(func(it): return it.kind == Item.Kind.CHAIR)
	check(chairs.size() >= 10, "Beat The Mangler: the crowd throws their chairs in (%d)" % chairs.size())
	var in_ring := chairs.filter(func(it): return absf(it.global_position.x - main.ring.global_position.x) < main.ring.width / 2.0 + 40.0)
	check(in_ring.size() >= chairs.size() / 2, "...into the ring (%d of %d)" % [in_ring.size(), chairs.size()])
	await create_timer(4.5).timeout
	main.queue_free()
	await wait(2)

	# ...and the screwjob.
	c = fresh()
	c.belts["world"] = ["brent"]
	c.card = brent_card
	gs.career = c
	main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	var you: Wrestler = main.wrestlers[0]
	var brent: Wrestler = main.wrestlers[1]
	check(brent.character == "brent" and main.title_belt == "world", "The screwjob match: you vs Bram, for the World title")
	brent.global_position = you.global_position + Vector2(40, 0)
	brent.depth = you.depth
	brent._knock_down(true, Vector2.ZERO)
	await create_timer(0.8).timeout
	you._start_submission(brent)
	await create_timer(2.0).timeout
	check(main._game_over and main._last_fall == "SUBMISSION", "Put him in a hold and the boss calls for the bell")
	await create_timer(6.0).timeout
	check(c.holds("world") and c.history[-1]["how"] == "SCREWJOB", "...and you're the World champion")
	main.queue_free()
	await wait(2)

	Career.delete_saved()
	Roster.align_override = {}
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_offers_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
