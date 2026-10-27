class_name StoryChapter2
extends StoryMode
## Chapter 2, "Hardcore Gun Match": Cole wakes up in hospital a week after
## the ambush, just in time to watch Hurricane Hank win the title Cole was
## meant to get, on TV. The boss, Mr. McMann, drops by to say he's got no
## time for losers. Cole cuts a promo challenging Hank to a Hardcore Gun
## Match, and you play it:
##  - one pistol drops into the middle of the ring, empty,
##  - pick it up (grab), then hold grab, standing still, to load it
##    (Item.GUN_LOAD_TIME; get hit and you drop it, half-loaded doesn't count),
##  - strike fires it. Hit Hank and you win; miss and you have to load again.
##    Hank's trying to do the same to you (GunBrain).
## Then Cole stuffs him in a coffin at ringside.

const RING_Y := 470.0          ## The mat, in 2D.
const FLOOR_Y := 620.0         ## Ringside.
const COFFIN_AT := Vector3(3.8, -1.5, 4.3)  ## In front of the ring, on the floor, next to the announce table.
const RING_SHEET := "res://art/story_hero_ring.png"
const AIM_DEPTH := 70.0        ## A shot hits if you're lined up this close in depth...
const AIM_RANGE := 1100.0      ## ...and they're no further away than this.

var hank: Wrestler
var gun: Item
var coffin: Node3D
var _hospital: Dictionary
var _beat_time: float = 0.0
var _bpm: float = 72.0
var _mic: Sprite3D


func match_type() -> String:
	return "standard"


## It's hardcore: chairs and tables drop in too.
func items_drop() -> bool:
	return true


func lineup() -> Array[Dictionary]:
	return [{"slot": 0, "level": "", "character": "", "team": 0},
			{"slot": 1, "level": "normal", "character": "hank", "team": 1}]


func setup(main: Node) -> void:
	super(main)
	hero.sprite_sheet = load(RING_SHEET)
	hank = main.wrestlers[1]
	hank.tag = "HANK"
	(main._panels[1]["name"] as Label).text = "HANK"
	_floor_y = RING_Y


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Pick up the pistol (grab), HOLD grab to load it, strike to fire."


func _begin() -> void:
	_hospital = StorySets.hospital(_main.arena)
	coffin = StorySets.coffin(_main.arena, COFFIN_AT)
	coffin.hide()
	var gs := get_node_or_null("/root/GameSettings")
	if gs and gs.story_retry:
		_crowd(true)
		_start_fight()
	else:
		_run_intro()


func _on_hero_beaten() -> void:
	if phase == Phase.FIGHT:
		_show_lost("YOU'RE FIRED!")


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


## The 3D spot on the mat for a 2D ring position.
func _mat(x: float, depth: float) -> Vector3:
	return Arena.to_3d(Vector2(x, RING_Y), depth)


# ------------------------------------------------------------ the opening

