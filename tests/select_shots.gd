extends SceneTree
# Character select screenshots (2 and 4 players, scrolled). Needs a display:
#   xvfb-run godot --rendering-driver opengl3 -s tests/select_shots.gd -- /abs/out/dir

var out := "user://"
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	settings = root.get_node("GameSettings")
	_run()

func show() -> Node:
	for c in root.get_children():
		if c != settings and c.name != "Audio": c.queue_free()
	await wait(2)
	var s = load("res://scenes/character_select.tscn").instantiate()
	s.match_scene = ""
	root.add_child(s)
	await wait(4)
	return s

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.characters.assign(["hank", "duke", "rayo", "boulder"])
	var s = await show()
	await shot("select_2p")
	for k in 3: s._move_row(0, 1)
	await shot("select_2p_scrolled")
	settings.match_type = "tag"
	settings.slots.assign(["Human", "Human", "CPU Hard", "Human"])
	settings.characters.assign(["hank", "duke", "rayo", "boulder"])
	s = await show()
	s._pick(1)
	await shot("select_4p")
	quit()
