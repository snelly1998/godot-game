extends SceneTree
# Stomping/slapping the mat before a finisher ("mat" beats) and the mat
# sounds. Run from this folder with:
#   godot --headless -s tests/tune_up_test.gd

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

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	var audio = root.get_node_or_null("Audio")
	if audio == null:
		audio = load("res://scripts/audio.gd").new()
		audio.name = "Audio"
		root.add_child(audio)
	check(audio._effect("tune_up") != null and audio._effect("slam") != null, "the tune-up and slam sounds load")
	check(audio._variants(Audio.SFX_DIR, "mat", Audio.SFX_EXTS).size() == 4, "4 mat sounds, used for the slams")

	for id in ["sweet_chin_serenade", "rulers_spear", "viper_rko"]:
		var taps := 0
		for beat in Finishers.TIMELINES[id]["beats"]:
			if beat.size() > 2 and beat[2] == "mat":
				taps += 1
		check(taps >= 2, "%s stomps/pounds the mat %d times" % [id, taps])

	# Golden Gage's Golden Boot: every stomp is heard.
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.percent = 0.0
	p1.global_position = Vector2(560, 470); p2.global_position = Vector2(620, 470)
	p1.facing = 1; p2.facing = -1
	p1.finisher = "sweet_chin_serenade"
	await wait(20)
	var stomps := [0]
	p1.mat_tapped.connect(func(_p): stomps[0] += 1)
	p1.has_finisher = true
	p1._start_finisher(p2)
	var f := 0
	while p1.state == Wrestler.State.FINISHER and f < 900: await wait(1); f += 1
	check(stomps[0] == 6, "the Golden Boot tune-up: %d stomps heard" % stomps[0])

	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