func _run_intro() -> void:
	_begin_cutscene()
	_crowd(false)
	_fade.color.a = 1.0
	_bench(hero)
	_bench(hank)
	for w in _main.wrestlers:
		w.can_act = true
	var room: Vector3 = _hospital["root"].position
	var bed := _puppet(HERO["sheet"], _hospital["bed_top"], 1, "lie_up")
	_shot(room + Vector3(-0.6, 1.7, -0.6), 4.2, {"cut": true, "tilt": 0.25})
	await _title_card("CHAPTER 2", "HARDCORE GUN MATCH")
	await _title_card("ONE WEEK LATER", "St. Mercy's General Hospital")
	await _fade_to(0.0, 1.5)
	await _wait(0.8)
	await _say("COLE", "Ugh... where am I? Is this heaven?")
	await _say("COLE", "...Why does heaven smell like soup?")
	await _say("ON TV", "...and we are LIVE from Sunday Night Slamfest!")
	bed.pose("getup")  # Sits up.
	_shot(room + Vector3(0.6, 2.0, -1.2), 4.8, {"side": -0.6, "tilt": 0.2})
	await _say("COLE", "Wait. Sunday Night Slamfest? That's tonight?! That's MY title match!")
	_shot(room + Vector3(2.3, 3.15, -1.95), 1.6, {"tilt": 0.05, "speed": 3.0})
	await _wait(1.2)

	# --- On TV: Hank wins the title Cole was meant to get.
	await _fade_to(1.0, 0.3)
	_crowd(true)
	var duke := _puppet(Roster.WRESTLERS["duke"]["sheets"][0], _mat(560, 20), 1, "lie_up")
	var ref := _puppet(REF_SHEET, _mat(470, -110), 1, "idle")
	_unbench(hank, Vector2(700, 20), -1)
	hank.pose_override = "taunt"  # Cupping the ear.
	_tv_on("TITLE MATCH: HURRICANE HANK vs. DAZZLIN' DUKE")
	_shot(_mat(640, 0) + Vector3(0, 0.9, 0), 4.6, {"cut": true, "side": 0.3})
	await _fade_to(0.0, 0.3)
	_pop()
	await _say("ANNOUNCER", "Hurricane Hank, stepping in for the injured Cole Carter! Who, folks, was shot. In an alley. By Hurricane Hank. Allegedly.")
	await _say("CO-HOST", "Allegedly! Our lawyers are watching, Jim!")
	await _say("ANNOUNCER", "Hank's cupping the ear! He's feeding off the crowd!")
	await _say("CO-HOST", "Or he can't hear. The man is sixty-one years old.")
	_hide_box()
	hank.pose_override = ""
	await _press(hank, "jump")
	await _wait(0.25)
	hank.pose_override = "leg_drop"
	var t := 0.0
	while not hank.is_on_floor() and t < 2.0 and not _skipping:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_place(hank, Vector2(600, 30), -1)
	hank.pose_override = "leg_drop"
	_main.arena.camera.add_shake(0.7)
	_sound("slam_1")
	duke.pose("hurt")
	await _wait(0.15)
	duke.pose("lie_up")
	_pop()
	await _say("CO-HOST", "THE LEG DROP! Duke's whole career just flashed before his eyes, and it was mostly sunglasses!")
	hank.pose_override = "lie_down"  # The cover.
	ref.position = _mat(500, 60)
	ref.pose("lie_down")
	_shot(_mat(560, 30) + Vector3(0, 0.5, 0), 3.6, {"side": -0.4})
	_hide_box()
	for n in ["ONE!", "TWO!", "THREE!"]:
		await _wait(0.75)
		_main._show_message(n, 0.6)
		_sound("mat_slap_1")
	await _wait(0.4)
	_sound("bell_end")
	_pop()
	_tv_on("NEW CHAMPION: HURRICANE HANK")
	ref.pose("idle")
	ref.position = _mat(470, -110)
	hank.pose_override = ""
	_place(hank, Vector2(720, 30), -1)
	_hold_up_belt(hank)
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music("theme_hank")
	_shot(_at(hank) + Vector3(0, 1.6, 0), 4.8, {"side": 0.5, "tilt": 0.12})
	await _say("ANNOUNCER", "ONE! TWO! THREE! HURRICANE HANK IS YOUR NEW CHAMPION!")
	await _say("HANK", "Whatcha gonna do, Cole Carter, brother, when the new champ runs wild on your HOSPITAL BILL?!")
	await _say("HANK", "Get well soon, dude! ...Actually, don't.")

	# --- Back in the hospital, the boss walks in.
	await _fade_to(1.0, 0.3)
	_tv_off()
	_crowd(false)
	if audio:
		audio.stop_music()
	_drop_belt()
	hank.pose_override = ""
	_bench(hank)
	duke.hide()
	ref.hide()
	_shot(room + Vector3(-0.6, 1.7, -0.6), 3.8, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _fade_to(0.0, 0.3)
	_bpm = 165.0  # He's not taking it well.
	await _say("COLE", "That son of a bitch. That's MY belt! He SHOT me, and they gave him MY title shot?!")
	var boss := _puppet(BOSS_SHEET, _hospital["door"], -1)
	_shot(room + Vector3(0.0, 1.55, -0.7), 4.3, {"tilt": 0.15, "side": 0.4})
	await _walk_puppet(boss, room + Vector3(0.5, 0.0, -0.4), 2.6)  # Power-walking.
	boss.facing = -1
	await _say("MCMANN", "Carter! You look like shit.")
	await _say("COLE", "Mr. McMann! Sir, I got SHOT.")
	await _say("MCMANN", "And Hank got a nine-point-four rating. You know what you got? A chalk outline and a bill for the alley.")
	await _say("MCMANN", "I don't have time for losers, Carter. I've got a company to run and a hip to replace.")
	await _say("MCMANN", "So here's the deal. You lose ONE more time, and you're FIRED.")
	await _say("COLE", "Fired like... from a gun?")
	await _say("MCMANN", "Fired like your CAREER, dumbass! ...Although after last week, I see why you asked.")
	await _say("MCMANN", "Now get your ass out of that bed. That bed costs me eleven hundred dollars a night.")
	_hide_box()
	_walk_puppet(boss, _hospital["door"] + Vector3(1.6, 0, 0), 2.6)
	await _wait(1.5)
	await _fade_to(1.0, 0.8)
	boss.hide()
	bed.hide()
	_bpm = 72.0

	# --- Cole, back on his feet, calls Hank out.
	_crowd(true)
	_unbench(hero, Vector2(600, 40), 1)
	_show_mic(hero)
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.4, {"cut": true, "side": 0.5, "tilt": 0.2})
	await _wait(0.3)
	_pop()
	await _fade_to(0.0, 0.8)
	await _say("COLE", "HANK! You cheap-shotted me, then you SHOT me in an alley, you mustached piece of shit!")
	await _say("COLE", "And while I was in a coma, drinking soup through a straw, you stole my title!")
	await _say("COLE", "You like guns so much? Fine. This Sunday. You and me. A HARDCORE. GUN. MATCH!")
	_pop()
	await _say("COLE", "One pistol in the middle of the ring. Empty. First man to load it and pull the trigger wins.")
	if audio:
		audio.play_music("theme_hank")
	_unbench(hank, Vector2(1150, 160), -1, FLOOR_Y)
	_show_mic(hank)
	_hold_up_belt(hank)
	_shot(_between(hero, hank) + Vector3(0, 0.3, 0), 6.8, {"side": 0.4})
	await _wait(1.2)
	await _say("HANK", "Whatcha gonna do, brother, when the Hurricane and his twenty-four-inch pythons LOAD UP ON YOU?!")
	await _say("COLE", "...Those are just your arms, Hank. Nobody's scared of your arms.")
	await _say("HANK", "You're on, dude! Say your prayers, take your vitamins, and buy a bulletproof vest, brother!")
	_hide_box()
	if audio:
		audio.stop_music()
	_drop_belt()
	hank.pose_override = ""
	if _mic:
		_mic.hide()
	await _fade_to(1.0, 0.6)
	await _title_card("HARDCORE GUN MATCH", "Grab the pistol. HOLD grab to load it. Strike to fire.")
	_end_cutscene()
	_start_fight()


