class_name StoryMode
extends Node
## Story mode. Chapter 1, "Ambushed": Cole, a babyface on the rise, leaves
## the arena after a big win and the Wrecking Crew (six heels from the
## locker room) jump him in the street. You fight all six. Then their leader,
## Razor, gets back up with a gun.
##
## main.gd sets up the match as usual (match type "street", seven wrestlers)
## and hands it to this node, which:
##  - dresses the cast (street-clothes sprites from tools/gen_story.py),
##  - plays the cut-scenes in the engine: the same sprites walking about
##    (driven by a ScriptBrain, so they animate like in a match), camera
##    shots, letterbox bars and dialogue boxes. Esc / Start skips a scene,
##    Enter / A / Strike moves the dialogue on,
##  - runs the gang during the fight: only two thugs come at you at once,
##    the rest circle and wait their turn (ThugBrain),
##  - counts a thug as beaten when he's knocked down at high damage (or
##    knocked out into a wall), and leaves him lying in the street.
## Everything stays in character: wrestling is real in here.

## The street: x from the brick wall to the fence, y is depth from the curb
## (the parked car) to the front.
const STREET_WALLS := Rect2(40.0, -300.0, 1200.0, 640.0)
const HERO := {"tag": "COLE", "sheet": "res://art/story_hero.png", "power": 1.1, "stocks": 3}
## The Wrecking Crew. `beaten`: % at which a knockdown keeps them down.
const CREW := [
	{"tag": "RAZOR", "sheet": "res://art/thug_razor.png", "level": "normal", "power": 0.7, "weight": 1.0, "beaten": 55.0},
	{"tag": "TANK", "sheet": "res://art/thug_tank.png", "level": "normal", "power": 0.75, "weight": 1.3, "beaten": 65.0, "scale": 1.08},
	{"tag": "SPIDER", "sheet": "res://art/thug_spider.png", "level": "easy", "power": 0.55, "weight": 0.9, "beaten": 40.0},
	{"tag": "MOUSE", "sheet": "res://art/thug_mouse.png", "level": "easy", "power": 0.5, "weight": 0.8, "beaten": 35.0, "scale": 0.94},
	{"tag": "DEUCE", "sheet": "res://art/thug_deuce.png", "level": "easy", "power": 0.55, "weight": 0.95, "beaten": 40.0},
	{"tag": "KNUCKLES", "sheet": "res://art/thug_knuckles.png", "level": "normal", "power": 0.6, "weight": 1.0, "beaten": 45.0},
]
## Where everyone stands when the fight starts: Cole, then the Crew around him.
const FIGHT_SPOTS := [Vector2(600, 30), Vector2(800, -60), Vector2(820, 160), Vector2(400, -120),
		Vector2(380, 150), Vector2(720, 280), Vector2(470, 300)]
const MAX_ATTACKERS := 2       ## Thugs allowed to go at you at once.
const PICK_TIME := 2.5         ## Seconds between swapping who's attacking.
const TYPE_SPEED := 45.0       ## Letters per second in the dialogue box.
const PISTOL_PIXEL := 0.018
## No referee, so no pins: Cole loses a stock when he's knocked down at this
## much damage (he gets back up fresh, like after a KO). Out of stocks: the
## Crew got him.
const HERO_BEATEN := 150.0

enum Phase { INTRO, FIGHT, OUTRO, LOST, DONE }

var phase: Phase = Phase.INTRO
var hero: Wrestler
var crew: Array[Wrestler] = []
var beaten: Array[Wrestler] = []
var _main: Node
var _floor_y: float = 620.0
var _in_cutscene: bool = false
var _skipping: bool = false
var _advance: bool = false
var _pick_left: float = 0.0
var _bodies := {}              ## Beaten thug -> the Sprite3D of him lying there.
var _follow: Wrestler = null   ## The camera keeps this one in the middle of the shot.
var _follow_shot: Dictionary = {}
var _gun: Sprite3D

# The overlay: letterbox bars, the dialogue box, title cards, fades.
var _ui: CanvasLayer
var _bars: Array[ColorRect] = []
var _box: PanelContainer
var _speaker: Label
var _line: Label
var _more: Label
var _hint: Label
var _fade: ColorRect
var _title: Label
var _subtitle: Label
var _counter: Label


