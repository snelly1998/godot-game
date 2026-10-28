extends SceneTree
# Times CPU vs CPU one-stock matches (not a pass/fail test). Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/match_length_bench.gd -- [matches] [difficulty]

var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 5
	var level := ("CPU " + args[1].capitalize()) if args.size() > 1 else "CPU Hard"
	var times: Array[float] = []
	for i in count:
		for c in root.get_children():
			if c.name != "GameSettings": c.queue_free()
		await wait(2)
		settings.mode = settings.Mode.VS
		settings.slots[0] = level; settings.slots[1] = level
		settings.stocks = 1
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		var frames := 0
		while not main._started and frames < 60 * 60:
			await wait(1); frames += 1
		frames = 0
		while not main._game_over and frames < 60 * 600:
			await wait(1); frames += 1
		var p1: Wrestler = main.get_node("Gameplay/Player1")
		var p2: Wrestler = main.get_node("Gameplay/Player2")
		times.append(frames / 60.0)
		print("match %d: %.0fs, %.0f%% vs %.0f%%%s" % [i + 1, frames / 60.0, p1.percent, p2.percent, "" if main._game_over else " (no finish)"])
	times.sort()
	var total := 0.0
	for t in times: total += t
	print("RESULT %s: median %.0fs, mean %.0fs, min %.0fs, max %.0fs" % [level, times[times.size() / 2], total / times.size(), times[0], times[-1]])
	quit()
