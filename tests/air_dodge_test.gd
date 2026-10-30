extends SceneTree
# Air dodge: knocked up in the air (a juggle), press Shield to slip out of it,
# untouchable for a moment. Once per trip into the air. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/air_dodge_test.gd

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

func tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func place() -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._clear_buttons()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(20)

## Knock P2 up into the air, the way a launcher does.
func launch() -> void:
	p2.state = Wrestler.State.HITSTUN
	p2._stun_left = 1.2
	p2._stun_time = 0.0
	p2._tumbling = true
	p2.velocity = Vector2(150, -700)
	await wait(12)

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

	# Launched: Heavy dodges out of it.
	await place()
	await launch()
	check(p2.state == Wrestler.State.HITSTUN and not p2.is_on_floor(), "P2 is flying (state %d)" % p2.state)
	var dodged := [0]
	p2.air_dodged.connect(func(): dodged[0] += 1)
	await tap("p2_shield")
	check(dodged[0] == 1 and p2.state == Wrestler.State.NORMAL, "Shield in the air: an air dodge (state %d)" % p2.state)
	check(p2._invincible_left > 0.0, "and nothing touches them for a moment")
	var percent := p2.percent
	check(not p2.receive_hit(Wrestler.MOVES["jab"], p1) and p2.percent == percent, "a follow-up hit goes right through")
	var n := 0
	while not p2.is_on_floor() and n < 120: await wait(1); n += 1
	await wait(3)
	check(p2.is_on_floor() and p2.state == Wrestler.State.NORMAL, "lands on their feet, no hard landing (state %d)" % p2.state)

	# Once per trip into the air.
	await place()
	await launch()
	await tap("p2_shield")
	p2.state = Wrestler.State.HITSTUN; p2._stun_left = 1.0; p2._stun_time = 0.0
	p2._invincible_left = 0.0
	await wait(10)
	dodged[0] = 0
	await tap("p2_shield")
	check(dodged[0] == 0 and p2.state == Wrestler.State.HITSTUN, "no second dodge before landing")

	# Heavy (B) is an attack, not a dodge.
	await place()
	await launch()
	dodged[0] = 0
	await tap("p2_heavy")
	check(dodged[0] == 0 and p2.state == Wrestler.State.HITSTUN, "Heavy in the air: no air dodge (state %d)" % p2.state)

	# On the ground, Shield in hitstun does nothing.
	await place()
	dodged[0] = 0
	p2.state = Wrestler.State.HITSTUN; p2._stun_left = 0.5; p2._stun_time = 0.0
	await wait(10)
	await tap("p2_shield")
	check(dodged[0] == 0, "no air dodge on the ground")

	print("air_dodge_test: %d failed" % fails)
	quit(1 if fails else 0)