# ------------------------------------------------------------ set up (main.gd)

## One entry per wrestler, like main.gd's own lineup: Cole on Player 1's
## controls, then the six heels.
func lineup() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": "", "team": 0}]
	for i in CREW.size():
		list.append({"slot": i + 1, "level": CREW[i]["level"], "character": "", "team": 1})
	return list


## Called once main.gd has made the wrestlers, before their 3D views exist.
func setup(main: Node) -> void:
	_main = main
	_floor_y = main.get_node("Gameplay/Floor").global_position.y
	hero = main.wrestlers[0]
	_dress(hero, HERO)
	hero.stocks = HERO["stocks"]
	hero.body_color = Color(1.0, 0.45, 0.4)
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
		w.pins_allowed = false  # No referee out here.
		w.wall_name = "WALL"
		w.brain = ScriptBrain.new()
	hero.eliminated.connect(_on_hero_beaten)
	# Only Cole's damage and meter on the HUD; the Crew get a head count.
	for i in range(1, main._panels.size()):
		for key in ["name", "percent", "stocks"]:
			(main._panels[i][key] as Label).hide()
		main._meters[i].hide()
	(main._panels[0]["name"] as Label).text = HERO["tag"]


func _dress(w: Wrestler, look: Dictionary) -> void:
	w.tag = look["tag"]
	w.sprite_sheet = load(look["sheet"])
	w.power = look["power"]


## The street's solid things (main.gd asks for these instead of the
## announce tables): a dumpster to dive off, two crates to slam people
## through, and trash cans and a pipe lying about.
func build_street(floor_y: float) -> void:
	_main._add_prop("dumpster", Vector2(250.0, floor_y - 110.0), Vector2(150.0, 110.0), -235.0, 90.0, false)
	_main._add_prop("crate", Vector2(1000.0, floor_y - 80.0), Vector2(80.0, 80.0), -255.0, 80.0, true)
	_main._add_prop("crate", Vector2(1085.0, floor_y - 80.0), Vector2(80.0, 80.0), -250.0, 80.0, true)
	var items := [[Item.Kind.TRASH_CAN, 430.0, -230.0], [Item.Kind.TRASH_CAN, 160.0, 200.0], [Item.Kind.PIPE, 900.0, 120.0]]
	for it in items:
		_main.spawn_item(it[0], Vector2(it[1], floor_y - 5.0), it[2])


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Esc: pause, move list     Take out all six. Knock them down hard and they stay down."


func _ready() -> void:
	_build_ui()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.crowd_stop()  # No crowd out here.
	_main.arena.camera.min_distance = 5.0
	var gs := get_node_or_null("/root/GameSettings")
	if gs and gs.story_retry:
		_start_fight()
	else:
		_run_intro()


