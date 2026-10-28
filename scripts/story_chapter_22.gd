class_name StoryChapter22
extends StoryBout
## Chapter 22, "Rasslemadness Royale": Over the Top with the whole roster.
## Cole is entrant #1; the rest come out on a timer, and going over the top
## rope puts you out. The Wrecking Crew come in together as one entrant, and
## the last one in is Hurricane Hank, out of the coffin at ringside. McMann
## is on commentary. Win and Cole keeps the title; lose and he's fired.
##
## Twenty-one entrants, but only seven bodies: Cole and six more. When
## someone's thrown out, their body is dressed as the next entrant and
## comes back out from the floor (see _dress_as()).

const CAP := 6                      ## Most in the ring at once, Cole included.
const INTERVAL := 8.0               ## Seconds between entrants.
const BODIES := 6
const CREW := [{"sheet": "res://art/thug_tank.png", "tag": "TANK", "scale": 1.08},
		{"sheet": "res://art/thug_razor.png", "tag": "RAZOR"},
		{"sheet": "res://art/thug_deuce.png", "tag": "DEUCE"}]
## Who comes out, in order, after Cole (#1). "crew" is the Wrecking Crew.
const ORDER := ["hustle", "clover", "silas", "rex", "digger", "jacques", "mangler", "santos", "johnny", "crew",
		"clint", "hayden", "brent", "rayo", "boulder", "duke", "ronan", "shay", "colossus", "hank"]

var bodies: Array[Wrestler] = []
var _next: int = 0                  ## Index into ORDER of who's next out.
var _timer: float = INTERVAL
var _numbers := {}                  ## Wrestler -> their entrant number.
var _coffin: Node3D
var _hank: Wrestler
var _final_two_done: bool = false
var _rushing: bool = false          ## The test scripts: everyone out, fast.


func cast_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in BODIES:
		list.append({"id": "b%d" % i, "character": ORDER[i], "team": i + 1, "level": "normal", "stocks": 1,
				"bench": i > 0})
	return list


func setup(main: Node) -> void:
	super(main)
	hero.stocks = 1
	falls_to_win = 999          # (See _is_won(): everyone's in, and nobody's left.)
	falls_to_lose = 1
	for i in BODIES:
		bodies.append(cast["b%d" % i])
	for w in main.wrestlers:
		w.went_over_top.connect(_on_over_top.bind(w))
		w.rope_break_speed = main.rumble_rope_break
	_numbers[hero] = 1


func venue() -> String:
	return "stadium"


func _build_set() -> void:
	_coffin = StorySets.coffin(_main.arena, StoryChapter2.COFFIN_AT)


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Rasslemadness Royale: throw them over the top rope. Don't go over yourself."


func _fight_music() -> String:
	return "theme_hustle"


func _brain_for(_id: String, w: Wrestler) -> CpuBrain:
	var b := _pace(CpuBrain.new(_level(w.get_meta("level", "normal"))))
	b.match_type = "rumble"
	return b


# ------------------------------------------------------------ the opening

