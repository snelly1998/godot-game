class_name StoryChapter3
extends StoryMode
## Chapter 3, "The Vacant Title": with Hurricane Hank in a box, Mr. McMann
## puts the title up for grabs: Cole Carter vs. Big Jon Hustle. The coffin
## is still sitting at ringside (nobody moved it). This one's a real title
## match: pin him or make him tap, twice.
##
## Then Cole holds the belt up, the lights go out, fire shoots off the
## turnbuckles, a gong sounds... and the Gravedigger sits up in the coffin,
## holding a Cash Grab briefcase.

const RING_Y := 470.0
const FLOOR_Y := 620.0
const RING_SHEET := "res://art/story_hero_ring.png"
const HUSTLE := {"tag": "HUSTLE", "name": "Big Jon Hustle", "sheet": "res://art/story_hustle.png", "power": 0.95,
		"weight": 1.1, "scale": 1.04}
const DIGGER_SHEET := "res://art/story_digger.png"
const FALLS := 2               ## Pins or submissions to win (or lose).

var hustle: Wrestler
var coffin: Node3D
var _flames: Array[CPUParticles3D] = []


func match_type() -> String:
	return "standard"


func lineup() -> Array[Dictionary]:
	return [{"slot": 0, "level": "", "character": "", "team": 0},
			{"slot": 1, "level": "normal", "character": "", "team": 1}]


