class_name StoryBout
extends StoryMode
## A chapter of the Road to Rasslemadness after the first three: one match,
## a short opening scene, maybe a scene in the middle (a run-in, a turn, a
## ref who isn't a ref) and a short closing scene. Each cut-scene stays
## under a minute (tests/story_timing.gd checks).
##
## A chapter script fills in:
##  - cast(): who's in it besides Cole (see below),
##  - match_type(), and the rules: FALLS_TO_WIN / FALLS_TO_LOSE, or its own
##    win and loss checks,
##  - _intro() and _outro(): the scenes, awaited,
##  - twists: _twist(condition, scene) in _fight_started(). The scene plays
##    mid-match, the first time the condition is true. "Required" twists
##    always happen before the match can be won.
##
## cast() entries: {"id", "character" (roster id) or "sheet" + "tag",
## "team" (0 is Cole's side), "level" (CPU), "stocks", "bench" (true: not in
## the match at the start, waiting off-screen for a run-in), "scale",
## "tint"}. They're in main.wrestlers in the same order, after Cole.

const RING_Y := 470.0
const FLOOR_Y := 620.0
const RING_SHEET := "res://art/story_hero_ring.png"

var cast: Dictionary = {}              ## id -> Wrestler.
var falls_to_win: int = 1              ## Pins / taps / KOs Cole's side needs...
var falls_to_lose: int = 1             ## ...and how many they can take.
var foe_falls: int = 0
var our_falls: int = 0
var start_percent: float = 0.0         ## Cole starts the match already hurt.
var gauntlet_page := ""                ## Not used by every chapter: what McMann's binder says next.
var _infos: Array[Dictionary] = []
var _twists: Array[Dictionary] = []
var _interrupting: bool = false
var _directed := {}                    ## Wrestler -> their fight brain, while a scene drives them.
var _finished: bool = false
var no_contest: bool = false           ## A scene mid-match set this: the match is over, on to the ending.
var fight_time: float = 0.0            ## Seconds of fighting so far (scenes don't count).


# ------------------------------------------------------------ what a chapter fills in

func cast_list() -> Array[Dictionary]:
	return []


## Cole in his ring gear, or street clothes (backstage, the street...).
func hero_sheet() -> String:
	return RING_SHEET


## The opening scene (not played on a retry).
func _intro() -> void:
	pass


## Straight after the opening, or on a retry: set the stage for the bell.
## (Who stands where: see _spots().)
func _before_fight() -> void:
	pass


## The match is on: set up twists, brains, anything else.
func _fight_started() -> void:
	pass


## Won: the closing scene.
func _outro() -> void:
	pass


func _end_card() -> Array:
	return ["CHAPTER %d COMPLETE" % chapter, ""]


func _lost_title() -> String:
	return "YOU'RE FIRED!"


## Where everyone stands for the bell: id -> [Vector2(x, depth), facing].
## Cole is "cole".
func _spots() -> Dictionary:
	var spots := {"cole": [Vector2(460, 0), 1]}
	var x := 820.0
	for info in _infos:
		if info.get("bench", false):
			continue
		if info["team"] == 0:
			spots[info["id"]] = [Vector2(400, -150), 1]
		else:
			spots[info["id"]] = [Vector2(x, 0), -1]
			x -= 60.0
	return spots


## The brain for a CPU in the match.
func _brain_for(_id: String, w: Wrestler) -> CpuBrain:
	var b := _pace(CpuBrain.new(_level(w.get_meta("level", "normal"))))
	b.match_type = match_type()
	return b


# ------------------------------------------------------------ the match setup

func lineup() -> Array[Dictionary]:
	_infos = cast_list()
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": "", "team": 0}]
	for i in _infos.size():
		var info := _infos[i]
		list.append({"slot": i + 1, "level": info.get("level", "normal"), "character": info.get("character", ""),
				"team": info["team"]})
	return list


func setup(main: Node) -> void:
	super(main)
	hero.sprite_sheet = load(hero_sheet())
	hero.stocks = 99  # The story keeps count (falls_to_lose).
	cast["cole"] = hero
	if not main._no_ring():
		_floor_y = RING_Y
	for i in _infos.size():
		var info := _infos[i]
		var w: Wrestler = main.wrestlers[i + 1]
		cast[info["id"]] = w
		w.set_meta("id", info["id"])
		w.set_meta("level", info.get("level", "normal"))
		if info.has("sheet"):
			w.sprite_sheet = load(info["sheet"])
		w.tag = info.get("tag", Roster.WRESTLERS[info["character"]]["tag"] if info.has("character") else "???")
		w.stocks = info.get("stocks", 99)
		if info.has("scale"):
			w.sprite_scale = info["scale"]
		if info.has("tint"):
			w.tint = info["tint"]
		if info.has("power"):
			w.power = info["power"]
		(main._panels[i + 1]["name"] as Label).text = w.tag
		w.stock_lost.connect(_on_fall.bind(w))
		if info.get("bench", false):
			_set_panel(w, false)
	hero.stock_lost.connect(_on_fall.bind(hero))
	main.match_ended.connect(_on_match_ended)