func _intro() -> void:
	_bench(hero)
	for w in bodies:
		_bench(w)
	_music("theme_menu")
	# Everyone from chapters 1 to 21, lined up in the ring, Cole out front.
	var line: Array[StoryPuppet] = []
	var ids: Array = ORDER.filter(func(id: String): return id != "crew")
	for i in ids.size() + CREW.size():
		var row := i % 2
		var x := 270.0 + (i / 2) * 68.0 + row * 34.0
		var at := _mat(x, -170.0 + row * 110.0)
		var facing := 1 if x < 640.0 else -1
		if i < ids.size():
			line.append(_roster_puppet(ids[i], at, facing))
		else:
			var look: Dictionary = CREW[i - ids.size()]
			line.append(_puppet(look["sheet"], at, facing, "idle", look.get("scale", 1.0)))
	var boss := _puppet(BOSS_SHEET, _floor_at(830, 440), -1, "idle")
	var cole := _puppet(RING_SHEET, _mat(640, 160), 1, "point_up")
	_shot(_mat(640, 0) + Vector3(0, 1.4, 0), 8.6, {"cut": true, "tilt": 0.22})
	await _title_card("CHAPTER 22", "RASSLEMADNESS ROYALE")
	await _fade_to(0.0, 0.6)
	var flames := _turnbuckle_fire()
	_sound("whoosh_heavy_3")
	_pop()
	_main.arena.camera.add_shake(0.4)
	await _say("ANNOUNCER", "Welcome to RASSLEMADNESS! Twenty-one entrants, over the top rope, and the title on the line!")
	for f in flames:
		f.emitting = false
	_shot(boss.position + Vector3(-0.3, 1.2, 0), 3.6, {"cut": true, "side": 0.3, "tilt": 0.18})
	boss.pose("point")
	await _say("MCMANN", "And the second Carter goes over that rope, he's FIRED.")
	_hide_box()
	for p in line:
		p.hide()
	cole.hide()
	await _fade_to(1.0, 0.4)
	boss.hide()
	await _title_card("RASSLEMADNESS ROYALE", "Over the top rope and you're out. Last one in the ring wins.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1], "b0": [Vector2(820, 0), -1]}


func _fight_started() -> void:
	_numbers[bodies[0]] = 2
	_next = 1
	_timer = INTERVAL
	for w in [hero, bodies[0]]:
		w.pins_allowed = false
	_name_panel(bodies[0])
	_counter.show()
	_update_counter()


# ------------------------------------------------------------ entrants

func _fight_tick() -> void:
	var delta := get_physics_process_delta_time()
	_update_counter()
	if _next >= ORDER.size():
		_check_final_two()
		return
	var in_ring := _fighters().size()
	if in_ring < 2:
		_timer = minf(_timer, 1.5)
	_timer -= delta * (6.0 if _rushing else 1.0)
	if _timer > 0.0:
		return
	var id: String = ORDER[_next]
	var need := CREW.size() if id == "crew" else 1
	var free := _free_bodies()
	if free.size() < need or (in_ring + need > CAP + (2 if id == "crew" else 0) and not _rushing):
		return  # Wait for someone to go out.
	_timer = INTERVAL
	_next += 1
	var number := _next + 1
	if id == "hank":
		_interrupt(_hank_from_the_coffin.bind(free[0], number))
	elif id == "crew":
		for i in CREW.size():
			_dress_thug(free[i], CREW[i])
			_enter(free[i], number, Vector2(1140.0 - i * 40.0, 120.0 - i * 120.0), 100)
		_main._show_message("#%d: THE WRECKING CREW!" % number, 1.2)
		_music("theme_hank")
	else:
		_dress_as(free[0], id)
		var side := -1.0 if _next % 2 == 0 else 1.0
		_enter(free[0], number, Vector2(640.0 + side * 520.0, randf_range(-150.0, 150.0)), number)
		_main._show_message("#%d: %s!" % [number, free[0].tag], 1.0)
		_music("theme_%s" % id)


func _free_bodies() -> Array[Wrestler]:
	return bodies.filter(func(w: Wrestler): return w.global_position.x < -1000.0)


## Out from the ringside floor; they climb in on their own.
func _enter(w: Wrestler, number: int, at: Vector2, team: int) -> void:
	_numbers[w] = number
	w.percent = 0.0
	w.percent_changed.emit(0.0)
	w.stocks = 1
	_run_in(w, at, -1 if at.x > 640.0 else 1, team, FLOOR_Y)
	w._invincible_left = 1.5
	_name_panel(w)
	_pop()


func _name_panel(w: Wrestler) -> void:
	var i: int = _main.wrestlers.find(w)
	(_main._panels[i]["name"] as Label).text = "#%d %s" % [_numbers.get(w, 0), w.tag]
	_set_panel(w, true)


## Re-dress a body as roster wrestler `id`: undo the last look's stats,
## then put the new one on (Roster.apply() multiplies some of them).
func _dress_as(w: Wrestler, id: String) -> void:
	_undo_look(w)
	var old_scale := w.sprite_scale
	Roster.apply(w, id, false)
	w.tag = Roster.WRESTLERS[id]["tag"]
	w.tint = Color.WHITE
	_refresh_view(w, old_scale)


func _dress_thug(w: Wrestler, look: Dictionary) -> void:
	_undo_look(w)
	var old_scale := w.sprite_scale
	w.character = ""
	w.sprite_sheet = load(look["sheet"])
	w.sprite_scale = look.get("scale", 1.0)
	w.weight = 1.0
	w.power = 1.0
	w.tag = look["tag"]
	w.tint = Color.WHITE
	_refresh_view(w, old_scale)


func _undo_look(w: Wrestler) -> void:
	if not Roster.WRESTLERS.has(w.character):
		return
	var d: Dictionary = Roster.WRESTLERS[w.character]
	w.run_speed /= d["speed"]
	w.jump_velocity /= d["jump"]
	w.double_jump_velocity /= d["jump"]


func _refresh_view(w: Wrestler, old_scale: float) -> void:
	var view := _view_of(w)
	if view == null:
		return
	view.sprite.texture = w.sprite_sheet
	view.sprite.pixel_size = view.sprite.pixel_size / old_scale * w.sprite_scale
	view._sprite_y = 24.0 * view.sprite.pixel_size
	view.sprite.position.y = view._sprite_y - view.pivot.position.y
	view.tag.text = w.tag


func _on_over_top(w: Wrestler) -> void:
	if phase != Phase.FIGHT or _interrupting or w.stocks <= 0 or w.global_position.x < -1000.0:
		return
	_main._show_message("%s IS ELIMINATED!" % w.tag, 1.0)
	_main.arena.cheer()
	w._lose_stock()


## Out (over the top, or tapped): off they go, and the body's free for
## whoever's next.
func _on_foe_fall(w: Wrestler) -> void:
	get_tree().create_timer(1.2).timeout.connect(func():
		if w.stocks <= 0 and w.global_position.x > -1000.0:
			_send_off(w))


func _is_won() -> bool:
	return _next >= ORDER.size() and _foes().is_empty() and not _interrupting


func _update_counter() -> void:
	if _next >= ORDER.size():
		_counter.text = "EVERYONE'S IN!   LEFT: %d" % _fighters().size()
	else:
		_counter.text = "ENTRANT #%d IN %d   (%d STILL TO COME)" % [_next + 2, ceili(maxf(_timer, 0.0)), ORDER.size() - _next]


# ------------------------------------------------------------ Hank

func _hank_from_the_coffin(w: Wrestler, number: int) -> void:
	_hank = w
	_music("")
	_lights(0.3, 0.8)
	var lid := _coffin.get_node("Lid") as Node3D
	_shot(StoryChapter2.COFFIN_AT + Vector3(0, 1.0, 0), 4.2, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _say("ANNOUNCER", "The last entrant... wait. The coffin!")
	_music("theme_hank")
	var open := create_tween()
	open.tween_property(lid, "rotation:x", -2.3, 0.05 if _skipping else 0.5)
	await open.finished
	_sound("hit_heavy_3")
	_main.arena.camera.add_shake(0.5)
	var hulk := _roster_puppet("hank", StoryChapter2.COFFIN_AT + Vector3(0, 0.1, 0), 1, "sit_up")
	_lights(1.0, 0.6)
	await _wait(0.6)
	hulk.pose("hulk")
	_pop()
	await _say("ANNOUNCER", "HURRICANE HANK! Out of the coffin!")
	await _say("HANK", "Whatcha gonna do, brother, when Hurricane Hank runs wild on YOU?!")
	_hide_box()
	hulk.hide()
	_dress_as(w, "hank")
	_enter(w, number, Vector2(Arena.ORIGIN_2D.x + StoryChapter2.COFFIN_AT.x * Arena.PIXELS_PER_METER - 160.0, 330.0), 99)
	_direct(w)  # (So it gets its fight brain back when the scene ends.)


func _check_final_two() -> void:
	if _final_two_done or _hank == null or _rushing:
		return
	var left := _fighters()
	if left.size() == 2 and left.has(hero) and left.has(_hank):
		_final_two_done = true
		_interrupt(_final_two)


func _final_two() -> void:
	_stand(hero)
	_stand(_hank)
	_place(hero, Vector2(520, 20), 1)
	_place(_hank, Vector2(760, 20), -1)
	_shot(_between(hero, _hank) + Vector3(0, 0.9, 0), 4.4, {"cut": true, "side": 0.3, "tilt": 0.18})
	_pop()
	await _say("ANNOUNCER", "It's down to two! Cole Carter... and Hurricane Hank!")
	_hank.pose_override = "point"
	await _say("HANK", "It all ends here, brother!")
	_hide_box()


func _cheat_win() -> void:
	_rushing = true
	var tries := 0
	while phase == Phase.FIGHT and tries < 2000:
		tries += 1
		if not _interrupting:
			for w in _foes():
				if w.is_in_play():
					w._lose_stock()
			_check_result()
		await get_tree().create_timer(0.1).timeout


# ------------------------------------------------------------ the ending

func _outro() -> void:
	for w in bodies:
		_bench(w)
	_counter.hide()
	_unbench(hero, Vector2(640, 20), 1)
	var down := _roster_puppet("hank", _floor_at(820, 330), -1, "lie_up")
	var fall := StorySets.confetti(_main.arena, _mat(640, 0) + Vector3(0, 6.0, 0))
	fall.emitting = true
	_hold_up_belt(hero)
	_music("theme_menu")
	_pop()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.crowd("crowd_chant")
	_shot(_at(hero) + Vector3(0, 1.3, 0), 4.6, {"cut": true, "side": 0.3, "tilt": 0.2})
	await _say("ANNOUNCER", "COLE CARTER WINS THE RASSLEMADNESS ROYALE! And he's STILL your champion!")
	_hide_box()
	await _wait(1.5)
	await _fade_to(1.0, 0.6)
	_drop_belt()
	fall.emitting = false
	down.hide()
	_bench(hero)
	await _title_card("ROAD TO RASSLEMADNESS", "Starring Cole Carter.")
	# After the credits: the empty arena, and the coffin.
	_crowd(false)
	_music("")
	_lights(0.25, 0.0)
	var lid := _coffin.get_node("Lid") as Node3D
	lid.rotation.x = 0.0
	_shot(StoryChapter2.COFFIN_AT + Vector3(0, 0.8, 0), 3.4, {"cut": true, "side": 0.3, "tilt": 0.25})
	await _fade_to(0.0, 0.8)
	await _wait(0.8)
	_sound("chair_drop")
	var creak := create_tween()
	creak.tween_property(lid, "rotation:x", -1.2, 0.05 if _skipping else 1.6)
	await creak.finished
	await _wait(0.8)
	_sound("gong")
	_main.arena.camera.add_shake(0.3)
	await _wait(1.6)


func _end_card() -> Array:
	return ["TO BE CONTINUED", "Road to Rasslemadness: complete."]
