extends SceneTree
# Checks that in matches where weapon shots are a DQ (standard rules, see
# scripts/count_out.gd) nothing gets dropped into the ring, only out on the
# ringside floor, while weapon matches still get things dropped in. Run with:
#   godot --headless --fixed-fps 60 -s tests/dq_items_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	var slots := ["Human", "Human", "Off", "Off"]
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = true
	root.add_child(main)
	await wait(1)
	while not main._started:
		await wait(1)
	return main

## Force `drops` item drops and count how many come down over the ring.
func drops_in_ring(main, drops: int) -> int:
	var ring: StageBlock = main.ring
	var inside := 0
	for i in drops:
		for it in main.get_tree().get_nodes_in_group("items"):
			it.remove_from_group("items")
			it.queue_free()
		main._item_timer = 0.0
		main._update_item_spawns(0.0)
		for it in main.get_tree().get_nodes_in_group("items"):
			var x: float = it.position.x
			if x > ring.rope_left() and x < ring.rope_right() and it.depth > ring.rope_back() and it.depth < ring.rope_front():
				inside += 1
	return inside

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	for type in ["standard", "tag", "iron"]:
		var main = await start_match(type)
		check(main.count_out != null, type + " has DQs")
		check(drops_in_ring(main, 40) == 0, type + ": no items dropped in the ring")
	for type in ["tlc", "hardcore"]:
		var main = await start_match(type)
		check(drops_in_ring(main, 40) > 0, type + ": items still dropped in the ring")
	print("DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
