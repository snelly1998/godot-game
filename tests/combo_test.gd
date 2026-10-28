extends SceneTree
# The jab combo: strike, strike, strike = jab, hook, then the finisher of the
# string (by fighting style), with a long recovery after it. A parry, or a
# pause, ends the string. CPUs throw combos too. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/combo_test.gd

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func place() -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._clear_buttons(); w.brain = null
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	Input.action_release("p1_attack"); Input.action_release("p2_shield")
	await wait(20)

## Press strike at each of `presses` (frames from now), for `frames` frames,
## and return every move P1 started (in order) and the ones that landed.
func strikes(presses: Array, frames: int, each_frame := Callable()) -> Dictionary:
	var started := []
	var landed := []
	var on_land := func(m: String, _d: float): landed.append(m)
	p1.move_landed.connect(on_land)
	var last_t := 99.0
	for i in frames:
		if i in presses: Input.action_press("p1_attack")
		if i - 1 in presses: Input.action_release("p1_attack")
		if each_frame.is_valid(): each_frame.call(i)
		await wait(1)
		if p1.state == Wrestler.State.ATTACK and (started.is_empty() or p1.move_time() < last_t):
			started.append(p1.current_move)
		last_t = p1.move_time() if p1.state == Wrestler.State.ATTACK else 99.0
	Input.action_release("p1_attack")
	p1.move_landed.disconnect(on_land)
	return {"started": started, "landed": landed}

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	p1.no_sell_chance = 0.0; p2.no_sell_chance = 0.0

	# Three quick taps: jab, hook, kick, and every one lands.
	await place()
	var r := await strikes([0, 7, 14], 70)
	check(r["started"] == ["jab", "hook", "combo_kick"], "strike x3 = jab, hook, kick (%s)" % [r["started"]])
	check(r["landed"] == ["jab", "hook", "combo_kick"], "all three land (%s)" % [r["landed"]])
	check(p2.percent > 0.0, "and they add up (%.1f%%)" % p2.percent)
	var ender: Dictionary = Wrestler.MOVES["combo_kick"]
	check(float(ender["recovery"]) > float(Wrestler.MOVES["jab"]["recovery"]) * 2.5,
			"the last hit has a long recovery")

	# Mash it: the presses during each hit are kept, so mashing gives the whole string.
	await place()
	r = await strikes([0, 3, 6, 9, 12, 15, 18], 60)
	check(r["started"].slice(0, 3) == ["jab", "hook", "combo_kick"], "mashing strike gives the string (%s)" % [r["started"]])

	# One tap: just a jab.
	await place()
	r = await strikes([0], 40)
	check(r["started"] == ["jab"], "one tap = one jab (%s)" % [r["started"]])

	# Strike again right after a jab ends (inside COMBO_LINK): still the hook.
	await place()
	var jab: Dictionary = Wrestler.MOVES["jab"]
	var jab_frames := int(ceil((float(jab["startup"]) + float(jab["active"]) + float(jab["recovery"])) * 60.0))
	r = await strikes([0, jab_frames + 6], 60)
	check(r["started"] == ["jab", "hook"], "strike just after a jab ends = hook (%s)" % [r["started"]])

	# Wait too long and it's a fresh jab.
	await place()
	r = await strikes([0, jab_frames + int(Wrestler.COMBO_LINK * 60.0) + 15], 70)
	check(r["started"] == ["jab", "jab"], "after a pause it starts over (%s)" % [r["started"]])

	# A held direction gives the usual side move instead of carrying on.
	await place()
	var hold_right := func(i: int):
		if i == 6: Input.action_press("p1_right")
	r = await strikes([0, 7], 50, hold_right)
	Input.action_release("p1_right")
	check(r["started"].size() >= 1 and not "hook" in r["started"], "side + strike doesn't continue the string (%s)" % [r["started"]])

	# Parry the jab: the striker reels and the string is over.
	await place()
	var startup := int(round(float(jab["startup"]) * 60.0))
	var parry := func(i: int):
		if i == maxi(startup - 2, 0): Input.action_press("p2_shield")
		if i == maxi(startup - 2, 0) + 3: Input.action_release("p2_shield")
	var did := [false]
	var f := func(): did[0] = true
	p2.parried.connect(f)
	r = await strikes([0, 7, 14], 60, parry)
	p2.parried.disconnect(f)
	check(did[0], "the jab is parried")
	check(r["started"] == ["jab"], "a parry breaks the string (%s)" % [r["started"]])
	check(p2.percent == 0.0, "no damage (%.1f%%)" % p2.percent)

	# A whiffed string: the next hit waits, but still comes out.
	await place()
	p2.global_position = Vector2(900, 470)
	r = await strikes([0, 7, 14], 80)
	check(r["started"] == ["jab", "hook", "combo_kick"], "a whiffed string still comes out (%s)" % [r["started"]])
	check(r["landed"].is_empty(), "and hits nothing")

	# Fighting styles pick the last hit.
	check(Wrestler.combo_ender("") == "combo_kick", "default finisher of the string: kick")
	check(Wrestler.combo_ender("hustle") == "combo_uppercut", "boxers: uppercut")
	check(Wrestler.combo_ender("colossus") == "combo_hammer", "giants: hammer")
	check(Wrestler.combo_ender("hayden") == "combo_kick", "Hayden: superkick (a kick)")
	for style in WrestlerView.STYLES:
		var e := Wrestler.combo_ender(style)
		if not Wrestler.MOVES.has(e) or not WrestlerView.MOVE_FRAMES.has(e):
			check(false, "%s's combo finisher %s exists" % [style, e])
		for move in WrestlerView.STYLES[style].get("strikes", {}):
			if not WrestlerView.STRIKE_KITS.has(WrestlerView.STYLES[style]["strikes"][move]):
				check(false, "%s's %s kit exists" % [style, move])
	p1.move_style = "hustle"
	await place()
	r = await strikes([0, 7, 14], 70)
	check(r["started"] == ["jab", "hook", "combo_uppercut"], "a boxer's string ends in an uppercut (%s)" % [r["started"]])
	p1.move_style = ""

	# CPUs throw combos.
	await place()
	p1.brain = CpuBrain.new("hard")
	p2.brain = CpuBrain.new("bag")
	var seen := {}
	var on_move := func(m: String, _d: float): seen[m] = true
	p1.move_landed.connect(on_move)
	for i in 60 * 40:
		await wait(1)
		if seen.has("hook") and seen.has("combo_kick"): break
		if p2.percent > 80.0 or p2.state in [Wrestler.State.KNOCKDOWN, Wrestler.State.OUT, Wrestler.State.RESPAWNING] or absf(p2.global_position.x - p1.global_position.x) > 400.0:
			p1.brain = null
			await place()
			p1.brain = CpuBrain.new("hard"); p2.brain = CpuBrain.new("bag")
	p1.move_landed.disconnect(on_move)
	check(seen.has("hook"), "a CPU lands a hook (%s)" % [seen.keys()])
	check(seen.has("combo_kick"), "and finishes the string")

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
