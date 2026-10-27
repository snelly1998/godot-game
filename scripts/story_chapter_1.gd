class_name StoryChapter1
extends StoryMode
## Chapter 1, "Ambushed": Cole Carter, a babyface on the rise, leaves the
## arena after a big win and the Wrecking Crew (Hurricane Hank and five more
## heels from the locker room) jump him in a back street. You fight all six,
## then Hank gets back up with a gun.
##  - Only two thugs come at you at once; the rest circle and wait their
##    turn (ThugBrain).
##  - A thug knocked down at high damage stays down, lying in the street.
##  - No referee, so no pins: Cole loses a stock when he's knocked down at
##    HERO_BEATEN % (and gets back up fresh).

## The street: x from the brick wall to the fence, y is depth from the curb
## (the parked car) to the front.
const STREET_WALLS := Rect2(40.0, -300.0, 1200.0, 640.0)
## The Wrecking Crew, led by Hurricane Hank. `beaten`: % at which a knockdown keeps them down.
const CREW := [
	{"tag": "HANK", "sheet": "res://art/thug_hank.png", "level": "normal", "power": 0.75, "weight": 1.2, "beaten": 60.0, "scale": 1.06},
	{"tag": "TANK", "sheet": "res://art/thug_tank.png", "level": "normal", "power": 0.75, "weight": 1.3, "beaten": 65.0, "scale": 1.08},
	{"tag": "SPIDER", "sheet": "res://art/thug_spider.png", "level": "easy", "power": 0.55, "weight": 0.9, "beaten": 40.0},
	{"tag": "MOUSE", "sheet": "res://art/thug_mouse.png", "level": "easy", "power": 0.5, "weight": 0.8, "beaten": 35.0, "scale": 0.94},
	{"tag": "DEUCE", "sheet": "res://art/thug_deuce.png", "level": "easy", "power": 0.55, "weight": 0.95, "beaten": 40.0},
	{"tag": "RAZOR", "sheet": "res://art/thug_razor.png", "level": "normal", "power": 0.65, "weight": 1.0, "beaten": 50.0},
]
## Where everyone stands when the fight starts: Cole, then the Crew around him.
const FIGHT_SPOTS := [Vector2(600, 30), Vector2(800, -60), Vector2(820, 160), Vector2(400, -120),
		Vector2(380, 150), Vector2(720, 280), Vector2(470, 300)]
const MAX_ATTACKERS := 2       ## Thugs allowed to go at you at once.
const PICK_TIME := 2.5         ## Seconds between swapping who's attacking.
const HERO_BEATEN := 150.0

var crew: Array[Wrestler] = []
var beaten: Array[Wrestler] = []
var _pick_left: float = 0.0
var _bodies := {}              ## Beaten thug -> the Sprite3D of him lying there.


func match_type() -> String:
	return "street"


func walls() -> Variant:
	return STREET_WALLS


## Cole on Player 1's controls, then the six heels.
func lineup() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": "", "team": 0}]
	for i in CREW.size():
		list.append({"slot": i + 1, "level": CREW[i]["level"], "character": "", "team": 1})
	return list


func setup(main: Node) -> void:
	super(main)
	for i in CREW.size():
		var w: Wrestler = main.wrestlers[i + 1]
		_dress(w, CREW[i])
		w.stocks = 1
		w.weight = CREW[i]["weight"]
		w.sprite_scale = CREW[i].get("scale", 1.0)
		w.body_color = Color(0.75, 0.75, 0.8)
		w.set_meta("crew", CREW[i])
		crew.append(w)
	for w in main.wrestlers:
		w.wall_name = "WALL"
	# Only Cole's damage and meter on the HUD; the Crew get a head count.
	for i in range(1, main._panels.size()):
		for key in ["name", "percent", "stocks"]:
			(main._panels[i][key] as Label).hide()
		main._meters[i].hide()


## The street's solid things: a dumpster to dive off, two crates to slam
## people through, and trash cans and a pipe lying about.
func build_venue(floor_y: float) -> bool:
	_main._add_prop("dumpster", Vector2(250.0, floor_y - 110.0), Vector2(150.0, 110.0), -235.0, 90.0, false)
	_main._add_prop("crate", Vector2(1000.0, floor_y - 80.0), Vector2(80.0, 80.0), -255.0, 80.0, true)
	_main._add_prop("crate", Vector2(1085.0, floor_y - 80.0), Vector2(80.0, 80.0), -250.0, 80.0, true)
	var items := [[Item.Kind.TRASH_CAN, 430.0, -230.0], [Item.Kind.TRASH_CAN, 160.0, 200.0], [Item.Kind.PIPE, 900.0, 120.0]]
	for it in items:
		_main.spawn_item(it[0], Vector2(it[1], floor_y - 5.0), it[2])
	return true


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Esc: pause, move list     Take out all six. Knock them down hard and they stay down."


