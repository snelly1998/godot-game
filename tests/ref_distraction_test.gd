extends SceneTree
# The ref getting distracted by people who aren't in the match: a tag
# partner climbing into the ring (jump on the apron), the other team's
# partner coming in after them, a run-in. He goes over to scold them, and
# while he's busy nothing counts: pins, taps, count-outs, DQs. Run with:
#   godot --headless --fixed-fps 60 -s tests/ref_distraction_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(3)
	Input.action_release(action)
	await wait(2)

func seconds(n: float) -> int:
	return int(n * 60.0)

func start_match(type: String, slots: Array):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	while not main._started:
		await wait(1)
	return main

## Stand them still (no brain, no buttons) at x / depth on the mat.
func freeze(main, w: Wrestler, x: float, z: float) -> void:
	w.can_act = false
	w.brain = null
	w.storm_ins = false
	w.global_position = Vector2(x, main.ring.global_position.y)
	w.depth = z
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0

## `by` covers `w`, lying in the middle of the ring.
func pin(main, by: Wrestler, w: Wrestler) -> void:
	freeze(main, by, main.ring.global_position.x - 30.0, 0.0)
	freeze(main, w, main.ring.global_position.x + 20.0, 0.0)
	w.percent = 150.0
	w._knock_down(true, Vector2.ZERO)
	w._down_left = 30.0
	await wait(20)
	by._start_pin(w)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.interference = 0
	settings.stocks = 1
	settings.partners_together = false
	settings.managers_on = false

	# --- A player on the apron climbs in ---
	var main = await start_match("tag", ["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	var p3: Wrestler = main.wrestlers[2]
	var p4: Wrestler = main.wrestlers[3]
	var ref: Referee = main.referee
	main.tag_brawl.other_joins = 0.0
	p1.go_to_apron()
	p3.enter_from_apron()
	await wait(40)
	freeze(main, p3, main.ring.global_position.x - 60.0, 0.0)
	freeze(main, p2, main.ring.global_position.x + 60.0, 0.0)
	freeze(main, p4, p4.global_position.x, p4.depth)
	p4.go_to_apron()
	check(p1.state == Wrestler.State.APRON and not ref.distracted(), "P1 on the apron, the ref watching the fight")
	await tap("p1_jump")
	check(p1.is_in_play() and p1.brawling and not p1.pins_allowed, "jump on the apron: P1 climbs into the ring (not legal)")
	var n := 0
	while not ref.distracted() and n < 120:
		await wait(1)
		n += 1
	check(ref.distracted() and p1 in ref.scolding(), "the ref goes over to scold P1 (%.1fs)" % (n / 60.0))
	check(ref._bubble.visible and ref._bubble.text != "", "he yells at them: \"%s\"" % ref._bubble.text)
	await wait(30)
	var to_p1 := Vector2(p1.global_position.x - ref.position.x, p1.depth - ref.depth).length()
	check(to_p1 < Referee.SCOLD_SPOT + 40.0, "right in their face (%.0f px away)" % to_p1)
	var poses := {}
	for i in 60:
		poses[ref.puppet.frame] = true
		await wait(1)
	check(poses.size() >= 3, "finger wagging: %d different poses in a second" % poses.size())

	# Nothing counts while he's busy.
	ref._distract_left = 30.0
	await pin(main, p3, p2)
	await wait(seconds(PIN_WAIT))
	check(p3.state == Wrestler.State.PINNING and p3._hold_count == 0, "a pin while he's distracted: no count (%d)" % p3._hold_count)
	ref.stop_distraction()
	p1.end_brawl()
	n = 0
	while p3.state == Wrestler.State.PINNING and n < seconds(8.0):
		await wait(1)
		n += 1
	check(p3._hold_count >= 1 or main._game_over, "he turns round and counts it (%d, %.1fs)" % [p3._hold_count, n / 60.0])

	# --- Sent back to the corner ---
	main = await start_match("tag", ["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	p3 = main.wrestlers[2]
	p4 = main.wrestlers[3]
	ref = main.referee
	main.tag_brawl.other_joins = 0.0
	freeze(main, p1, main.ring.global_position.x - 80.0, 40.0)
	freeze(main, p2, main.ring.global_position.x + 80.0, 40.0)
	p4.storm_ins = false
	p3.storm_in()
	n = 0
	while not ref.distracted() and n < 120:
		await wait(1)
		n += 1
	check(ref.distracted() and p3 in ref.scolding(), "the CPU partner climbs in: scolded too")
	n = 0
	while p3.state != Wrestler.State.APRON and n < seconds(Referee.SCOLD_TIME + 9.0):
		await wait(1)
		n += 1
	check(p3.state == Wrestler.State.APRON and not p3.brawling, "then he sends them back to their corner (%.1fs)" % (n / 60.0))
	check(not ref.distracted(), "and he's back on the match")

	# --- The other partner comes in too ---
	main = await start_match("tag", ["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	p3 = main.wrestlers[2]
	p4 = main.wrestlers[3]
	ref = main.referee
	main.tag_brawl.other_joins = 1.0
	freeze(main, p1, main.ring.global_position.x - 80.0, 40.0)
	freeze(main, p2, main.ring.global_position.x + 80.0, 40.0)
	p3.storm_in()
	await wait(seconds(1.5))
	check(p4.is_in_play() and p4.brawling, "the other team's partner comes in after them")
	await wait(seconds(1.0))
	check(ref.scolding().size() == 2, "the ref has two to tell off (%d)" % ref.scolding().size())

	# --- Count-outs and DQs wait ---
	main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	ref = main.referee
	var ring: StageBlock = main.ring
	p2.global_position = Vector2(ring.global_position.x + ring.width / 2.0 + 120.0, main.get_node("Gameplay/Floor").global_position.y - 1.0)
	p2.depth = 0.0
	await wait(seconds(CountOut.COUNT_TIME * 2.5))
	var before: int = main.count_out.number_now()
	ref.distract(ring.rope_right() + 10.0, 0.0, 30.0)
	await wait(seconds(CountOut.COUNT_TIME * 4.0))
	check(before >= 2 and main.count_out.number_now() == before, "count-out stops while he's distracted (%d -> %d)" % [before, main.count_out.number_now()])
	check("DISTRACTED" in main.count_out._label.text, "and says so: %s" % main.count_out._label.text)
	main.count_out._disqualify(p2, p1)
	await wait(seconds(1.5))
	check(not main._game_over and p1.is_in_play(), "a weapon shot behind his back: no DQ")
	check("DIDN'T SEE" in main.message.text, "\"%s\"" % main.message.text.split("\n")[0])
	ref.stop_distraction()
	await wait(seconds(CountOut.COUNT_TIME * 1.5))
	check(main.count_out.number_now() > before, "and the count picks up again (%d)" % main.count_out.number_now())

	# --- A tap out waits for him too ---
	main = await start_match("standard", ["CPU Normal", "CPU Normal", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	ref = main.referee
	ring = main.ring
	ref.distract(ring.rope_right() + 10.0, 0.0, 30.0)
	freeze(main, p1, ring.global_position.x - 30.0, 0.0)
	freeze(main, p2, ring.global_position.x + 20.0, 0.0)
	p2._knock_down(true, Vector2.ZERO)
	p2._down_left = 30.0
	await wait(20)
	p1.rope_breaks = false
	p1._begin_hold(p2, Wrestler.State.SUBMITTING, Wrestler.State.SUBMITTED, 9999.0)
	await wait(seconds(p1.sub_time() + 1.0))
	check(p1.state == Wrestler.State.SUBMITTING and not main._game_over, "a submission while he's distracted: no tap out")
	ref.stop_distraction()
	await wait(seconds(3.0))
	check(p1.state != Wrestler.State.SUBMITTING, "he turns round and it's over")

	# --- Run-ins distract him too ---
	settings.interference = 100
	main = await start_match("standard", ["hank", "colossus", "Off", "Off"])
	ref = main.referee
	var w: Wrestler = main.interference.run_in()
	n = 0
	while not (w and w.in_ring_illegally()) and n < seconds(8.0):
		await wait(1)
		n += 1
	n = 0
	while w and not w in ref.scolding() and n < seconds(Referee.NOTICE_TIME + 1.0):
		await wait(1)
		n += 1
	check(w != null and w in ref.scolding(), "a run-in gets in the ring: the ref scolds them (%.1fs)" % (n / 60.0))
	settings.interference = 0

	# --- CPU partners come in to save a pin ---
	var saves := 0
	for tries in 6:
		main = await start_match("tag", ["CPU Normal", "CPU Normal", "CPU Normal", "CPU Normal"])
		p1 = main.wrestlers[0]
		p2 = main.wrestlers[1]
		p3 = main.wrestlers[2]
		p4 = main.wrestlers[3]
		await pin(main, p2, p1)
		n = 0
		while p2.state == Wrestler.State.PINNING and n < seconds(4.0):
			await wait(1)
			n += 1
		if p3.brawling or p3.is_in_play():
			saves += 1
	check(saves >= 1, "the CPU on the apron comes in to save their partner (%d of 6 pins)" % saves)

	print("ref_distraction_test: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)

const PIN_WAIT := 2.5