func setup(main: Node) -> void:
	super(main)
	hero.sprite_sheet = load(RING_SHEET)
	hero.stocks = FALLS
	hustle = main.wrestlers[1]
	_dress(hustle, HUSTLE)
	hustle.weight = HUSTLE["weight"]
	hustle.sprite_scale = HUSTLE["scale"]
	hustle.stocks = FALLS
	hustle.eliminated.connect(_on_hustle_beaten)
	(main._panels[1]["name"] as Label).text = HUSTLE["tag"]
	_floor_y = RING_Y


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Title match: pin him (down + grab on him while he's down) or make him tap (grab). Twice."


func _begin() -> void:
	coffin = StorySets.coffin(_main.arena, StoryChapter2.COFFIN_AT)
	var gs := get_node_or_null("/root/GameSettings")
	if gs and gs.story_retry:
		_crowd(true)
		_start_fight()
	else:
		_run_intro()


func _on_hero_beaten() -> void:
	if phase == Phase.FIGHT:
		_show_lost("YOU'RE FIRED!")


func _on_hustle_beaten() -> void:
	if phase == Phase.FIGHT:
		_run_outro()


func _crowd(on: bool) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio:
		if on:
			audio.crowd_start()
		else:
			audio.crowd_stop()


func _pop() -> void:
	_main.arena.cheer()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.crowd("pop")


func _sound(name: String) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and not _skipping:
		audio.play(name)


func _mat(x: float, depth: float) -> Vector3:
	return Arena.to_3d(Vector2(x, RING_Y), depth)


# ------------------------------------------------------------ the opening

func _run_intro() -> void:
	_begin_cutscene()
	_crowd(true)
	_fade.color.a = 1.0
	_bench(hustle)
	for w in _main.wrestlers:
		w.can_act = true
	_unbench(hero, Vector2(420, 40), 1)
	var boss := _puppet(BOSS_SHEET, _mat(640, 0), -1)
	_shot(_mat(530, 20) + Vector3(0, 1.0, 0), 4.8, {"cut": true, "side": 0.4, "tilt": 0.22})
	await _title_card("CHAPTER 3", "THE VACANT TITLE")
	await _fade_to(0.0, 1.0)
	await _say("MCMANN", "Ladies and gentlemen! Due to Hurricane Hank being... in a box...")
	await _say("MCMANN", "...the championship is hereby VACANT!")
	_pop()
	await _say("COLE", "Uh, sir? Is anybody gonna move the coffin? It's been sitting there for a week.")
	_shot(StoryChapter2.COFFIN_AT + Vector3(0, 0.8, 0), 3.4, {"side": -0.4, "tilt": 0.25})
	await _say("MCMANN", "Union rules, Carter. The coffin guy's on break. He's been on break since 1997.")
	_shot(_mat(640, 0) + Vector3(0, 1.0, 0), 5.4, {"tilt": 0.2})
	await _say("MCMANN", "Tonight, for the title: Cole Carter... versus... BIG! JON! HUSTLE!")
	_hide_box()
	_unbench(hustle, Vector2(900, 30), -1)
	hustle.pose_override = "taunt"
	_pop()
	_main.arena.camera.add_shake(0.3)
	await _wait(0.8)
	_shot(_at(hustle) + Vector3(0, 0.9, 0), 3.4, {"side": -0.5, "tilt": 0.2})
	hustle.pose_override = "jab"  # The hand wave.
	await _say("HUSTLE", "YOU CAN'T SEE ME, COLE!")
	_shot(_between(hero, hustle), 5.0, {"tilt": 0.2})
	await _say("COLE", "...I'm literally looking right at you, man.")
	hustle.pose_override = "taunt"
	await _say("HUSTLE", "That's what they all say, bro. Hustle! Loyalty! Respect! And cardio!")
	await _say("MCMANN", "And remember, Carter. You lose tonight, you're FIRED. Now let's go, I'm double-parked.")
	_hide_box()
	hustle.pose_override = ""
	_walk_puppet(boss, _mat(1060, 0) + Vector3(0, -1.5, 0), 2.6)
	await _wait(1.0)
	boss.hide()
	await _fade_to(1.0, 0.6)
	await _title_card("THE VACANT TITLE", "Pin him or make him tap. Twice.")
	_end_cutscene()
	_start_fight()


# ------------------------------------------------------------ the match

func _start_fight() -> void:
	phase = Phase.FIGHT
	_unbench(hero, Vector2(460, 0), 1)
	_unbench(hustle, Vector2(820, 0), -1)
	for w in [hero, hustle]:
		w.percent = 0.0
		w.percent_changed.emit(0.0)
		w.can_act = true
		w.pose_override = ""
		w.pins_allowed = true
	hero.brain = null
	var b := CpuBrain.new("normal")
	b.match_type = "standard"
	hustle.brain = b
	_main._started = true
	_main._show_message("FIGHT!", 0.8)
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play("bell_start")
		audio.play_music("theme_boulder")


# ------------------------------------------------------------ the ending

func _run_outro() -> void:
	phase = Phase.OUTRO
	for w in _main.wrestlers:
		w.can_act = false
	var audio := get_node_or_null("/root/Audio")
	_sound("bell_end")
	await _wait(1.2)
	var t := 0.0  # Let everyone land before the scene takes over.
	while t < 3.0 and not (hero.state == Wrestler.State.NORMAL and hero.is_on_floor()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_begin_cutscene()
	if audio:
		audio.stop_music()
	hero.brain = ScriptBrain.new()
	_bench(hustle)
	_unbench(hero, Vector2(600, 60), 1)
	hero.can_act = true
	_hold_up_belt(hero)
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "COLE CARTER IS THE NEW CHAMPION! FROM A HOSPITAL BED TO THE TOP OF THE MOUNTAIN!")
	await _say("COLE", "I did it! Mom! Dad! The guy who sold me the soup! I'M THE CHAMP!")
	_hide_box()

	# The lights go out.
	_crowd(false)
	_dim_lights(0.12, 1.5)
	await _wait(1.6)
	await _say("COLE", "...Hey. Who turned off the lights? I didn't pay for those, but still.")
	_hide_box()
	_light_turnbuckles()
	_main.arena.camera.add_shake(0.5)
	_shot(_mat(640, 0) + Vector3(0, 1.0, 0), 7.5, {"tilt": 0.3})
	await _wait(1.4)
	_sound("gong")
	_main.arena.camera.add_shake(0.6)
	_drop_belt()
	hero.pose_override = "block"  # Scared stiff.
	await _wait(1.0)
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.0, {"side": -0.4, "speed": 4.0})
	await _say("COLE", "Oh no. Oh no no no. I know that gong.")
	hero.facing = -hero.facing  # Looking around...
	await _wait(0.4)
	hero.facing = -hero.facing
	_sound("gong")
	_main.arena.camera.add_shake(0.6)
	await _say("ANNOUNCER", "Oh my God. OH MY GOD! THAT'S THE GRAVEDIGGER'S GONG!")
	await _say("CO-HOST", "But he's been dead for years! ...Then again, dying is kind of his whole thing.")

	# The coffin.
	_shot(StoryChapter2.COFFIN_AT + Vector3(0, 0.9, 0), 3.6, {"side": 0.5, "tilt": 0.25, "speed": 3.0})
	await _wait(1.2)
	var glow := OmniLight3D.new()  # A cold light on the coffin, so you can see what climbs out.
	glow.light_color = Color(0.55, 0.65, 1.0)
	glow.light_energy = 2.5
	glow.omni_range = 4.5
	_main.arena.add_child(glow)
	glow.global_position = StoryChapter2.COFFIN_AT + Vector3(0, 2.2, 1.0)
	var lid: Node3D = coffin.get_node("Lid")
	_sound("gong")
	_main.arena.camera.add_shake(1.0)
	if not _skipping:
		create_tween().tween_property(lid, "rotation:x", -2.3, 0.18).set_trans(Tween.TRANS_BACK)
	lid.rotation.x = -2.3 if _skipping else lid.rotation.x
	var digger := _puppet(DIGGER_SHEET, StoryChapter2.COFFIN_AT + Vector3(0, 0.08, 0.05), -1, "lie_up", 1.1)
	var case := _briefcase()
	case.hide()
	await _wait(0.6)
	digger.pose("getup")  # Sits bolt upright.
	_main.arena.camera.add_shake(0.4)
	await _wait(0.9)
	digger.pose("idle")
	digger.position = StoryChapter2.COFFIN_AT + Vector3(0, 0.06, 0.05)
	case.position = digger.position + Vector3(-0.3, 0.5, 0.08)
	case.show()
	_shot(digger.position + Vector3(0, 1.3, 0), 3.0, {"side": 0.3, "tilt": 0.12})
	await _say("DIGGER", "Carter... you put a man... in MY coffin.")
	await _say("DIGGER", "I SLEEP in that coffin. It's memory foam.")
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.0, {"side": -0.4})
	await _say("COLE", "Wait, you were IN there?! The whole week?! With HANK?!")
	_shot(digger.position + Vector3(0, 1.3, 0), 3.0, {"side": 0.3, "tilt": 0.12})
	await _say("DIGGER", "He talks in his sleep, brother. Constantly. About his pythons.")
	case.position = digger.position + Vector3(0.0, 1.45, 0.08)  # Up over his head.
	digger.pose("press_up")
	await _say("DIGGER", "And this... is my Cash Grab briefcase. REFEREE. I'm cashing in.")
	_shot(_at(hero) + Vector3(0, 0.9, 0), 2.6, {"side": -0.3, "speed": 5.0})
	await _say("COLE", "Oh, fuck me.")
	var ref := _puppet(REF_SHEET, _mat(860, -120), -1)
	_shot(ref.position + Vector3(0, 0.9, 0), 3.0, {"cut": true})
	await _say("REF", "...Ring the bell?")
	_hide_box()
	_sound("bell_start")
	await _fade_to(1.0, 0.25)
	if audio:
		audio.stop_music()
	_show_end_card("TO BE CONTINUED...", "Chapter 3 complete")