func _begin() -> void:
	_build_set()
	if _floor_y == RING_Y:
		# Light the ringside floor where people walk out, so entrances read.
		var lamp := OmniLight3D.new()
		lamp.position = _stage() + Vector3(-0.8, 2.6, 0.6)
		lamp.light_color = Color(1.0, 0.92, 0.8)
		lamp.light_energy = 1.6
		lamp.omni_range = 5.0
		_main.arena.add_child(lamp)
	for info in _infos:
		if info.get("bench", false):
			_bench(cast[info["id"]])
	var gs := get_node_or_null("/root/GameSettings")
	if gs and gs.story_retry:
		_crowd(_has_crowd())
		_before_fight()
		_start_fight()
	else:
		_run_intro()


## Props and set pieces the chapter needs (built before anything plays).
func _build_set() -> void:
	pass


func _has_crowd() -> bool:
	return match_type() != "street" and match_type() != "backstage"


func _run_intro() -> void:
	_begin_cutscene()
	_crowd(_has_crowd())
	_fade.color.a = 1.0
	for w in _main.wrestlers:
		w.can_act = true  # (ScriptBrains do the walking.)
	await _intro()
	_before_fight()
	_end_cutscene()
	_start_fight()


func _start_fight() -> void:
	phase = Phase.FIGHT
	var spots := _spots()
	for id in spots:
		var w: Wrestler = cast[id]
		_unbench(w, spots[id][0], spots[id][1])
		w.percent = start_percent if w == hero else 0.0
		w.percent_changed.emit(w.percent)
		_set_panel(w, true)
	for w in _fighters():
		w.can_act = true
		w.pose_override = ""
		w.pins_allowed = match_type() in ["standard", "tag", "backstage", "shed"]
		if w != hero:
			w.brain = _brain_for(w.get_meta("id"), w)
	hero.brain = null  # Your controls now.
	if match_type() == "tag":
		_main._setup_tag()
	_fight_started()
	_update_falls()
	_main._started = true
	_main._show_message("FIGHT!", 0.8)
	_sound("bell_start")
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music(_fight_music())


func _fight_music() -> String:
	return "theme_boulder"


## Everyone in the match right now (not benched, not out of it for good).
func _fighters() -> Array[Wrestler]:
	var list: Array[Wrestler] = []
	for w in _main.wrestlers:
		if w.global_position.x > -1000.0 and w.stocks > 0:
			list.append(w)
	return list


func _foes() -> Array[Wrestler]:
	return _fighters().filter(func(w: Wrestler): return w.team != hero.team)


func _set_panel(w: Wrestler, on: bool) -> void:
	var i: int = _main.wrestlers.find(w)
	if i < 0 or i >= _main._panels.size():
		return
	for key in ["name", "percent"]:
		(_main._panels[i][key] as Label).visible = on
	(_main._panels[i]["stocks"] as Label).visible = false  # The story counts falls itself (see _update_falls()).


## "FALLS: 1 OF 2" in the corner, for matches that need more than one.
func _update_falls() -> void:
	if falls_to_win > 1 and phase == Phase.FIGHT:
		_counter.text = "FALLS: %d OF %d" % [foe_falls, falls_to_win]
		_counter.show()


# ------------------------------------------------------------ winning and losing

func _on_fall(w: Wrestler) -> void:
	if phase != Phase.FIGHT or _interrupting:
		return
	if w.team == hero.team:
		our_falls += 1
		_on_our_fall(w)
	else:
		foe_falls += 1
		_on_foe_fall(w)
	_update_falls()
	_check_result()


func _on_our_fall(_w: Wrestler) -> void:
	pass


func _on_foe_fall(_w: Wrestler) -> void:
	pass


func _check_result() -> void:
	if phase != Phase.FIGHT or _interrupting:
		return
	if our_falls >= falls_to_lose:
		_lose()
	elif _is_won():
		_win()


func _is_won() -> bool:
	return foe_falls >= falls_to_win


## Steel Cage (someone got out), Cash Grab (someone got the briefcase).
func _on_match_ended(winner: Wrestler, _how: String) -> void:
	if phase != Phase.FIGHT:
		return
	if winner and winner.team == hero.team:
		_win()
	else:
		_lose()


func _win() -> void:
	if phase != Phase.FIGHT or _finished:
		return
	for t in _twists:
		if t["required"] and not t["done"]:
			await _play_twist(t)  # It has to happen first.
			if phase != Phase.FIGHT:
				return
	_finished = true
	_run_outro()