# ------------------------------------------------------------ chapter 1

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
	await _say("COLE", "Main event's done. Title shot next week...")
	await _say("COLE", "Just gotta make it to the car.")
	await _until_arrived(hero, 4.0)
	await _say("???", "Hey! Mister Main Event!")

	var razor := crew[0]
	_follow = null
	_shot(_at(razor) + Vector3(-0.6, 0.5, 0), 4.6, {"side": -0.8})
	await _wait(0.6)
	_walk(razor, Vector2(730, -60))
	await _say("RAZOR", "Big win tonight, Cole. The fans love you.")
	await _say("RAZOR", "Shame there's no cameras back here.")
	# The rest of the Crew come out of the shadows and surround him.
	_shot(Vector3(0.0, 0.2, 0.0) + Arena.to_3d(Vector2(640, _floor_y)) * Vector3(1, 1, 0), 7.6)
	for i in range(1, crew.size()):
		_walk_path(crew[i], _surround_path(i))
	await _say("COLE", "Razor. The Wrecking Crew. Six on one?")
	await _say("COLE", "Figures. It's the only way you guys ever win.")
	await _say("TANK", "No referee out here, pretty boy.")
	_shot(_between(hero, razor), 4.0, {"side": 0.4})
	_walk(razor, Vector2(hero.global_position.x + 75.0, hero.depth))
	await _say("RAZOR", "That title shot belongs to me. Your wallet, too.")
	await _until_arrived(razor, 2.0)
	await _press(razor, "attack")  # A cheap shot to the jaw.
	await _wait(0.9)
	_shot(_at(hero) + Vector3(0, 0.3, 0), 3.4, {"side": -0.5})
	await _say("COLE", "...Alright. No ref. No rules.")
	await _say("COLE", "Who's first?")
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
	await _say("COLE", "That's the Wrecking Crew? Tell your boss to book me somebody tougher.")
	await _wait(0.5)

	var razor := crew[0]
	_shot(_at(razor) + Vector3(0, 0.2, 0), 3.6, {"side": -0.6})
	await _wait(0.9)
	_stand_up(razor)
	await _wait(0.9)
	await _say("RAZOR", "You still don't get it, Cole.")
	await _say("RAZOR", "This ain't the ring.")
	# He squares up a few steps away from Cole, on the roomier side.
	var side := 1.0 if hero.global_position.x < 640.0 else -1.0
	var mark := Vector2(hero.global_position.x + side * 280.0, hero.depth)
	if Vector2(razor.global_position.x, razor.depth).distance_to(mark) > 30.0:
		_walk(razor, mark)
		_shot(_between(hero, razor), 5.5)
		await _until_arrived(razor, 4.0)
		_place(razor, mark, -int(side))
	_face_each_other(hero, razor)
	await _wait(0.3)
	# He reaches into his jacket...
	razor.pose_override = "jab"
	_show_gun(razor)
	_shot(_gun_point(), 2.2, {"side": 0.7 * razor.facing, "tilt": 0.18, "speed": 5.0})
	await _wait(0.7)
	await _say("RAZOR", "Out here, there's no three count.")
	hero.pose_override = "block"  # Hands up.
	_shot(_at(hero) + Vector3(0, 0.35, 0), 3.0, {"side": -0.6 * razor.facing, "speed": 5.0})
	await _say("COLE", "Whoa. Whoa. Razor... put it down. This isn't you.")
	_hide_box()
	_shot(_between(hero, razor) + Vector3(0, 0.2, 0), 5.0, {"tilt": 0.2})
	await _wait(1.4)
	_gunshot(razor)
	await _wait(1.2)
	_fade.color = Color(0.35, 0.0, 0.02, 0.0)  # Everything goes dark red.
	_fade_to(0.45, 2.5)
	_shot(_at(hero), 3.0, {"tilt": 0.9, "speed": 0.8})
	await _wait(1.6)
	await _say("RAZOR", "Title shot's mine now.")
	_hide_box()
	if _gun:
		_gun.hide()
	razor.pose_override = ""
	_walk(razor, Vector2(1230, razor.depth))
	await _wait(2.0)
	_fade.color = Color(0, 0, 0, _fade.color.a)
	await _fade_to(1.0, 2.0)
	_show_end_card()  # (Stays dark: no going back to the fight's HUD.)


func _show_end_card() -> void:
	phase = Phase.DONE
	_in_cutscene = false
	_skipping = false
	_main.get_node("HUD").visible = false
	_hide_box()
	for bar in _bars:
		bar.size.y = 0.0
	_fade.color = Color(0, 0, 0, 1)
	_hint.hide()
	_title.text = "TO BE CONTINUED..."
	_subtitle.text = "Chapter 1 complete\n\nEnter / A: back to the menu"
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_title.show()
	_subtitle.show()
	var tween := create_tween()
	tween.tween_property(_title, "modulate:a", 1.0, 1.2)
	tween.tween_property(_subtitle, "modulate:a", 1.0, 0.8)
	var gs := get_node_or_null("/root/GameSettings")
	if gs:
		gs.story_retry = false
		gs.story_chapter = 2  # (Nothing there yet.)


## Cole ran out of stocks: the Crew got him. Try the fight again.
func _on_hero_beaten() -> void:
	if phase != Phase.FIGHT:
		return
	phase = Phase.LOST
	_main.pause_menu.set_process_input(false)
	_counter.hide()
	for w in crew:
		w.can_act = false
	_fade.color = Color(0, 0, 0, 0)
	await _fade_to(0.75, 1.0)
	_title.text = "THE CREW GOT YOU"
	_subtitle.text = "Enter / A: try again        Esc / Start: back to the menu"
	_title.modulate.a = 1.0
	_subtitle.modulate.a = 1.0
	_title.show()
	_subtitle.show()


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


