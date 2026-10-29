extends SceneTree
# Sims whole careers (every match simmed, every choice answered at random)
# and prints how popularity goes: how long to a TV and a World
# title shot, popularity after each year, the win rate, and the same with no
# storylines, to see what they add. Fails if a decent career on Normal is far
# off "a World title shot in about a year to a year and a half". Run with:
#   godot --headless -s tests/career_balance.gd [careers]

const YEARS := 3

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func median(list: Array) -> float:
	if list.is_empty():
		return -1.0
	var l := list.duplicate()
	l.sort()
	return float(l[l.size() / 2])

## One career: {tv, world (months to the first shot, -1 never), pop (after each year), wins, matches}.
func run(level: String, stories: bool) -> Dictionary:
	var c := Career.create("hank", level)
	var out := {"tv": -1, "world": -1, "pop": [], "wins": 0, "matches": 0}
	var start_year := c.year
	var guard := 0
	while c.year - start_year < YEARS and guard < 200:
		guard += 1
		if not stories:
			# No storyline matches, but now and then an offer (a partner, a
			# manager, a stable...), the way the old choices came up.
			if not c.arc.get("id", "") in ["title_shot", "title_spurned"]:
				c.arc = {}  # (A title shot from the rankings still goes ahead.)
			c.arc_break = 99
			if c.event.is_empty() and randf() < 0.25:
				CareerOffers.offer(c)
		if not c.event.is_empty():
			c.answer(randi() % 2)
			if not stories and not c.arc.get("id", "") in ["title_shot", "title_spurned"]:
				c.arc = {}
				c.pick_card()
			continue
		if c.can_cash_in() and randf() < 0.25:
			c.cash_in(Career.CASH_INS.keys().pick_random())
		var before_year := c.year
		if c.injury > 0 and randf() < 0.5:
			c.rest()
		elif c.sim():
			out["wins"] += 1
		out["matches"] += 1
		var months := (c.year - start_year) * 12 + c.month - Career.START_MONTH
		for belt in ["tv", "world"]:
			if out[belt] < 0 and (belt in c.shots or c.holds(belt) or c.rank_of(belt) == 1 or (belt == "world" and c.has_briefcase())):
				out[belt] = months
		if c.year != before_year:
			out["pop"].append(c.popularity)
	return out

func summary(label: String, level: String, stories: bool, n: int) -> Dictionary:
	var tvs := []
	var worlds := []
	var never := 0
	var pops := [[], [], []]
	var wins := 0
	var matches := 0
	for i in n:
		var r := run(level, stories)
		if r["tv"] >= 0:
			tvs.append(r["tv"])
		if r["world"] >= 0:
			worlds.append(r["world"])
		else:
			never += 1
		for y in mini(r["pop"].size(), 3):
			pops[y].append(r["pop"][y])
		wins += r["wins"]
		matches += r["matches"]
	var s := {"tv": median(tvs), "world": median(worlds), "never": 100.0 * never / n,
			"pop1": median(pops[0]), "pop2": median(pops[1]), "pop3": median(pops[2]),
			"win": 100.0 * wins / maxi(matches, 1)}
	print("%-24s wins %4.1f%%   TV title shot: month %4.1f   World shot: month %4.1f (never %4.1f%%)   popularity after year 1/2/3: %d / %d / %d" % [
			label, s["win"], s["tv"], s["world"], s["never"], int(s["pop1"]), int(s["pop2"]), int(s["pop3"])])
	return s

func _init() -> void:
	await process_frame
	var n := 150
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.is_valid_int():
			n = int(arg)
	Career.save_path = "user://career_balance.cfg"
	print("%d careers each, %d years, every match simmed:" % [n, YEARS])
	var easy := summary("Easy", "easy", true, n)
	var normal := summary("Normal", "normal", true, n)
	var hard := summary("Hard", "hard", true, n)
	var flat := summary("Normal, no storylines", "normal", false, n)
	check(normal["world"] >= 9.0 and normal["world"] <= 24.0, "Normal: a World title shot in 9-24 months (%.1f)" % normal["world"])
	check(easy["world"] < normal["world"] and normal["world"] <= hard["world"] or hard["world"] < 0.0, "Easier is quicker")
	check(normal["pop3"] < 100.0, "Popularity doesn't just max out (%d after 3 years)" % int(normal["pop3"]))
	# (Most careers without storylines never get a shot, so their median is
	# only a handful of careers: count how many get there at all too.)
	check(flat["world"] < 0.0 or flat["world"] > normal["world"] or flat["never"] > normal["never"] + 20.0,
			"Storylines get you there sooner (%.1f without, %d%% never)" % [flat["world"], int(flat["never"])])
	check(flat["world"] < 0.0 or flat["world"] - normal["world"] <= 9.0, "...but not by miles")
	Career.delete_saved()
	print("career_balance: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