func _begin() -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.crowd_stop()  # No crowd out here.
	_main.arena.camera.min_distance = 5.0
	var gs := get_node_or_null("/root/GameSettings")
	if gs and gs.story_retry:
		_start_fight()
	else:
		_run_intro()


func _on_hero_beaten() -> void:
	if phase == Phase.FIGHT:
		_show_lost("THE CREW GOT YOU")


func _run_intro() -> void:
	_begin_cutscene()
	_fade.color.a = 1.0
	_place(hero, Vector2(90, 40), 1)
	var hangouts := [Vector2(900, -260), Vector2(1010, -200), Vector2(1130, -130), Vector2(1190, 60),
			Vector2(1110, 210), Vector2(990, 280)]
	for i in crew.size():
		_place(crew[i], hangouts[i], -1)
	for w in _main.wrestlers:
		w.can_act = true  # (Their ScriptBrains do the walking.)
	_follow_hero_shot(4.4)
	await _title_card("CHAPTER 1", "AMBUSHED")
	await _fade_to(0.0, 1.2)

	_walk(hero, Vector2(470, 40))
	await _wait(0.8)
	await _say("COLE", "Main event's done. Title shot next week. Life is fucking GOOD.")
	await _say("COLE", "Car's right there. Nobody ever gets jumped walking down a dark alley at 2 AM, right?")
	await _until_arrived(hero, 4.0)
	await _say("???", "Hey! Mister Main Event!")

	var hank := crew[0]
	_follow = null
	_shot(_at(hank) + Vector3(-0.6, 0.5, 0), 4.6, {"side": -0.8})
	await _wait(0.6)
	_walk(hank, Vector2(730, -60))
	await _say("HANK", "Big win tonight, Cole. The fans love you, brother. They chant your name.")
	await _say("HANK", "Shame there's no cameras back here, dude. Nobody chants in an alley.")
	# The rest of the Crew come out of the shadows and surround him.
	_shot(Vector3(0.0, 0.2, 0.0) + Arena.to_3d(Vector2(640, _floor_y)) * Vector3(1, 1, 0), 7.6)
	for i in range(1, crew.size()):
		_walk_path(crew[i], _surround_path(i))
	await _say("COLE", "Hurricane Hank and the Wrecking Crew. Six on one? Really?")
	await _say("COLE", "You assholes couldn't win a tag match if you had five partners. Oh wait. You do.")
	await _say("TANK", "No referee out here, pretty boy.")
	await _say("SPIDER", "Yeah! And no... uh... rules! Or ref! He said ref. No rules!")
	_shot(_between(hero, hank), 4.0, {"side": 0.4})
	_walk(hank, Vector2(hero.global_position.x + 75.0, hero.depth))
	await _say("HANK", "That title shot belongs to the Hurricane, brother. And your wallet. And that sweet-ass jacket.")
	await _until_arrived(hank, 2.0)
	await _press(hank, "attack")  # A cheap shot to the jaw.
	await _wait(0.9)
	_shot(_at(hero) + Vector3(0, 0.3, 0), 3.4, {"side": -0.5})
	await _say("COLE", "...Alright. No ref. No rules. No dental plan.")
	await _say("COLE", "Who wants their ass kicked first?")
	_end_cutscene()
	_start_fight()


func _start_fight() -> void:
	phase = Phase.FIGHT
	var cast: Array[Wrestler] = [hero]
	cast.append_array(crew)
	for i in cast.size():
		var w := cast[i]
		_place(w, FIGHT_SPOTS[i], 1 if FIGHT_SPOTS[i].x < FIGHT_SPOTS[0].x or i == 0 else -1)
		w.percent = 0.0
		w.percent_changed.emit(0.0)
		w.can_act = true
	hero.brain = null  # Your controls now.
	for w in crew:
		var b := ThugBrain.new(w.get_meta("crew")["level"])
		b.match_type = "street"
		w.brain = b
	_pick_left = 0.0
	_main._started = true
	_main._show_message("FIGHT!", 0.8)
	_counter.show()
	_update_counter()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play("bell_start")
		audio.play_music("theme_boulder")


