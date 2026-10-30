extends SceneTree
# Screenshots:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/career_signing_showcase.gd
# A new career: the boss signs you in his office.

func wait(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	_run()

func _run() -> void:
	await wait(2)
	Career.save_path = "user://career_signing_showcase.cfg"
	var c := Career.create("hank", "normal")
	root.get_node("GameSettings").career = c
	CareerCutscene.pending = c.scene.duplicate()
	CareerCutscene.pending_title = ""
	var cut = load("res://scenes/career_cutscene.tscn").instantiate()
	cut.career_scene = ""
	root.add_child(cut)
	await wait(5)
	while cut._box == null or not cut._box.visible: await wait(1)
	await wait(60)
	await shot("12_signing_pitch")
	while not cut._choices.visible:
		cut._advance = true
		await wait(5)
	await wait(10)
	await shot("13_signing_contract")
	Career.delete_saved()
	quit()
