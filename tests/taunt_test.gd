extends SceneTree
# godot --headless --fixed-fps 60 -s tests/taunt_test.gd
# The taunt button: their own poses, wide open, a little meter (not spammable).
var main
var p1: Wrestler
var p2: Wrestler
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: failures += 1

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	_run()

func _run() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = "hustle"; gs.characters[1] = "rex"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	while not p1.can_act: await wait(1)
	p1.global_position = Vector2(500, 470); p2.global_position = Vector2(800, 470)
	await wait(10)

	var view: WrestlerView = null
	for v in main.find_children("*", "WrestlerView", true, false):
		if v.wrestler == p1: view = v
	p1.set_meter(0.0)
	await tap("p1_taunt")
	check(p1.state == Wrestler.State.TAUNT, "the taunt button starts a taunt")
	check(p1.taunt_pose() == "wave", "Hustle's taunt starts with his own pose (%s)" % p1.taunt_pose())
	check(view != null and view.sprite.frame == WrestlerView.Frame.WAVE, "...and the sprite shows it")
	check(p1.can_be_grabbed(), "you can be grabbed while taunting")
	await wait(90)
	check(p1.state == Wrestler.State.NORMAL, "the taunt ends by itself")
	check(is_equal_approx(p1.meter, Wrestler.TAUNT_METER), "finishing it gives a little meter (%.1f)" % p1.meter)
	await tap("p1_taunt"); await wait(90)
	check(is_equal_approx(p1.meter, Wrestler.TAUNT_METER), "taunting again right away gives nothing more")

	# Caught taunting: a strike knocks you out of it, and no meter.
	await wait(int(Wrestler.TAUNT_COOLDOWN * 60) + 5)
	p1.set_meter(0.0)
	p2.global_position = Vector2(p1.global_position.x + 60, 470); p2.facing = -1
	await tap("p1_taunt")
	await tap("p2_attack")
	await wait(20)
	check(p1.state != Wrestler.State.TAUNT, "getting hit stops the taunt")
	await wait(90)
	check(p1.meter < Wrestler.TAUNT_METER, "an interrupted taunt gives no taunt meter (%.1f)" % p1.meter)
	print("DONE, %d failures" % failures)
	quit()