## Razor, out cold a moment ago, gets back up for the last scene.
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


# ------------------------------------------------------------ the gun

func _show_gun(w: Wrestler) -> void:
	var view := _view_of(w)
	if view == null:
		return
	if _gun == null:
		_gun = Sprite3D.new()
		_gun.texture = load("res://art/story_pistol.png")
		_gun.pixel_size = PISTOL_PIXEL
		_gun.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_gun.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		view.sprite.add_child(_gun)
	# The jab frame's fist is 18 px in front of the sprite's middle, 6 up.
	var px := view.sprite.pixel_size
	_gun.position = Vector3(w.facing * (18.0 * px + 4.0 * PISTOL_PIXEL), 6.0 * px + 1.0 * PISTOL_PIXEL, 0.01)
	_gun.flip_h = w.facing < 0
	_gun.show()


func _gun_point() -> Vector3:
	return _gun.global_position if _gun else Vector3.ZERO


func _gunshot(w: Wrestler) -> void:
	if _skipping:
		return
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play("gunshot")
	_main.arena.camera.add_shake(1.0)
	# The muzzle flash: a burst of light at the end of the barrel...
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.4)
	flash.light_energy = 8.0
	flash.omni_range = 5.0
	var muzzle := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.5)
	ball.material = m
	muzzle.mesh = ball
	_main.arena.add_child(flash)
	_main.arena.add_child(muzzle)
	var tip := _gun_point() + Vector3(w.facing * 9.0 * PISTOL_PIXEL, 0.03, 0.0)
	flash.global_position = tip
	muzzle.global_position = tip
	get_tree().create_timer(0.07).timeout.connect(func():
		flash.queue_free()
		muzzle.queue_free())
	# ...and the whole screen goes white for a frame or two.
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.85)
	white.size = Vector2(1280, 720)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(white)
	create_tween().tween_property(white, "color:a", 0.0, 0.25).finished.connect(white.queue_free)
	# Cole goes down and doesn't get up.
	hero.pose_override = ""
	hero.can_act = false
	hero.facing = -w.facing
	hero._knock_down(true, Vector2(w.facing * 90.0, -200.0))
	hero._down_left = 9999.0


# ------------------------------------------------------------ cut-scene tools
# Every one of these does nothing (or jumps straight to the end) once the
# player skips, so a skipped scene runs to its last line in a single frame.

func _begin_cutscene() -> void:
	_in_cutscene = true
	_skipping = false
	_main.pause_menu.set_process_input(false)
	_main.get_node("HUD").visible = false
	_set_tags_visible(false)
	_hint.show()
	for bar in _bars:
		create_tween().tween_property(bar, "size:y", 84.0, 0.4)
	create_tween().tween_property(_bars[1], "position:y", 720.0 - 84.0, 0.4).from(720.0)


func _end_cutscene() -> void:
	_in_cutscene = false
	_skipping = false
	_follow = null
	_main.arena.camera.shot = {}
	_hide_box()
	_hint.hide()
	_title.hide()
	_subtitle.hide()
	_main.pause_menu.set_process_input(true)
	_main.get_node("HUD").visible = true
	_set_tags_visible(true)
	var tween := create_tween().set_parallel()
	tween.tween_property(_bars[0], "size:y", 0.0, 0.35)
	tween.tween_property(_bars[1], "position:y", 720.0, 0.35)
	tween.tween_property(_fade, "color:a", 0.0, 0.3)