func _show_mic(w: Wrestler) -> void:
	if _mic == null:
		_mic = Sprite3D.new()
		_mic.texture = load("res://art/story_mic.png")
		_mic.pixel_size = 0.018
		_mic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_mic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_main.arena.add_child(_mic)
	_mic.set_meta("holder", w)
	_mic.show()


func _process(delta: float) -> void:
	super(delta)
	if _mic and _mic.visible and _mic.has_meta("holder"):
		var w: Wrestler = _mic.get_meta("holder")
		_mic.global_position = _at(w) + Vector3(w.facing * 0.16, 0.82 * w.sprite_scale, 0.06)
	# The heart monitor's beat.
	if _hospital.has("monitor"):
		_beat_time += delta * _bpm / 60.0
		var on := fposmod(_beat_time, 1.0) < 0.25
		(_hospital["monitor"] as Label3D).text = ("♥ " if on else "   ") + str(int(_bpm))


# ------------------------------------------------------------ the match

func _start_fight() -> void:
	phase = Phase.FIGHT
	_unbench(hero, Vector2(460, 0), 1)
	_unbench(hank, Vector2(820, 0), -1)
	for w in [hero, hank]:
		w.percent = 0.0
		w.percent_changed.emit(0.0)
		w.can_act = true
		w.pose_override = ""
	hero.brain = null
	var b := GunBrain.new("normal")
	b.match_type = "standard"
	hank.brain = b
	gun = _main.spawn_item(Item.Kind.GUN, Vector2(640.0, RING_Y - 260.0), 0.0)
	b.gun = gun
	for w in [hero, hank]:
		if not w.gun_fired.is_connected(_on_fired):
			w.gun_fired.connect(_on_fired.bind(w))
			w.gun_loaded.connect(func(): _main._show_message("%s: LOCKED AND LOADED!" % w.tag, 0.9))
	_main._started = true
	_main._show_message("FIGHT!", 0.8)
	_counter.show()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play("bell_start")
		audio.play_music("theme_boulder")


