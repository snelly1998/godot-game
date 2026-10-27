extends SceneTree
# Screenshots of the pause menu, for checking how it looks. Needs a display:
#   xvfb-run godot --rendering-driver opengl3 -s tests/pause_showcase.gd -- /abs/out/dir
# Or a clip flicking through the move list:
#   godot --write-movie /full/path/pause.avi --fixed-fps 30 -s tests/pause_showcase.gd -- movie

var out := "user://"

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(2)
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	var settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	settings.mode = settings.Mode.TRAINING
	settings.characters.assign(["boulder", "duke"])
	_run()

func pick(menu, name: String, at: float) -> void:
	for row in menu._rows.get_children():
		if row is Button and row.text.strip_edges().begins_with(name):
			row.grab_focus()
	await wait(1)
	menu._preview._t = at
	menu._preview.playing = false
	menu._preview.queue_redraw()

func _run() -> void:
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main.p1.can_act: await wait(1)
	await wait(20)
	var menu: PauseMenu = main.pause_menu
	menu.open()
	if out == "movie":
		await _movie(menu)
		quit()
		return
	menu._drop(Item.Kind.CHAIR)
	await shot("pause_training")
	menu._show_moves()
	await wait(3)
	await pick(menu, "Lariat", 0.26)
	await shot("moves_lariat")
	await pick(menu, "German Suplex", 0.12 + 0.25 + 0.3)
	await shot("moves_suplex")
	await pick(menu, "Elbow Drop", 0.2)
	await shot("moves_elbow_drop")
	await pick(menu, "Chair Shot", 0.2)
	await shot("moves_chair")
	await pick(menu, "Finisher", 1.0)
	await shot("moves_finisher")
	await pick(menu, "Pin", 1.0)
	await shot("moves_pin")
	menu._show_main()
	menu.resume()
	await wait(80)
	await shot("chair_dropped")
	quit()


func _movie(menu: PauseMenu) -> void:
	await wait(30)
	menu._show_moves()
	for m in [["Jab", 1], ["Lariat", 2], ["Big Boot", 1], ["Spear", 2], ["Elbow Drop", 2], ["Dropkick", 2],
			["German Suplex", 2], ["DDT", 2], ["Air Suplex", 2], ["Chair Shot", 2], ["Signature", 2], ["Finisher", 1]]:
		for row in menu._rows.get_children():
			if row is Button and row.text.strip_edges().begins_with(m[0]):
				row.grab_focus()
		await wait(1)
		var loop: float = menu._preview._length() + menu._preview.REST
		await wait(int(loop * 30.0 * m[1]) + 4)
	menu._show_main()
	await wait(30)
	menu._drop(Item.Kind.LADDER)
	await wait(20)
	menu.resume()
	await wait(60)