func _input(event: InputEvent) -> void:
	if phase == Phase.DONE or phase == Phase.LOST:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack"):
			get_viewport().set_input_as_handled()
			if phase == Phase.DONE:
				_back_to_menu()
			else:
				_retry()
		elif phase == Phase.LOST and (event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel")):
			get_viewport().set_input_as_handled()
			_back_to_menu()
		return
	if not _in_cutscene:
		return
	if event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		skip()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack") or event.is_action_pressed("p1_jump"):
		get_viewport().set_input_as_handled()
		_advance = true


## Skip the rest of this cut-scene.
func skip() -> void:
	if _in_cutscene:
		_skipping = true


func _retry() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs:
		gs.story_retry = true
	get_tree().reload_current_scene()


func _back_to_menu() -> void:
	get_tree().change_scene_to_file(_main.menu_scene)


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skipping and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()


## A line of dialogue. Types itself out; Enter / A finishes the line, or
## moves on once it's all there. It moves on by itself after a while too.
func _say(who: String, text: String) -> void:
	if _skipping:
		return
	_box.show()
	_speaker.text = who
	_speaker.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45) if who == HERO["tag"] else Color(0.75, 0.8, 1.0))
	_line.text = text
	_line.visible_ratio = 0.0
	_more.hide()
	_advance = false
	var type_time := text.length() / TYPE_SPEED
	var t := 0.0
	while not _skipping and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		if _line.visible_ratio < 1.0:
			_line.visible_ratio = minf(t / type_time, 1.0)
			if _advance:
				_advance = false
				_line.visible_ratio = 1.0
				t = type_time
			if _line.visible_ratio >= 1.0:
				_more.show()
		elif _advance or t > type_time + 1.3 + text.length() * 0.03:
			break
	_advance = false


func _hide_box() -> void:
	_box.hide()


func _title_card(title: String, subtitle: String) -> void:
	if _skipping:
		return
	_title.text = title
	_subtitle.text = subtitle
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_title.show()
	_subtitle.show()
	create_tween().tween_property(_title, "modulate:a", 1.0, 0.6)
	create_tween().tween_property(_subtitle, "modulate:a", 1.0, 0.6).set_delay(0.5)
	await _wait(2.6)
	var tween := create_tween().set_parallel()
	tween.tween_property(_title, "modulate:a", 0.0, 0.5)
	tween.tween_property(_subtitle, "modulate:a", 0.0, 0.5)
	await _wait(0.5)
	_title.hide()
	_subtitle.hide()


func _fade_to(alpha: float, seconds: float) -> void:
	if _skipping:
		_fade.color.a = alpha
		return
	create_tween().tween_property(_fade, "color:a", alpha, seconds)
	await _wait(seconds)


func _shot(focus: Vector3, distance: float, extra := {}) -> void:
	_follow = null
	# Aim a little low, so whoever's in shot sits above the dialogue box.
	var s := {"focus": focus + Vector3(0, -0.35, 0), "distance": distance, "speed": 2.2}
	s.merge(extra, true)
	_main.arena.camera.shot = s


## Keep the camera on Cole as he walks.
func _follow_hero_shot(distance: float) -> void:
	_follow = hero
	_follow_shot = {"focus": _at(hero) + Vector3(0, 0.3, 0), "distance": distance, "tilt": 0.3, "cut": true, "speed": 3.0}
	_main.arena.camera.shot = _follow_shot


func _process(_delta: float) -> void:
	if _follow and _in_cutscene:
		_follow_shot["focus"] = _at(_follow) + Vector3(0, 0.3, 0)
		_main.arena.camera.shot = _follow_shot


## Walk `w` toward `to` (x, depth). Doesn't wait: see _until_arrived().
func _walk(w: Wrestler, to: Vector2) -> void:
	if _skipping:
		return
	var b := w.brain as ScriptBrain
	if b:
		b.goal = to


func _walk_path(w: Wrestler, points: Array) -> void:
	for p in points:
		_walk(w, p)
		await _until_arrived(w, 4.0)


func _until_arrived(w: Wrestler, timeout: float) -> void:
	var b := w.brain as ScriptBrain
	var t := 0.0
	while b and b.goal != null and t < timeout and not _skipping and is_inside_tree():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if b:
		b.goal = null


func _press(w: Wrestler, action: String) -> void:
	if _skipping:
		return
	var b := w.brain as ScriptBrain
	if b:
		b.press(action)
	await _wait(0.1)


## Two thugs go round the back of Cole, two round the front, so he ends up
## surrounded (they'd walk straight through him otherwise).
func _surround_path(i: int) -> Array:
	var spot: Vector2 = FIGHT_SPOTS[i]
	var hx := hero.global_position.x
	if spot.x < hx:
		var lane := -280.0 if spot.y < 0.0 else 320.0
		return [Vector2(hx + 60.0, lane), Vector2(spot.x, lane), spot]
	return [spot]


