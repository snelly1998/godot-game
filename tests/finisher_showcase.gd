extends SceneTree
# Record it with:  godot --write-movie /full/path/finishers.avi --fixed-fps 60 -s tests/finisher_showcase.gd
# Each wrestler fills their meter, lands their signature, then their finisher.
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	var foes := {"hank": "duke", "duke": "boulder", "rayo": "hank", "boulder": "rayo",
			"colossus": "rayo", "clover": "boulder", "silas": "duke", "clint": "hank", "digger": "clint",
			"rex": "hayden", "jacques": "hustle", "mangler": "santos", "santos": "brent", "hustle": "ronan",
			"ronan": "rex", "hayden": "brent", "mcmann": "shay", "shay": "mcmann", "brent": "hayden",
			"johnny": "clint", "spike": "bjorn", "bjorn": "spike",
			"creeper": "vance", "sarge": "wildfire", "vance": "hunter", "wildfire": "sarge", "hunter": "glitter",
			"glitter": "creeper"}
	for id in Roster.ORDER:
		gs.characters[0] = id; gs.characters[1] = foes[id]
		var main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		var p1: Wrestler = main.get_node("Gameplay/Player1")
		var p2: Wrestler = main.get_node("Gameplay/Player2")
		p1.show_hitboxes = false; p2.show_hitboxes = false
		main.get_node("HUD/Controls").hide()
		while not p1.can_act: await wait(1)
		p1.global_position.x = 560; p2.global_position.x = 680
		p2.brain = CpuBrain.new("bag")
		p1.set_meter(Wrestler.METER_MAX)
		await wait(30)
		await tap("p1_heavy")  # Signature...
		await wait(50)
		p2.global_position.x = p1.global_position.x + 70 * p1.facing
		await wait(30)
		await tap("p1_finisher")  # ...then the finisher.
		while p1.state == Wrestler.State.FINISHER: await wait(1)
		await wait(70)
		main.queue_free()
		await wait(2)
	quit()
