extends SceneTree
# Every tag team's double-team finisher, and one team's entrance. Record with:
#   godot --write-movie /full/path/tag_teams.avi --fixed-fps 60 -s tests/tag_team_showcase.gd
# Add `-- rockers mega_powers` at the end for just those teams, `-- entrance` for the entrance.

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func by_char(main, id: String) -> Wrestler:
	for w: Wrestler in main.wrestlers:
		if w.character == id:
			return w
	return null

func start(gs, a: String, b: String, foes: Array, entrance := false):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	gs.match_type = "tag"
	gs.characters[0] = a; gs.characters[1] = foes[0]; gs.characters[2] = b; gs.characters[3] = foes[1]
	gs.slots[0] = "Human"; gs.slots[1] = "CPU Easy"; gs.slots[2] = "CPU Easy"; gs.slots[3] = "CPU Easy"
	gs.entrances = entrance
	gs.entrance_pending = entrance
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	for w: Wrestler in main.wrestlers:
		w.show_hitboxes = false
		if w.brain:
			w.brain = CpuBrain.new("bag")
	main.get_node("HUD/Controls").hide()
	while not main._started: await wait(1)
	return main

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.items = false
	gs.interference = 0
	gs.partners_together = false
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only.has("entrance"):
		var main = await start(gs, "hank", "duke", ["rayo", "santos"], true)
		await wait(90)
	for key in TagTeams.TEAMS:
		if not only.is_empty() and not only.has(key):
			continue
		var members: Array = TagTeams.TEAMS[key]["members"]
		var main = await start(gs, members[0], members[1], ["rayo", "santos"])
		var p1: Wrestler = by_char(main, members[0])
		var foe: Wrestler = by_char(main, "rayo")
		var x: float = main.ring.global_position.x
		p1.global_position = Vector2(x - 60.0, main.ring.global_position.y)
		foe.global_position = Vector2(x + 10.0, main.ring.global_position.y)
		p1.depth = main.ring.depth_center; foe.depth = main.ring.depth_center
		p1.facing = 1; foe.facing = -1
		await wait(40)
		p1.has_finisher = true
		await tap("p1_finisher")
		var n := 0
		while p1.state != Wrestler.State.FINISHER and n < 60: await wait(1); n += 1
		while p1.state == Wrestler.State.FINISHER: await wait(1)
		await wait(80)
	quit()