## Turn the arena's lights down to `k` of what they were.
func _dim_lights(k: float, seconds: float) -> void:
	var arena = _main.arena
	if _skipping:
		arena.house_lights *= k
	else:
		create_tween().tween_property(arena, "house_lights", arena.house_lights * k, seconds)
	var env_node := _main.arena.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node:
		var env := env_node.environment.duplicate() as Environment
		env.ambient_light_energy *= k
		env_node.environment = env


## Fire off all four corners.
func _light_turnbuckles() -> void:
	var ring: StageBlock = _main.ring
	var x := (ring.width / 2.0 - StageBlock.ROPE_INSET) / Arena.PIXELS_PER_METER
	var z := ring.depth / 2.0 / Arena.PIXELS_PER_METER - StageBlock.ROPE_INSET / Arena.PIXELS_PER_METER
	var top := StageBlock.ROPE_HEIGHT / Arena.PIXELS_PER_METER + 0.1
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var fire := StorySets.flame(_main.arena, Arena.to_3d(ring.global_position) + Vector3(sx * x, top, sz * z))
			fire.emitting = true
			(fire.get_node("Glow") as OmniLight3D).light_energy = 3.0
			_flames.append(fire)


## The Gravedigger's silver briefcase.
func _briefcase() -> Node3D:
	var case := Node3D.new()
	_main.arena.add_child(case)
	StorySets.box(case, Vector3(0.42, 0.3, 0.1), Vector3.ZERO, Color(0.78, 0.8, 0.85))
	StorySets.box(case, Vector3(0.14, 0.05, 0.04), Vector3(0, 0.18, 0), Color(0.3, 0.3, 0.32))
	return case