func _physics_process(_delta: float) -> void:
	if phase != Phase.FIGHT or gun == null or not is_instance_valid(gun):
		return
	var who := gun.holder
	if who == null:
		_counter.text = "THE PISTOL IS LOOSE!" if gun.load_ratio() == 0.0 else "A LOADED PISTOL IS LOOSE!"
	elif gun.loaded:
		_counter.text = "%s'S GUN IS LOADED!" % who.tag
	else:
		var filled := int(round(gun.load_ratio() * 10.0))
		_counter.text = "%s LOADING  [%s%s]" % [who.tag, "■".repeat(filled), "□".repeat(10 - filled)]


## Someone pulled the trigger. Did they hit anything?
func _on_fired(w: Wrestler) -> void:
	if phase != Phase.FIGHT:
		return
	var target := hank if w == hero else hero
	var dx := (target.global_position.x - w.global_position.x) * w.facing
	var lined_up := dx > 0.0 and dx < AIM_RANGE and absf(target.depth - w.depth) < AIM_DEPTH \
			and absf(target.global_position.y - w.global_position.y) < 160.0 and target.is_in_play()
	if not lined_up:
		_gunshot(w, null)
		_main._show_message("MISSED!", 0.9)
		return
	phase = Phase.OUTRO
	_counter.hide()
	_gunshot(w, target)
	for x in _main.wrestlers:
		x.can_act = false
	if w == hero:
		_run_outro()
	else:
		await _wait(1.6)
		_show_lost("YOU'RE FIRED!")


# ------------------------------------------------------------ the coffin

