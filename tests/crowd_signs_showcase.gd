extends SceneTree
# Screenshots/record:  godot --write-movie /full/path/signs.avi --fixed-fps 30 -s tests/crowd_signs_showcase.gd
# Fans in the crowd hold up signs for the wrestlers in the match, and wave
# them on big moments. Also checks the sign texts.
var settings
var main
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: failures += 1

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hustle"; settings.characters[1] = "rex"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	var signs: CrowdSigns = main.arena.crowd_signs
	check(signs != null and signs.signs().size() >= 15, "the crowd has signs (%d)" % (signs.signs().size() if signs else 0))
	var texts := CrowdSigns.texts_for([main.get_node("Gameplay/Player1"), main.get_node("Gameplay/Player2")])
	check("YOU CAN'T SEE ME" in texts and "STRUTTIN'!" in texts, "catchphrases for Valor and Rex")
	check("LET'S GO VALOR!" in texts and "REX SUCKS" in texts, "cheers for the face, boos for the heel")
	var named := 0
	for s in signs.signs():
		if str(s.get_meta("text")) in texts: named += 1
	check(named >= signs.signs().size() / 2, "most signs are about the wrestlers in the match")
	await wait(60)
	await shot("signs_calm")
	var calm_y: float = 0.0
	for s in signs.signs(): calm_y += s.position.y - (s.get_meta("base") as Vector3).y
	main.arena.cheer()
	await wait(20)
	await shot("signs_cheer")
	var cheer_y: float = 0.0
	for s in signs.signs(): cheer_y += s.position.y - (s.get_meta("base") as Vector3).y
	check(cheer_y > calm_y, "signs go up on a big moment")
	await wait(120)
	print("crowd signs: %d failures" % failures)
	quit(failures)