func _lose() -> void:
	if phase != Phase.FIGHT or _finished:
		return
	_finished = true
	_show_lost(_lost_title())


func _on_hero_beaten() -> void:
	_lose()


func _run_outro() -> void:
	phase = Phase.OUTRO
	_counter.hide()
	for w in _main.wrestlers:
		w.can_act = false
	_sound("bell_end")
	await _wait(1.2)
	var t := 0.0  # Let everyone land before the scene takes over.
	while t < 3.0 and not (hero.state == Wrestler.State.NORMAL and hero.is_on_floor()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_begin_cutscene()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.stop_music()
	for w in _main.wrestlers:
		w.brain = ScriptBrain.new()
		w.can_act = true
		_set_panel(w, false)
	await _outro()
	var card := _end_card()
	await _fade_to(1.0, 0.8)
	_show_end_card(card[0], card[1])


## A scene in the middle of the match ended it (no contest): straight on
## into the ending, still in the cut-scene.
func _outro_from_scene() -> void:
	_finished = true
	phase = Phase.OUTRO
	_interrupting = false
	_directed.clear()
	_music("")
	for w in _main.wrestlers:
		w.brain = ScriptBrain.new()
		w.can_act = true
		_set_panel(w, false)
	await _outro()
	var card := _end_card()
	await _fade_to(1.0, 0.8)
	_show_end_card(card[0], card[1])


# ------------------------------------------------------------ twists: scenes mid-match

## Play `scene` (a Callable that's awaited) the first time `condition` is
## true during the fight. `required`: it always plays before the match can
## be won (if the condition never came up, it plays at the end).
func _twist(condition: Callable, scene: Callable, required := false) -> void:
	_twists.append({"cond": condition, "scene": scene, "done": false, "required": required})


func _physics_process(delta: float) -> void:
	if phase != Phase.FIGHT or _interrupting:
		return
	fight_time += delta
	for t in _twists:
		if not t["done"] and t["cond"].call():
			_play_twist(t)
			return
	_fight_tick()


## Every physics frame of the fight (when no scene is playing).
func _fight_tick() -> void:
	pass


func _play_twist(t: Dictionary) -> void:
	t["done"] = true
	await _interrupt(t["scene"])


## Stop the fight, play a scene, and carry on.
func _interrupt(scene: Callable) -> void:
	_interrupting = true
	_main._started = false  # (Holds the item drops and entrant timers too.)
	for w in _main.wrestlers:
		w.can_act = false
	await _wait(0.4)
	_begin_cutscene()
	await scene.call()
	if no_contest:
		await _outro_from_scene()
		return
	for w in _directed:
		w.brain = _directed[w]
	_directed.clear()
	_end_cutscene()
	_main._started = true
	for w in _fighters():
		w.can_act = true
		w.pose_override = ""
	_interrupting = false
	_check_result()


## Let a scene walk `w` about (with _walk()); the fight brain comes back after.
func _direct(w: Wrestler) -> void:
	if not _directed.has(w):
		_directed[w] = w.brain
	w.brain = ScriptBrain.new()
	w.can_act = true


## Everyone in the scene back on their feet, standing still.
func _stand(w: Wrestler) -> void:
	if w.state != Wrestler.State.OUT:
		w.state = Wrestler.State.NORMAL
		w._set_lying(false)
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0


## Put someone flat on the mat (they get up when the fight resumes).
func _floor(w: Wrestler, damage := 0.0, push := Vector2(0, -120.0)) -> void:
	w.percent += damage
	w.percent_changed.emit(w.percent)
	w.lose_item()
	w._knock_down(true, push)
	_main.arena.camera.add_shake(0.5)


## A run-in: bring a benched wrestler into the fight at `at`, on `team`.
func _run_in(w: Wrestler, at: Vector2, facing: int, team := 1, ground := -1.0) -> void:
	w.team = team
	_unbench(w, at, facing, ground)
	w.stocks = maxi(w.stocks, 1)
	w.pins_allowed = false  # Run-ins brawl. They don't get the win.
	w.brain = _brain_for(w.get_meta("id", ""), w)
	_set_panel(w, true)


## ...and gone again.
func _send_off(w: Wrestler) -> void:
	_bench(w)
	_set_panel(w, false)


# ------------------------------------------------------------ helpers

func _crowd(on: bool) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio:
		if on:
			audio.crowd_start()
		else:
			audio.crowd_stop()


func _pop() -> void:
	if not _has_crowd():
		return
	_main.arena.cheer()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.crowd("pop")


## The crowd can't believe it.
func _gasp() -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and _has_crowd():
		audio.crowd("gasp")


func _sound(name: String) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and not _skipping:
		audio.play(name)


func _music(track: String) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio:
		if track == "":
			audio.stop_music()
		else:
			audio.play_music(track)


## A point on the mat (3D), or on the floor for chapters without a ring.
func _mat(x: float, depth: float) -> Vector3:
	return Arena.to_3d(Vector2(x, _floor_y), depth)


## A wrestler strikes a pose for the scene.
func _pose(w: Wrestler, pose: String) -> void:
	w.pose_override = pose


## Someone hits someone in a scene: the hitter's pose, a thud, the shake.
func _hit(by: Node, target: Wrestler, pose := "lariat", damage := 8.0, floored := true) -> void:
	if by is Wrestler:
		(by as Wrestler).pose_override = pose
	elif by is StoryPuppet:
		(by as StoryPuppet).pose(pose)
	_sound("hit_heavy_%d" % randi_range(1, 3))
	_main.arena.camera.add_shake(0.5)
	if floored:
		var bx := 0.0
		if by is Wrestler:
			bx = (by as Wrestler).global_position.x
		elif by is Node3D:
			bx = (by as Node3D).position.x * Arena.PIXELS_PER_METER + Arena.ORIGIN_2D.x
		var dir := 1.0 if target.global_position.x >= bx else -1.0
		_floor(target, damage, Vector2(dir * 160.0, -200.0))
	else:
		target.percent += damage
		target.percent_changed.emit(target.percent)
		target.pose_override = "hurt"
	await _wait(0.35)


## McMann's office, off to the side (see StorySets.office()).
func _office_scene() -> Dictionary:
	return StorySets.office(_main.arena)


## The test and clip scripts: finish the fight from wherever it is (plays
## any twists still to come, then makes Cole's side win).
func cheat_to_win() -> void:
	for t in _twists:
		if not t["done"] and phase == Phase.FIGHT:
			await _play_twist(t)
	if phase != Phase.FIGHT:
		return
	_cheat_win()


## How the test scripts win this chapter's match. Most: the foes fall.
func _cheat_win() -> void:
	while phase == Phase.FIGHT and foe_falls < falls_to_win:
		var foes := _foes().filter(func(w: Wrestler): return w.is_in_play())
		if foes.is_empty():
			await get_tree().physics_frame
			continue
		foes[0]._lose_stock()
		await get_tree().create_timer(0.1).timeout


## Turn the arena's lights down (or back up) to `k` of normal.
func _lights(k: float, seconds: float) -> void:
	var arena = _main.arena
	if _skipping or seconds <= 0.0:
		arena.house_lights = k
	else:
		create_tween().tween_property(arena, "house_lights", k, seconds)


## Fire off all four corners. Returns the flames (to switch them off).
func _turnbuckle_fire() -> Array[CPUParticles3D]:
	var flames: Array[CPUParticles3D] = []
	var ring: StageBlock = _main.ring
	var x := (ring.width / 2.0 - StageBlock.ROPE_INSET) / Arena.PIXELS_PER_METER
	var z := ring.depth / 2.0 / Arena.PIXELS_PER_METER - StageBlock.ROPE_INSET / Arena.PIXELS_PER_METER
	var top := StageBlock.ROPE_HEIGHT / Arena.PIXELS_PER_METER + 0.1
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var fire := StorySets.flame(_main.arena, Arena.to_3d(ring.global_position) + Vector3(sx * x, top, sz * z))
			fire.emitting = true
			(fire.get_node("Glow") as OmniLight3D).light_energy = 3.0
			flames.append(fire)
	return flames


## A silver Cash Grab briefcase (a prop for scenes).
func _briefcase_prop() -> Node3D:
	var case := Node3D.new()
	_main.arena.add_child(case)
	StorySets.box(case, Vector3(0.42, 0.3, 0.1), Vector3.ZERO, Color(0.78, 0.8, 0.85))
	StorySets.box(case, Vector3(0.14, 0.05, 0.04), Vector3(0, 0.18, 0), Color(0.3, 0.3, 0.32))
	return case


## A puppet of a roster wrestler (their main look).
func _roster_puppet(id: String, at: Vector3, facing := 1, pose := "idle") -> StoryPuppet:
	var info: Dictionary = Roster.WRESTLERS[id]
	return _puppet(info["sheets"][0], at, facing, pose, info.get("scale", 1.0))


## Feet of a point on the ringside floor (3D), x and depth in 2D pixels.
func _floor_at(x: float, depth: float) -> Vector3:
	return Arena.to_3d(Vector2(x, FLOOR_Y), depth)


## Where people come out from: the ringside floor in the front right corner,
## in front of the ring steps (and inside the barricade).
func _stage() -> Vector3:
	return _floor_at(1180.0, 470.0)


## Frame someone walking out from the stage.
func _stage_shot(offset: Vector3, distance: float, cut := false) -> void:
	_shot(_stage() + offset, distance, {"cut": cut, "side": 0.2, "tilt": 0.15})
