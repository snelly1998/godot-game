extends SceneTree
# Screenshots:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/broadcast_showcase.gd
# A Career big show on TV: the title card, the lower third and the bug,
# and the branding round the ring.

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
	var settings = root.get_node("GameSettings")
	Career.save_path = "user://broadcast_showcase.cfg"
	var c := Career.create("hank", "normal")
	c.event = {}
	c.scene.clear()
	c.month = 8
	c.week = 1
	c.belts["tv"] = ["duke"]
	c.card = {"kind": "ppv", "match": "triple", "foes": ["duke", "rayo"], "partner": "", "title": "tv", "run_in": {}, "note": ""}
	settings.mode = settings.Mode.CAREER
	settings.career = c
	settings.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	main.get_node("HUD/Controls").hide()
	await wait(25)
	await shot("17_show_intro")
	while not main._started: await wait(1)
	await wait(30)
	await shot("18_lower_third")
	# The side of the ring, up close.
	var cam = main.arena.camera
	cam.shot = {"focus": main.arena._ring_center + Vector3(main.arena._rope_x + 0.2, -0.4, 0.6), "distance": 3.6, "tilt": 0.1, "speed": 20.0}
	await wait(40)
	await shot("19_ring_side")
	main.queue_free()
	await wait(2)
	# A Vs match at the TV Arena: the brand on the apron.
	settings.mode = settings.Mode.VS
	settings.career = null
	settings.venue = "tv"
	settings.entrance_pending = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(2)
	main.get_node("HUD/Controls").hide()
	while not main._started: await wait(1)
	var cam2 = main.arena.camera
	cam2.shot = {"focus": main.arena._ring_center + Vector3(0, -0.5, 1.6), "distance": 5.0, "tilt": 0.05, "speed": 20.0}
	await wait(40)
	await shot("20_vs_apron")
	Career.delete_saved()
	quit()