func _run_outro() -> void:
	await _wait(1.4)
	_begin_cutscene()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.stop_music()
	_pop()
	hero.brain = ScriptBrain.new()
	_shot(_at(hank) + Vector3(0, 0.3, 0), 3.6, {"side": 0.5, "tilt": 0.3})
	await _say("ANNOUNCER", "HE SHOT HIM! COLE CARTER SHOT HURRICANE HANK! THIS IS A FAMILY SHOW!")
	await _say("CO-HOST", "Relax, it's a Hardcore Gun Match. It's legal. I checked. Mostly.")
	await _fade_to(1.0, 0.8)

	# Ringside: Cole holds Hank up over his head, next to an open coffin.
	coffin.show()
	var lid: Node3D = coffin.get_node("Lid")
	lid.rotation.x = -1.9
	gun.queue_free()
	_bench(hank)
	_unbench(hero, Vector2(640.0 + (COFFIN_AT.x - 1.7) * Arena.PIXELS_PER_METER, COFFIN_AT.z * Arena.PIXELS_PER_METER), 1, FLOOR_Y)
	hero.pose_override = "press_up"
	var body := _puppet(Roster.WRESTLERS["hank"]["sheets"][0], _at(hero) + Vector3(0.05, 0.8, 0.02), 1, "carried", 1.08)
	_shot(COFFIN_AT + Vector3(-0.7, 1.4, 0), 5.0, {"cut": true, "side": 0.6, "tilt": 0.25})
	await _fade_to(0.0, 0.8)
	_pop()
	await _say("COLE", "Hey Hank. Remember when you said there's no three count out here?")
	await _say("COLE", "Turns out there's no three count in a coffin either. REST IN PIECES, BROTHER!")
	_hide_box()
	hero.pose_override = "press_throw"
	if not _skipping:
		var tween := create_tween()
		tween.tween_property(body, "position", COFFIN_AT + Vector3(0, 0.9, 0.05), 0.35)
		tween.tween_property(body, "position", COFFIN_AT + Vector3(0, 0.08, 0.05), 0.25)
		await _wait(0.6)
	body.position = COFFIN_AT + Vector3(0, 0.08, 0.05)
	body.pose("lie_up")
	_main.arena.camera.add_shake(0.5)
	_sound("slam_2")
	await _wait(0.5)
	hero.pose_override = ""
	if not _skipping:
		create_tween().tween_property(lid, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await _wait(0.5)
	lid.rotation.x = 0.0
	body.hide()
	_sound("chair_hit_1")
	_main.arena.camera.add_shake(0.6)
	_pop()
	hero.pose_override = "taunt"
	_shot(COFFIN_AT + Vector3(-0.6, 1.0, 0), 4.2, {"side": -0.5, "tilt": 0.2})
	await _say("ANNOUNCER", "He put him in a COFFIN! Somebody call a priest! Or a lawyer! Or a priest who's also a lawyer!")
	await _say("CO-HOST", "And with the champ in a box... is the title VACANT?!")
	await _say("COLE", "Somebody poke some air holes in that thing. ...Or don't. I'm not your dad.")
	_hide_box()
	await _fade_to(1.0, 1.5)
	_show_end_card("CHAPTER 2 COMPLETE", "Hurricane Hank: boxed and shipped")


# ------------------------------------------------------------ brains

## Hank in the Gun Match: goes for the pistol, loads it when Cole's not
## right on top of him, then lines up and shoots. If Cole has it, he goes
## after Cole to knock it loose (the usual CPU fighting).
class GunBrain extends CpuBrain:
	var gun: Item

	func think(me: Wrestler, delta: float) -> void:
		var foe := me.opponent
		if gun == null or not is_instance_valid(gun) or foe == null or not me.can_act \
				or me.state != Wrestler.State.NORMAL or not me.is_on_floor():
			super.think(me, delta)
			return
		var dx := foe.global_position.x - me.global_position.x
		var dz := foe.depth - me.depth
		if gun.holder == me:
			_advance_buttons()
			if gun.loaded:
				# Line up with him and pull the trigger.
				if absf(dz) > 30.0:
					_hold("down" if dz > 0.0 else "up", 2)
				elif signf(dx) != me.facing:
					_hold("right" if dx > 0.0 else "left", 2)
				elif randf() < 0.06:
					_tap("attack")
				return
			var close := absf(dx) < 170.0 and absf(dz) < 120.0 and not foe.is_lying() \
					and foe.state != Wrestler.State.DIZZY
			if not close:
				_hold("grab", 2)  # Load it.
			elif absf(dx) < 80.0 and signf(dx) == me.facing and randf() < 0.05:
				_tap("attack")    # Pistol-whip him.
			else:
				_hold("left" if dx > 0.0 else "right", 2)  # Back off to get some room.
			return
		if gun.holder == null and gun.mode == Item.Mode.RESTING:
			var gdx := gun.global_position.x - me.global_position.x
			var gdz := gun.depth - me.depth
			_advance_buttons()
			if me.item:
				_tap("grab")  # Drop the chair: there's a gun.
				return
			var ring := me.ring
			var gun_in := ring.covers(gun.global_position.x, gun.depth) and gun.global_position.y <= ring.global_position.y + 20.0
			if gun_in and not _on_ring(me):
				# It's in the ring and we're on the floor: climb back in.
				var out_x := absf(me.global_position.x - ring.global_position.x) - ring.width / 2.0
				var out_z := absf(me.depth) - ring.depth / 2.0
				if out_x > -20.0:
					_hold("right" if ring.global_position.x > me.global_position.x else "left", 3)
				if out_z > -20.0:
					_hold("up" if me.depth > 0.0 else "down", 3)
				if maxf(out_x, out_z) < 70.0:
					_tap("jump")
					_plan(14, "jump", 2)
				return
			if absf(gdx) < Wrestler.PICKUP_RANGE - 12.0 and absf(gdz) < Wrestler.HIT_DEPTH - 8.0 \
					and absf(gun.global_position.y - me.global_position.y) < 30.0:
				_tap("grab")
				return
			if absf(gdz) > 14.0:
				_hold("down" if gdz > 0.0 else "up", 2)
			if absf(gdx) > 10.0:
				_hold("right" if gdx > 0.0 else "left", 2)
			return
		super.think(me, delta)
