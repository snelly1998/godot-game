extends SceneTree
# The two commentators at the front announce table: they sit there, get up
# and out of the way when the fight comes over, sit back down once it's gone,
# and stand for good once the table's smashed. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/commentators_test.gd
# Screenshots too with SHOT_DIR=/some/folder and a real renderer
# (xvfb-run ... --rendering-driver opengl3).

var fails := 0
var settings
var main
var p1: Wrestler
var p2: Wrestler
var floor_y: float

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func put(w: Wrestler, x: float, depth: float) -> void:
	w.velocity = Vector2.ZERO; w.depth_velocity = 0.0; w.state = Wrestler.State.NORMAL
	var in_ring: bool = main.ring.covers(x, depth)
	w.global_position = Vector2(x, (main.ring.global_position.y if in_ring else floor_y) - 5.0); w.depth = depth

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	var c: Commentators = main.commentators
	check(c != null and c.table.depth_center > 400.0, "commentators at the front announce table")
	check(c.seated_count() == 2, "both sitting down to start")
	# Keep the fight in the ring for a bit: they stay put.
	await wait(60)
	check(c.seated_count() == 2, "still sitting while the fight's in the ring")
	# Out on the floor, but over by the steps: no need to move.
	put(p1, 300.0, 380.0); put(p2, 360.0, 380.0)
	await wait(90)
	check(c.seated_count() == 2, "still sitting with the fight a way off down the floor")
	await shot("commentators_seated")
	# Brawl right up to the table, by the left seat.
	put(p1, 520.0, 360.0); put(p2, 600.0, 360.0)
	await wait(30)
	check(c.seated_count() == 0, "both get up when the fight comes to the table")
	await wait(90)
	for p in c.people:
		var at: Vector2 = p["at"]
		check(Vector2(at.x - p1.global_position.x, at.y - p1.depth).length() > 200.0, "stepped well away from the fight (%.0f, %.0f)" % [at.x, at.y])
		check(absf(at.x - c.table.global_position.x) > c.table.width / 2.0, "standing off the end of the table")
	await shot("commentators_standing")
	# Fight goes back into the ring: they sit back down.
	put(p1, 520.0, 0.0); put(p2, 760.0, 0.0)
	await wait(300)
	check(c.seated_count() == 2, "back in their seats once the fight has moved on")
	# Through the table!
	put(p1, 600.0, 445.0)
	await wait(2)
	c.table.break_apart()
	await wait(10)
	check(c.seated_count() == 0, "on their feet when the table breaks")
	check(c.people.all(func(p): return (p["puppet"] as StoryPuppet).frame == Commentators.ARMS_UP), "arms in the air")
	await shot("commentators_table_broken")
	put(p1, 520.0, 0.0); put(p2, 760.0, 0.0)
	await wait(400)
	check(c.seated_count() == 0, "nothing to sit at any more: they stay standing")
	await shot("commentators_after")
	print("commentators: %d failures" % fails)
	quit(fails)