func _place(w: Wrestler, at: Vector2, facing: int) -> void:
	w.global_position = Vector2(at.x, _floor_y)
	w.depth = at.y
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0
	w.facing = facing
	w.pose_override = ""
	if w.state != Wrestler.State.OUT:
		w.state = Wrestler.State.NORMAL
		w._set_lying(false)
	if w.brain is ScriptBrain:
		(w.brain as ScriptBrain).goal = null


func _face_each_other(a: Wrestler, b: Wrestler) -> void:
	a.facing = 1 if b.global_position.x > a.global_position.x else -1
	b.facing = -a.facing


func _at(w: Wrestler) -> Vector3:
	return Arena.to_3d(w.global_position, w.depth)


func _between(a: Wrestler, b: Wrestler) -> Vector3:
	return (_at(a) + _at(b)) / 2.0 + Vector3(0, 0.4, 0)


func _dist(a: Wrestler, b: Wrestler) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.depth - b.depth).length()


func _view_of(w: Wrestler) -> WrestlerView:
	for c in _main.arena.get_children():
		if c is WrestlerView and (c as WrestlerView).wrestler == w:
			return c
	return null


func _set_tags_visible(on: bool) -> void:
	for c in _main.arena.get_children():
		if c is WrestlerView:
			(c as WrestlerView).tag.visible = on


# ------------------------------------------------------------ the overlay

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = Vector2(1280, 720)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(1280, 0)
		bar.position = Vector2(0, 0 if i == 0 else 720)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(bar)
		_bars.append(bar)

	_box = PanelContainer.new()
	_box.position = Vector2(190, 548)
	_box.custom_minimum_size = Vector2(900, 118)
	_box.size = Vector2(900, 118)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.06, 0.88)
	style.border_color = Color(0.85, 0.75, 0.45)
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	_box.add_child(column)
	_speaker = _label("", 22, HORIZONTAL_ALIGNMENT_LEFT)
	column.add_child(_speaker)
	_line = _label("", 26, HORIZONTAL_ALIGNMENT_LEFT)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(850, 0)
	column.add_child(_line)
	_more = _label("▼", 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_more.modulate = Color(0.85, 0.75, 0.45)
	column.add_child(_more)
	_box.hide()
	_ui.add_child(_box)

	_hint = _label("Enter / A: next      Esc / Start: skip", 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.position = Vector2(780, 30)
	_hint.size = Vector2(480, 30)
	_hint.modulate = Color(1, 1, 1, 0.55)
	_hint.hide()
	_ui.add_child(_hint)

	_title = _label("", 64, HORIZONTAL_ALIGNMENT_CENTER)
	_title.position = Vector2(0, 260)
	_title.size = Vector2(1280, 90)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_title.hide()
	_ui.add_child(_title)
	_subtitle = _label("", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_subtitle.position = Vector2(0, 350)
	_subtitle.size = Vector2(1280, 140)
	_subtitle.hide()
	_ui.add_child(_subtitle)

	_counter = _label("", 22, HORIZONTAL_ALIGNMENT_RIGHT)
	_counter.position = Vector2(780, 44)
	_counter.size = Vector2(470, 30)
	_counter.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	_counter.hide()
	_main.get_node("HUD").add_child(_counter)


func _label(text: String, font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ------------------------------------------------------------ brains

## Drives a wrestler in a cut-scene: walks to `goal` (x, depth) and presses
## what the scene tells it to.
class ScriptBrain extends CpuBrain:
	const ARRIVED := 14.0
	var goal = null  ## Vector2 (x, depth), or null to stand still.

	func _init() -> void:
		super("normal")

	func think(me: Wrestler, _delta: float) -> void:
		_advance_buttons()
		if goal == null or me.state != Wrestler.State.NORMAL:
			return
		var dx: float = goal.x - me.global_position.x
		var dz: float = goal.y - me.depth
		if absf(dx) < ARRIVED and absf(dz) < ARRIVED:
			goal = null
			return
		if absf(dx) >= ARRIVED:
			_hold("right" if dx > 0.0 else "left", 2)
		if absf(dz) >= ARRIVED:
			_hold("down" if dz > 0.0 else "up", 2)

	func press(action: String) -> void:
		_plan(1, action, 3)  # Next frame, so it counts as a fresh press.


## A member of the Crew in the street fight. When it isn't his turn to
## attack, he circles a few steps off and waits.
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
