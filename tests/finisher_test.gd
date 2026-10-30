extends SceneTree
# Meter, signature moves and finishers. Run from this folder with:
#   godot --headless -s tests/finisher_test.gd

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func tap(action: String, frames := 1) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func place(a: Vector2, b: Vector2) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0
	p1.global_position = a; p2.global_position = b
	p1.facing = 1; p2.facing = -1
	await wait(20)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	check(p1.character == "hank" and p1.signature == "signature_boot" and p1.finisher == "hurricane_leg_drop", "Hank has his signature and finisher")

	# The meter fills as you deal (and take) damage.
	await place(Vector2(600, 470), Vector2(650, 470))
	p1.set_meter(0.0); p2.set_meter(0.0)
	await tap("p1_attack"); await wait(20)
	check(p1.meter > 2.0 and p2.meter > 1.0 and p1.meter > p2.meter, "a jab fills both meters, the hitter's more (%.1f, %.1f)" % [p1.meter, p2.meter])

	# Not full: heavy is the normal lariat.
	await place(Vector2(600, 470), Vector2(660, 470))
	await tap("p1_heavy"); await wait(2)
	check(p1.current_move == "lariat", "heavy without a full meter is the lariat")
	await wait(60)

	# Full meter: heavy is the signature, and landing it readies the finisher.
	await place(Vector2(560, 470), Vector2(660, 470))
	p1.set_meter(Wrestler.METER_MAX)
	var landed := [""]
	p1.signature_landed.connect(func(n): landed[0] = n)
	var sig_started := [""]
	p1.signature_started.connect(func(n): sig_started[0] = n)
	await tap("p1_heavy"); await wait(2)
	check(p1.current_move == "signature_boot" and p1.meter == 0.0, "full meter + heavy = Hurricane Boot, meter spent")
	var s8 := 0
	while p1.state != Wrestler.State.FINISHER and s8 < 30: await wait(1); s8 += 1
	check(sig_started[0] == "HURRICANE BOOT" and p1.in_signature() and p2.state == Wrestler.State.FINISHED,
			"it connects and the signature's show starts")
	await tap("p2_attack"); await tap("p2_jump")
	check(p2.state == Wrestler.State.FINISHED, "can't escape it either")
	var sig_frames := 0
	while p1.state == Wrestler.State.FINISHER and sig_frames < 600: await wait(1); sig_frames += 1
	print("   signature took %d frames (%.2fs)" % [sig_frames, sig_frames / 60.0])
	check(landed[0] == "HURRICANE BOOT" and p1.finisher_ready() and p2.percent > 5.0, "landing it readies the finisher (%.0f%%)" % p2.percent)
	check(p2.state == Wrestler.State.DIZZY and p1.state == Wrestler.State.NORMAL and p1.pose_override == "" and p2.pose_override == "",
			"afterwards they're up and dazed (%s)" % p2.state)
	var hank_gap := (p2.global_position.x - p1.global_position.x) * p1.facing
	check(hank_gap > 30.0 and hank_gap < 90.0 and p2.facing == -p1.facing, "right in front of Hank, facing him (%.0f px)" % hank_gap)
	# Set up for the finisher: it connects.
	await tap("p1_finisher")
	s8 = 0
	while p1.state != Wrestler.State.FINISHER and s8 < 30: await wait(1); s8 += 1
	check(p1.state == Wrestler.State.FINISHER and not p1.in_signature(), "the finisher straight after connects")
	while p1.state == Wrestler.State.FINISHER: await wait(1)
	await wait(200)
	p1.has_finisher = true

	# It's banked: no timer runs it out.
	await wait(400)
	check(p1.finisher_ready(), "the finisher stays banked until you use it")

	# Out of reach: the strike whiffs and the finisher is gone.
	await place(Vector2(400, 470), Vector2(800, 470))
	p1.has_finisher = true
	var missed := [false]
	p1.finisher_missed.connect(func(): missed[0] = true)
	await tap("p1_finisher"); await wait(2)
	check(p1.state == Wrestler.State.ATTACK and p1.current_move == "finisher_strike", "the finisher button throws the finisher strike")
	await wait(40)
	check(missed[0] and p1.state != Wrestler.State.FINISHER and not p1.finisher_ready(), "too far away: it whiffs and the finisher is spent")

	# Into a shield: it goes right through (finishers can't be blocked).
	await place(Vector2(600, 470), Vector2(670, 470))
	p1.has_finisher = true
	missed[0] = false
	Input.action_press("p2_shield"); await wait(4)
	check(p2.state == Wrestler.State.SHIELD, "P2 shields")
	await tap("p1_finisher")
	var through := 0
	while p1.state != Wrestler.State.FINISHER and through < 30: await wait(1); through += 1
	Input.action_release("p2_shield")
	check(not missed[0] and p1.state == Wrestler.State.FINISHER and p2.state == Wrestler.State.FINISHED, "a shield doesn't block it: the finisher starts")
	var done := 0
	while p1.state == Wrestler.State.FINISHER and done < 1200: await wait(1); done += 1
	await wait(200)

	# In reach and it connects: the show.
	await place(Vector2(600, 470), Vector2(670, 470))
	p1.has_finisher = true
	var started := [""]
	var impact := [false]
	p1.finisher_started.connect(func(n): started[0] = n)
	p1.finisher_impact.connect(func(_n): impact[0] = true)
	await tap("p1_finisher")
	var w8 := 0
	while p1.state != Wrestler.State.FINISHER and w8 < 30: await wait(1); w8 += 1
	check(p1.state == Wrestler.State.FINISHER and p2.state == Wrestler.State.FINISHED, "the strike connects and the finisher starts")
	check(started[0] == "HURRICANE LEG DROP", "it's the Hurricane Leg Drop (%s)" % started[0])
	await tap("p2_attack"); await tap("p2_jump")
	check(p2.state == Wrestler.State.FINISHED, "can't escape it")
	var before := p2.percent
	var frames := 0
	while p1.state == Wrestler.State.FINISHER and frames < 1200: await wait(1); frames += 1
	print("   finisher took %d frames (%.2fs)" % [frames, frames / 60.0])
	await wait(2)
	check(impact[0] and p2.percent >= before + 26.0 * Wrestler.DAMAGE_SCALE, "it lands for big damage (%.0f%%)" % p2.percent)
	check(p1.state == Wrestler.State.NORMAL and p2.state == Wrestler.State.KNOCKDOWN and p1.pose_override == "",
			"afterwards: Hank's free, P2 is flat on the mat (%s, %s)" % [p1.state, p2.state])
	check(not p1.finisher_ready(), "the finisher is used up")
	await wait(200)

	# Every wrestler's finisher plays through and stays in the ring, even from the ropes.
	for id in Finishers.TIMELINES:
		for side in [[300.0, 370.0, 1], [980.0, 910.0, -1]]:
			await place(Vector2(side[0], 470), Vector2(side[1], 470))
			p1.facing = side[2]
			p1.finisher = id
			p1.has_finisher = true
			await tap("p1_finisher")
			var m := 0
			while p1.state != Wrestler.State.FINISHER and m < 30: await wait(1); m += 1
			var ok: bool = p1.state == Wrestler.State.FINISHER
			var lo := 2000.0
			var hi := -2000.0
			var n := 0
			while p1.state == Wrestler.State.FINISHER and n < 1200:
				await wait(1); n += 1
				for w in [p1, p2]:
					lo = minf(lo, w.global_position.x); hi = maxf(hi, w.global_position.x)
			# Rope finishers can go out to the apron (and swing out over the floor).
			var slack := 5.0 if not Finishers.TIMELINES[id].has("rope") else 70.0
			check(ok and p2.state == Wrestler.State.KNOCKDOWN and lo > p1.ring.rope_left() - slack and hi < p1.ring.rope_right() + slack,
					"%s from x %d plays through inside the ring (%.0f to %.0f)" % [id, side[0], lo, hi])
			check(p1.global_position.x > p1.ring.rope_left() and p1.global_position.x < p1.ring.rope_right()
					and p2.global_position.x > p1.ring.rope_left() and p2.global_position.x < p1.ring.rope_right(),
					"%s ends with both back inside the ropes" % id)
			await wait(220)

	# Every signature plays through in the ring and leaves them dazed in front of us.
	check(Signatures.TIMELINES.size() == Wrestler.SIGNATURES.size(), "every signature has its show")
	for id in Wrestler.SIGNATURES:
		for side in [[300.0, 370.0, 1], [980.0, 910.0, -1]]:
			await place(Vector2(side[0], 470), Vector2(side[1], 470))
			p1.facing = side[2]
			p1.signature = id
			p1.has_finisher = false
			p1.set_meter(Wrestler.METER_MAX)
			await tap("p1_heavy")
			var m := 0
			while p1.state != Wrestler.State.FINISHER and m < 40: await wait(1); m += 1
			var ok: bool = p1.in_signature()
			var lo := 2000.0
			var hi := -2000.0
			var n := 0
			while p1.state == Wrestler.State.FINISHER and n < 600:
				await wait(1); n += 1
				for w in [p1, p2]:
					lo = minf(lo, w.global_position.x); hi = maxf(hi, w.global_position.x)
			var slack := 5.0 if not Signatures.TIMELINES[id].has("rope") else 70.0
			var gap := (p2.global_position.x - p1.global_position.x) * p1.facing
			check(ok and p2.state == Wrestler.State.DIZZY and p1.finisher_ready() and gap > 30.0 and gap < 90.0
					and lo > p1.ring.rope_left() - slack and hi < p1.ring.rope_right() + slack,
					"%s from x %d plays through (%.1fs), %.0f px in front, inside the ring (%.0f to %.0f)" % [id, side[0], n / 60.0, gap, lo, hi])
			await wait(150)

	# Losing a stock loses a banked finisher.
	p1.infinite_stocks = true
	p1.has_finisher = true
	p1._lose_stock()
	check(not p1.finisher_ready(), "losing a stock loses the banked finisher")
	await wait(200)

	# A CPU uses its finisher.
	await place(Vector2(600, 470), Vector2(680, 470))
	p2.brain = CpuBrain.new("hard")
	p2.has_finisher = true
	var cpu_did := false
	for i in 120:
		await wait(1)
		if p2.state == Wrestler.State.FINISHER: cpu_did = true
	check(cpu_did, "a CPU with its finisher ready uses it")
	print("DONE, %d failures" % fails)
	quit(fails)
