extends SceneTree
# Screenshots/record:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/manager_showcase.gd
#   (or --write-movie /full/path/managers.avi for a clip)
# The managers at ringside: walking out with their man, waiting by the ring,
# distracting the ref, salt, a weapon slid in, and a rally.
var settings
var main

func wait(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func start(chars: Array, picks: Array, entrances := false) -> void:
	if main:
		main.queue_free()
		await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.interference = 0
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.entrances = entrances
	settings.entrance_pending = entrances
	for i in 2:
		settings.characters[i] = chars[i]
		settings.managers[i] = picks[i]
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)

func ready_up() -> void:
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	for w in main.wrestlers:
		w.can_act = false

## Look at the manager from the front, a bit wider than the fight.
func look_at_manager(m: Manager, distance := 6.5) -> void:
	var mid := (Arena.to_3d(m.position, m.depth) * 2.0 + Arena.to_3d(main.ring.global_position, 0.0)) / 3.0
	main.arena.camera.shot = {"focus": mid + Vector3(0, 0.7, 0), "distance": distance + 1.5,
			"tilt": 0.3, "speed": 6.0, "cut": true}

func _run() -> void:
	# Walking out with their man.
	await start(["bjorn", "hank"], ["auto", "auto"], true)
	await wait(60 * 4)
	await shot("01_entrance_with_hayman")
	await wait(60 * 4)
	await shot("02_entrance_ringside")
	main.entrance.skip(true)
	await ready_up()
	await wait(30)
	await shot("03_hayman_at_ringside")

	# Keenan distracts the ref while Rex has Hank down.
	await start(["rex", "hank"], ["auto", "auto"])
	await ready_up()
	var m: Manager = main.managers[0]
	var hank: Wrestler = main.wrestlers[1]
	hank.global_position.x = main.ring.global_position.x
	m._start("distract", null)
	await wait(50)
	look_at_manager(m)
	await wait(20)
	await shot("04_keenan_distracts_ref")

	# Fujiyama: salt in the eyes on the floor.
	await start(["hank", "colossus"], ["", "fuji"])
	await ready_up()
	m = main.managers[0]
	hank = main.wrestlers[0]
	hank.global_position = Vector2(m.position.x + 75.0, main.get_node("Gameplay/Floor").global_position.y)
	hank.depth = m.depth
	hank.facing = -1
	look_at_manager(m, 5.0)
	await wait(30)
	m._start("salt", hank)
	await wait(16)
	await shot("05_fujiyama_salt")
	await wait(40)
	await shot("06_salt_dazed")

	# Pallbearer slides the urn in for the Gravedigger.
	await start(["digger", "hank"], ["auto", "auto"])
	await ready_up()
	m = main.managers[0]
	look_at_manager(m)
	m._start("weapon", null)
	await wait(32)
	await shot("07_urn_slid_in")
	await wait(30)
	await shot("08_urn_in_ring")

	# Lady Lizbeth gets the crowd behind Duke.
	await start(["duke", "colossus"], ["auto", "auto"])
	await ready_up()
	m = main.managers[0]
	main.wrestlers[0].percent = 100.0
	look_at_manager(m)
	m._start("rally", null)
	await wait(45)
	await shot("09_lizbeth_rally")

	# Everyone: Jimmy Heart and Steph McMann on one side, all of them in a line-up.
	await start(["johnny", "hunter"], ["auto", "auto"])
	await ready_up()
	await wait(40)
	await shot("10_jimmy_and_steph_at_ringside")
	quit()
