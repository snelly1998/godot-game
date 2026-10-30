extends SceneTree
# Screenshots:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/career_promo_showcase.gd
# The Career hub's next match, and a storyline's promo in the ring.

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
	Career.save_path = "user://career_promo_showcase.cfg"
	# The hub: a Triple Threat for the TV title next.
	var c := Career.create("hank", "normal")
	c.event = {}
	c.scene.clear()
	c.belts["tv"] = ["duke"]
	c.card = {"kind": "tv", "match": "triple", "foes": ["duke", "rayo"], "partner": "", "title": "tv", "run_in": {},
			"note": "Triple Threat for the TV title: whoever gets the fall is champion"}
	c.save()
	var screen = load("res://scenes/career.tscn").instantiate()
	screen.cutscene_scene = ""
	root.add_child(screen)
	await wait(20)
	await shot("14_next_match")
	screen.queue_free()
	await wait(2)
	# The Mangler's go-home show: the promo.
	c = Career.create("hank", "normal")
	c.event = {}
	c.scene.clear()
	settings.career = c
	CareerStory.start(c, "legend_mangler")
	c.arc["beat"] = 2
	c.week = 0
	c.pick_card()
	CareerCutscene.pending = c.card["scene"]
	CareerCutscene.pending_title = c.card["note"]
	CareerCutscene.pending_place = "ring" if c.card.get("promo", false) else ""
	var cut = load("res://scenes/career_cutscene.tscn").instantiate()
	cut.career_scene = ""
	root.add_child(cut)
	await wait(5)
	while cut._box == null or not cut._box.visible: await wait(1)
	await wait(50)
	await shot("15_promo_callout")
	var n := 0
	while not cut._people.has("mangler") and n < 600:
		cut._advance = true
		await wait(3)
		n += 1
	while not cut._box.visible: await wait(1)
	await wait(60)
	await shot("16_promo_face_off")
	Career.delete_saved()
	quit()
