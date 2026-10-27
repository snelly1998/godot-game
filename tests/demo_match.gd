extends SceneTree
# Scripted demo match. Record it with:
#   godot --write-movie demo.avi --fixed-fps 60 -s tests/demo_match.gd
# Scripted demo match for recording. Presses buttons like a player would.

var main
var p1: Wrestler
var p2: Wrestler
var frame := 0

func wait(n: int) -> void:
	for i in n:
		await physics_frame
		frame += 1

func tap(w: Wrestler, action: String, hold := 2) -> void:
	Input.action_press(w.player_prefix + action)
	await wait(hold)
	Input.action_release(w.player_prefix + action)
	await wait(1)

func idle(w: Wrestler) -> bool:
	return w.state == Wrestler.State.NORMAL and w.is_on_floor()

func log_state(tag: String) -> void:
	print("%5d %-14s P1 %3d%% x%4.0f st%d | P2 %3d%% x%4.0f y%4.0f st%d stocks %d" % [frame, tag, p1.percent, p1.global_position.x, p1.state, p2.percent, p2.global_position.x, p2.global_position.y, p2.state, p2.stocks])

func settle(max_frames := 330) -> void:
	var n := 0
	while not (idle(p1) and idle(p2)) and n < max_frames:
		await wait(1); n += 1
	await wait(6)
	log_state("settled")

func dir_to(a: Wrestler, b: Wrestler) -> String:
	return "right" if b.global_position.x > a.global_position.x else "left"

func away_from(a: Wrestler, b: Wrestler) -> String:
	return "left" if b.global_position.x > a.global_position.x else "right"

func approach(a: Wrestler, b: Wrestler, gap: float) -> void:
	var action: String = a.player_prefix + dir_to(a, b)
	Input.action_press(action)
	await wait(2)  # Always turn to face them, even when already close.
	var n := 0
	while absf(a.global_position.x - b.global_position.x) > gap and n < 150:
		await wait(1); n += 1
	Input.action_release(action)
	await wait(2)

func grab_and_throw(a: Wrestler, b: Wrestler, throw_dir: String) -> bool:
	await approach(a, b, 55)
	await tap(a, "grab")
	await wait(8)
	if a.state != Wrestler.State.HOLDING:
		return false
	await wait(25)  # Let the hold read on camera.
	await tap(a, throw_dir)
	return true

func run_off_ropes_and(a: Wrestler, b: Wrestler, finisher: String) -> void:
	# Run away from them into the ropes, bounce, and hit them on the way back.
	var action: String = a.player_prefix + away_from(a, b)
	Input.action_press(action)
	var n := 0
	while a.state != Wrestler.State.RUNNING and n < 150:
		await wait(1); n += 1
	Input.action_release(action)
	n = 0
	while absf(a.global_position.x - b.global_position.x) > 110 and a.state == Wrestler.State.RUNNING and n < 120:
		await wait(1); n += 1
	await tap(a, finisher)

## Hop up and elbow drop a downed opponent.
func elbow_drop(a: Wrestler, b: Wrestler) -> void:
	var n := 0
	while b.state != Wrestler.State.KNOCKDOWN or b.is_bouncing():
		await wait(1); n += 1
		if n > 90: return
	await approach(a, b, 45)
	await tap(a, "jump"); await wait(16)
	Input.action_press(a.player_prefix + "down"); await tap(a, "attack")
	Input.action_release(a.player_prefix + "down")

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	_run()

func _run() -> void:
	while not p1.can_act:
		await wait(1)
	# Square up.
	Input.action_press("p1_right"); Input.action_press("p2_left")
	while p2.global_position.x - p1.global_position.x > 70:
		await wait(1)
	Input.action_release("p1_right"); Input.action_release("p2_left")
	await wait(10)
	# Trade jabs.
	await tap(p1, "attack"); await wait(12)
	await tap(p2, "attack"); await wait(12)
	await tap(p1, "attack"); await settle()
	# P2 swings a lariat into P1's shield.
	await approach(p2, p1, 70)
	Input.action_press("p1_shield"); await wait(4)
	await tap(p2, "heavy"); await wait(40)
	Input.action_release("p1_shield"); await settle()
	# Irish whip into the ropes, lariat on the rebound.
	if await grab_and_throw(p1, p2, dir_to(p1, p2)):
		var n := 0
		while not (p2.state == Wrestler.State.RUNNING and signf(p2.velocity.x) == signf(p1.global_position.x - p2.global_position.x)) and n < 120:
			await wait(1); n += 1
		n = 0
		while absf(p1.global_position.x - p2.global_position.x) > 105 and n < 120:
			await wait(1); n += 1
		await tap(p1, "heavy")
	await settle()
	# P2 runs the ropes and spears P1.
	await run_off_ropes_and(p2, p1, "attack")
	await settle()
	# German suplex, then an elbow drop while they're down.
	if await grab_and_throw(p1, p2, away_from(p1, p2)):
		await wait(30)
		await elbow_drop(p1, p2)
	await settle()
	# Gorilla press.
	if await grab_and_throw(p1, p2, "up"):
		await wait(40)
	await settle()
	log_state("after press")
	# Wear them down: jab, jab, uppercut, and the odd DDT.
	var guard := 0
	while p2.percent < 90.0 and guard < 8:
		guard += 1
		if guard % 2 == 0:
			if await grab_and_throw(p1, p2, "down"):  # DDT
				await wait(30)
				if guard == 2:
					await elbow_drop(p1, p2)
		else:
			await approach(p1, p2, 50)
			Input.action_press("p1_up"); await tap(p1, "heavy"); Input.action_release("p1_up")
		await settle()
	# Finisher: whip them into the ropes and lariat them over the top.
	# If they're backed up near a rope, suplex them first to swap sides.
	var stocks: int = p2.stocks
	var room := (p2.global_position.x - 282.0) if p2.global_position.x < p1.global_position.x else (998.0 - p2.global_position.x)
	if room < 250.0:
		if await grab_and_throw(p1, p2, away_from(p1, p2)):
			await wait(20)
		await settle()
	log_state("finisher")
	if await grab_and_throw(p1, p2, dir_to(p1, p2)):
		var n := 0
		while not (p2.state == Wrestler.State.RUNNING and signf(p2.velocity.x) == signf(p1.global_position.x - p2.global_position.x)) and n < 120:
			await wait(1); n += 1
		n = 0
		while absf(p1.global_position.x - p2.global_position.x) > 105 and n < 120:
			await wait(1); n += 1
		await tap(p1, "heavy")
	var m := 0
	while p2.stocks == stocks and m < 240:
		await wait(1); m += 1
	log_state("after")
	await wait(150)  # KO, crowd pop, respawn.
	print("frames: ", frame, " p2 stocks: ", p2.stocks)
	quit()