func _run_outro() -> void:
	phase = Phase.OUTRO
	_counter.hide()
	await _wait(1.2)
	# Let Cole finish whatever he's doing before the scene takes over.
	var t := 0.0
	while t < 3.0 and not (hero.state == Wrestler.State.NORMAL and hero.is_on_floor()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_begin_cutscene()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.stop_music()
	hero.brain = ScriptBrain.new()
	_shot(_at(hero) + Vector3(0, 0.3, 0), 3.8, {"side": 0.5})
	await _wait(0.8)
	await _say("COLE", "That's the Wrecking Crew? I've been hit harder by a catering table.")
	await _wait(0.5)

	var hank := crew[0]
	_shot(_at(hank) + Vector3(0, 0.2, 0), 3.6, {"side": -0.6})
	await _wait(0.9)
	_stand_up(hank)
	await _wait(0.9)
	await _say("HANK", "You still don't get it, brother.")
	await _say("HANK", "This ain't the ring, dude.")
	# He squares up a few steps away from Cole, on the roomier side.
	var side := 1.0 if hero.global_position.x < 640.0 else -1.0
	var mark := Vector2(hero.global_position.x + side * 280.0, hero.depth)
	if Vector2(hank.global_position.x, hank.depth).distance_to(mark) > 30.0:
		_walk(hank, mark)
		_shot(_between(hero, hank), 5.5)
		await _until_arrived(hank, 4.0)
		_place(hank, mark, -int(side))
	_face_each_other(hero, hank)
	await _wait(0.3)
	# He reaches into his vest...
	hank.pose_override = "jab"
	_show_gun(hank)
	_shot(_gun_point(), 2.2, {"side": 0.7 * hank.facing, "tilt": 0.18, "speed": 5.0})
	await _wait(0.7)
	await _say("HANK", "Out here, there's no three count.")
	hero.pose_override = "block"  # Hands up.
	_shot(_at(hero) + Vector3(0, 0.35, 0), 3.0, {"side": -0.6 * hank.facing, "speed": 5.0})
	await _say("COLE", "Whoa. WHOA. Hank, a GUN? That's not even legal in a hardcore match!")
	_hide_box()
	_shot(_between(hero, hank) + Vector3(0, 0.2, 0), 5.0, {"tilt": 0.2})
	await _wait(1.4)
	_gunshot(hank, hero)
	await _wait(1.2)
	_fade.color = Color(0.35, 0.0, 0.02, 0.0)  # Everything goes dark red.
	_fade_to(0.45, 2.5)
	_shot(_at(hero), 3.0, {"tilt": 0.9, "speed": 0.8})
	await _wait(1.6)
	await _say("HANK", "Title shot's mine now, brother. Whatcha gonna do?")
	_hide_box()
	if _gun:
		_gun.hide()
	hank.pose_override = ""
	_walk(hank, Vector2(1230, hank.depth))
	await _wait(1.6)
	await _say("MOUSE", "...Hank? Hank, you were my ride. HANK?!")
	_hide_box()
	await _wait(0.4)
	_fade.color = Color(0, 0, 0, _fade.color.a)
	await _fade_to(1.0, 2.0)
	_show_end_card("TO BE CONTINUED...", "Chapter 1 complete")  # (Stays dark: no going back to the fight's HUD.)


# ------------------------------------------------------------ the fight

func _physics_process(delta: float) -> void:
	if phase != Phase.FIGHT:
		return
	for w in crew:
		if w in beaten:
			continue
		var limit: float = w.get_meta("crew")["beaten"]
		var down := w.state == Wrestler.State.KNOCKDOWN and w._down_on_mat and w.percent >= limit
		if down or w.state == Wrestler.State.OUT:
			_beat(w)
	if beaten.size() == crew.size():
		_run_outro()
		return
	if hero.state == Wrestler.State.KNOCKDOWN and hero._down_on_mat and hero.percent >= HERO_BEATEN:
		hero._lose_stock()
	_pick_left -= delta
	var attackers := crew.filter(func(w: Wrestler): return not beaten.has(w) and (w.brain as ThugBrain).attacking)
	if _pick_left <= 0.0 or attackers.size() < mini(MAX_ATTACKERS, crew.size() - beaten.size()):
		_pick_attackers()


## The closest two come at Cole; the rest hang back. Swapped around every
## few seconds so everyone gets a turn.
func _pick_attackers() -> void:
	_pick_left = PICK_TIME
	var standing := crew.filter(func(w: Wrestler): return not beaten.has(w))
	var score := {}  # Closest first, with a bit of luck.
	for w in standing:
		score[w] = _dist(w, hero) + randf() * 120.0
	standing.sort_custom(func(a: Wrestler, b: Wrestler): return score[a] < score[b])
	for i in standing.size():
		var b := standing[i].brain as ThugBrain
		b.attacking = i < MAX_ATTACKERS
		b.wait_spot = Vector2(randf_range(230.0, 300.0), randf_range(-170.0, 170.0))


## Down and out: he stays lying where he fell.
func _beat(w: Wrestler) -> void:
	beaten.append(w)
	w.lose_item()
	var knocked_down := w.state == Wrestler.State.KNOCKDOWN
	var face_up := w.down_face_up if knocked_down else true
	w.state = Wrestler.State.OUT
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0
	# Knocked out against a wall (maybe in mid-air): he slides down it to the street.
	if not knocked_down or w.global_position.y > _floor_y:
		w.global_position.y = _floor_y
	var walls := STREET_WALLS.grow(-30.0)
	w.global_position.x = clampf(w.global_position.x, walls.position.x, walls.end.x)
	w.depth = clampf(w.depth, walls.position.y, walls.end.y)
	var body := Sprite3D.new()
	body.texture = w.sprite_sheet
	body.hframes = WrestlerView.Frame.size()
	body.frame = WrestlerView.Frame.LIE_UP if face_up else WrestlerView.Frame.LIE_DOWN
	body.pixel_size = 0.025 * w.sprite_scale
	body.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	body.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body.flip_h = w.facing < 0
	body.modulate = Color(0.85, 0.85, 0.85)
	body.position = Arena.to_3d(w.global_position, w.depth) + Vector3(0, 24.0 * body.pixel_size, 0)
	_main.arena.add_child(body)
	_bodies[w] = body
	_main._show_message("%s IS DOWN!" % w.tag, 0.8)
	_main.arena.camera.add_shake(0.3)
	_update_counter()


func _update_counter() -> void:
	var left := crew.size() - beaten.size()
	_counter.text = "WRECKING CREW LEFT: %d" % left


## Hank, out cold a moment ago, gets back up for the last scene.
func _stand_up(w: Wrestler) -> void:
	if _bodies.has(w):
		(_bodies[w] as Node).queue_free()
		_bodies.erase(w)
	w.percent = minf(w.percent, 60.0)  # Not dizzy: he means it.
	w.velocity = Vector2.ZERO
	w._set_lying(false)
	w.state = Wrestler.State.GETUP
	w._getup_left = 0.6
	w.brain = ScriptBrain.new()
	w.can_act = true


func _surround_path(i: int) -> Array:
	var spot: Vector2 = FIGHT_SPOTS[i]
	var hx := hero.global_position.x
	if spot.x < hx:
		var lane := -280.0 if spot.y < 0.0 else 320.0
		return [Vector2(hx + 60.0, lane), Vector2(spot.x, lane), spot]
	return [spot]




# ------------------------------------------------------------ brains

class ThugBrain extends CpuBrain:
	var attacking: bool = false
	var wait_spot := Vector2(260.0, 0.0)  ## How far from Cole to hang about (x, depth).

	func think(me: Wrestler, delta: float) -> void:
		if attacking or me.opponent == null or me.state != Wrestler.State.NORMAL or not me.is_on_floor():
			super.think(me, delta)
			return
		_advance_buttons()
		if not me.can_act:
			return
		var foe := me.opponent
		var side := signf(me.global_position.x - foe.global_position.x)
		if side == 0.0:
			side = 1.0
		var to := Vector2(foe.global_position.x + side * wait_spot.x, clampf(foe.depth + wait_spot.y, me.walls.position.y + 40.0, me.walls.end.y - 40.0))
		to.x = clampf(to.x, me.walls.position.x + 40.0, me.walls.end.x - 40.0)
		var dx := to.x - me.global_position.x
		var dz := to.y - me.depth
		# Walk there, but don't turn your back on him: step backwards.
		if absf(dx) > 30.0:
			_hold("right" if dx > 0.0 else "left", 2)
		if absf(dz) > 30.0:
			_hold("down" if dz > 0.0 else "up", 2)
