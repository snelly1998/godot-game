extends SceneTree
# The match star rating (scripts/match_rating.gd) and the match HUD without
# the control reminders. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/rating_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String, slots: Array, mode = null):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS if mode == null else mode
	settings.match_type = type
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	return main

func wait_for_go(main) -> void:
	while not main._started:
		await wait(1)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.stocks = 1
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)
	settings.entrances = false

	# --- Scoring, with nobody moving ---
	var main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	var r: MatchRating = main.rating
	check(r != null and r.stars() == 0.0, "a match starts at no stars")
	check(not main.get_node("HUD/Controls").visible, "no control reminders during a standard match")
	var p1: Wrestler = main.p1
	for i in 6:
		p1.move_landed.emit("jab", 3.0)
	var spam := r.points
	r.points = 0.0
	for m in ["jab", "big_boot", "lariat", "suplex", "ddt", "spear"]:
		p1.move_landed.emit(m, 8.0)
	check(r.points > spam * 2.0, "six different moves beat the same move six times (%.1f vs %.1f)" % [r.points, spam])
	r.points = 0.0
	main.p2.pin_count.emit(1)
	main.p2.pin_count.emit(2)
	p1.kicked_out.emit()
	var near_fall := r.points
	r.points = 0.0
	r._finished_at[p1] = r._time
	main.p2.pin_count.emit(2)
	p1.kicked_out.emit()
	check(r.points > near_fall * 2.0, "kicking out of a finisher beats a plain near fall (%.1f vs %.1f)" % [r.points, near_fall])
	r.points = 2000.0
	await wait(2)
	check(r.stars() <= 5.0 and r.stars() >= 4.75, "tops out at five stars (%.2f)" % r.stars())
	check(fmod(r.stars() * 4.0, 1.0) == 0.0, "quarter stars")
	check(MatchRating.stars_text(3.25) == "3 1/4" and MatchRating.stars_text(0.0) == "DUD", "3.25 reads 3 1/4, none is a DUD")

	# --- A whole CPU match ---
	var ratings := []
	for n in 3:
		main = await start_match("standard", ["CPU Hard", "CPU Hard", "Off", "Off"])
		await wait_for_go(main)
		var frames := 0
		var went_down := false
		var last := 0.0
		while not main._game_over and frames < 360 * 60:
			await wait(1)
			frames += 1
			if main.rating.stars() < last: went_down = true
			last = main.rating.stars()
		check(main._game_over, "CPU match %d finishes (%ds)" % [n + 1, frames / 60])
		check(not went_down, "the live rating never goes down")
		await wait(70)
		var f: float = main.rating.final_stars()
		ratings.append(f)
		print("   rating %s (%.2f), live %.2f, %.0f points, %d moves: %s" % [MatchRating.stars_text(f), f,
				main.rating.stars(), main.rating.points, main.rating._uses.size(), ", ".join(main.rating.highlights)])
		check(main.results != null and main.results.visible, "the results card shows the final rating")
	check(ratings.any(func(x): return x > 0.5), "a real match gets some stars")

	# --- Training keeps its move prompts, and has no rating ---
	main = await start_match("standard", ["Human", "Off", "Off", "Off"], settings.Mode.TRAINING)
	check(main.rating == null, "no rating in Training")
	var label: Label = main.get_node("HUD/Controls")
	check(label.visible and label.text.contains("Strike ["), "Training still spells out the moves")

	# --- A cage match says how to win, then the line fades ---
	main = await start_match("cage", ["CPU Easy", "CPU Easy", "Off", "Off"])
	label = main.get_node("HUD/Controls")
	check(label.visible and label.text.begins_with("STEEL CAGE") and not label.text.contains("P1:"), "cage: just how to win, no key list")
	await wait_for_go(main)
	await wait(int((main.GOAL_SECONDS + 1.5) * 60))
	check(not label.visible, "...and it goes once the fight's on")

	print("DONE, %d failures" % fails)
	quit(1 if fails > 0 else 0)
