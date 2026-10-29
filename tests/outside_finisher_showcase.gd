extends SceneTree
# Record it with:  godot --write-movie /full/path/outside.avi --fixed-fps 60 -s tests/outside_finisher_showcase.gd
# Add `-- duke` at the end for just that one.
# Finishers hit out on the floor: Duke gets a ladder from the ref, Hank throws them back in first.

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.match_type = "standard"
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	# [attacker, foe, attacker spot, depth]
	var only := OS.get_cmdline_user_args()
	for bout in [["duke", "boulder", 150.0, 0.0], ["clover", "hank", 520.0, 400.0], ["hank", "duke", 1140.0, -150.0]]:
		if not only.is_empty() and not only.has(bout[0]):
			continue
		gs.characters[0] = bout[0]; gs.characters[1] = bout[1]
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		var p1: Wrestler = main.get_node("Gameplay/Player1")
		var p2: Wrestler = main.get_node("Gameplay/Player2")
		main.get_node("HUD/Controls").hide()
		while not p1.can_act: await wait(1)
		var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
		var dir := 1.0 if bout[2] < 640.0 else -1.0
		p1.global_position = Vector2(bout[2], floor_y); p2.global_position = Vector2(bout[2] + 60.0 * dir, floor_y)
		p1.depth = bout[3]; p2.depth = bout[3]
		p1.facing = int(dir); p2.facing = -int(dir)
		p2.brain = CpuBrain.new("bag")
		await wait(60)
		p1.has_finisher = true
		await tap("p1_finisher")
		while p1.state != Wrestler.State.FINISHER: await wait(1)
		while p1.state == Wrestler.State.FINISHER: await wait(1)
		await wait(90)
		main.queue_free()
		await wait(2)
	quit()
