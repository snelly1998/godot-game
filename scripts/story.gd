class_name StoryMode
extends Node
## Story mode. Each chapter is its own script that extends this one
## (story_chapter_1.gd, story_chapter_2.gd); this file holds what they share.
## Everything stays in character: wrestling is real in here.
##
## main.gd sets up the match as usual, with the match type, lineup and
## props the chapter asks for, and hands it to the chapter, which:
##  - dresses the cast (sprites from tools/gen_story.py),
##  - plays the cut-scenes in the engine: the wrestlers walking about
##    (driven by a ScriptBrain, so they animate like in a match), puppets
##    for everyone else (StoryPuppet), camera shots, letterbox bars and
##    dialogue boxes. Esc / Start skips a scene, Enter / A / Strike moves the
##    dialogue on,
##  - decides when the fight is won or lost.

const HERO := {"tag": "COLE", "name": "Cole Carter", "sheet": "res://art/story_hero.png", "power": 1.1, "stocks": 1}
## The Road to Rasslemadness: one chapter per script (4 on extend StoryBout).
const CHAPTERS := ["res://scripts/story_chapter_1.gd", "res://scripts/story_chapter_2.gd", "res://scripts/story_chapter_3.gd",
		"res://scripts/story_chapter_4.gd", "res://scripts/story_chapter_5.gd", "res://scripts/story_chapter_6.gd",
		"res://scripts/story_chapter_7.gd", "res://scripts/story_chapter_8.gd", "res://scripts/story_chapter_9.gd",
		"res://scripts/story_chapter_10.gd", "res://scripts/story_chapter_11.gd", "res://scripts/story_chapter_12.gd",
		"res://scripts/story_chapter_13.gd", "res://scripts/story_chapter_14.gd", "res://scripts/story_chapter_15.gd",
		"res://scripts/story_chapter_16.gd", "res://scripts/story_chapter_17.gd", "res://scripts/story_chapter_18.gd",
		"res://scripts/story_chapter_19.gd", "res://scripts/story_chapter_20.gd", "res://scripts/story_chapter_21.gd",
		"res://scripts/story_chapter_22.gd"]
const CHAPTER_NAMES := ["Ambushed", "Hardcore Gun Match", "The Vacant Title", "Rest in Pieces",
		"Wee Problem", "The Big Turn", "Snake Eyes", "Robes and Regrets", "The Bodyslam Challenge",
		"Sock It to Me", "Hey, Yo, Ladder", "One Hit Wonder", "Back Alley Beer Bash",
		"Heartbreak Kid Gloves", "Rulebook", "Lightning in a Cage", "Lights, Camera, Boulder", "Dazzled",
		"Acknowledge Me", "Hostile Takeover", "You're Fired", "Rasslemadness Royale"]
const BOSS_SHEET := "res://art/mcmann_a.png"       ## Mr. McMann, who runs the place.
const REF_SHEET := "res://art/story_ref.png"
const TYPE_SPEED := 45.0       ## Letters per second in the dialogue box.
const PISTOL_PIXEL := 0.018

enum Phase { INTRO, FIGHT, OUTRO, LOST, DONE }

var phase: Phase = Phase.INTRO
var chapter: int = 1
var hero: Wrestler
var _main: Node
var _floor_y: float = 620.0
var _in_cutscene: bool = false
var _skipping: bool = false
var _advance: bool = false
var _follow: Wrestler = null   ## The camera keeps this one in the middle of the shot.
var _follow_shot: Dictionary = {}
var _gun: Sprite3D             ## A pistol held in a cut-scene.
var _belt: Sprite3D            ## The championship, held up high.
var _puppets: Array[StoryPuppet] = []
var _tv: Control               ## The "watching it on TV" overlay.
var _tv_lower: Label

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


## Story CPUs ease you in: through chapter EASY_UNTIL a "normal" foe plays
## as "easy", and every CPU waits longer between attacks the earlier the
## chapter is (CpuBrain.calm).
const EASY_UNTIL := 5


## The CPU level to really use for a foe listed as `level` in this chapter.
func _level(level: String) -> String:
	return "easy" if level == "normal" and chapter <= EASY_UNTIL else level


## Slows a story CPU's attacks down to suit the chapter. Returns it.
func _pace(b: CpuBrain) -> CpuBrain:
	b.calm = 2.0 if chapter <= 3 else 1.6 if chapter <= 7 else 1.3 if chapter <= 13 else 1.0
	return b


## The chapter to play (1, 2...).
static func create(number: int) -> StoryMode:
	var index := clampi(number, 1, CHAPTERS.size()) - 1
	var story: StoryMode = load(CHAPTERS[index]).new()
	story.chapter = index + 1
	return story


# ------------------------------------------------------------ what a chapter fills in

## main.gd's match type for this chapter ("street", "standard"...).
func match_type() -> String:
	return "standard"


## One entry per wrestler, like main.gd's own lineup.
func lineup() -> Array[Dictionary]:
	return []


## Chairs, tables and ladders dropping in during the fight?
func items_drop() -> bool:
	return false


## Where the walls are, if not main.gd's usual barricades.
func walls() -> Variant:
	return null


## Where the chapter is held (a Venue id). The finale is in the stadium.
func venue() -> String:
	return "tv"


## Called once main.gd has made the wrestlers, before their 3D views exist.
func setup(main: Node) -> void:
	_main = main
	_floor_y = main.get_node("Gameplay/Floor").global_position.y
	hero = main.wrestlers[0]
	_dress(hero, HERO)
	hero.stocks = HERO["stocks"]
	hero.body_color = Color(1.0, 0.45, 0.4)
	hero.eliminated.connect(_on_hero_beaten)
	for w in main.wrestlers:
		w.pins_allowed = false
		w.brain = ScriptBrain.new()
	(main._panels[0]["name"] as Label).text = HERO["tag"]


## Put out the chapter's props instead of main.gd's announce tables. Return
## false to keep main.gd's.
func build_venue(_floor_y_px: float) -> bool:
	return false


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Esc: pause, move list"


## Starts the chapter: the opening scene, or straight to the fight on a retry.
func _begin() -> void:
	pass


## Cole ran out of stocks.
func _on_hero_beaten() -> void:
	pass


func _dress(w: Wrestler, look: Dictionary) -> void:
	w.tag = look["tag"]
	w.sprite_sheet = load(look["sheet"])
	w.power = look["power"]


func _ready() -> void:
	_build_ui()
	_begin()


# ------------------------------------------------------------ end of a chapter

func _show_end_card(title: String, subtitle: String) -> void:
	phase = Phase.DONE
	_in_cutscene = false
	_skipping = false
	_main.get_node("HUD").visible = false
	_hide_box()
	for bar in _bars:
		bar.size.y = 0.0
	_fade.color = Color(0, 0, 0, 1)
	_hint.hide()
	_title.text = title
	var next := chapter < CHAPTERS.size()
	_subtitle.text = subtitle + ("\n\nEnter / %s: on to chapter %d        Esc / %s: menu" % [_pad(JOY_BUTTON_A), chapter + 1, _pad(JOY_BUTTON_START)] if next
			else "\n\nEnter / %s: back to the menu" % _pad(JOY_BUTTON_A))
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
		gs.story_chapter = mini(chapter + 1, CHAPTERS.size())
		gs.unlock_chapter(gs.story_chapter)


## Lost the fight: try again (without the opening scene), or quit.
func _show_lost(title: String) -> void:
	phase = Phase.LOST
	_main.pause_menu.set_process_input(false)
	_counter.hide()
	for w in _main.wrestlers:
		w.can_act = false
	_fade.color = Color(0, 0, 0, 0)
	await _fade_to(0.75, 1.0)
	_title.text = title
	_subtitle.text = "Enter / %s: try again        Esc / %s: back to the menu" % [_pad(JOY_BUTTON_A), _pad(JOY_BUTTON_START)]
	_title.modulate.a = 1.0
	_subtitle.modulate.a = 1.0
	_title.show()
	_subtitle.show()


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


## The end of the barrel: the cut-scene pistol, or the Gun Match's one.
func _muzzle(w: Wrestler) -> Vector3:
	if _gun and _gun.visible:
		return _gun_point() + Vector3(w.facing * 9.0 * PISTOL_PIXEL, 0.03, 0.0)
	return _at(w) + Vector3(w.facing * 0.62, 0.58, 0.06)


## BANG. `target` goes down (and stays down).
func _gunshot(w: Wrestler, target: Wrestler) -> void:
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
	var tip := _muzzle(w)
	flash.global_position = tip
	muzzle.global_position = tip
	get_tree().create_timer(0.07).timeout.connect(func():
		if is_instance_valid(flash):
			flash.queue_free()
			muzzle.queue_free())
	# ...and the whole screen goes white for a frame or two.
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.85)
	white.size = Vector2(1280, 720)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(white)
	create_tween().tween_property(white, "color:a", 0.0, 0.25).finished.connect(white.queue_free)
	if target == null:
		return
	target.pose_override = ""
	target.can_act = false
	target.lose_item()
	target.facing = -w.facing
	target._knock_down(true, Vector2(w.facing * 90.0, -200.0))
	target._down_left = 9999.0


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
			if phase == Phase.LOST:
				_retry()
			elif chapter < CHAPTERS.size():
				_next_chapter()
			else:
				_back_to_menu()
		elif event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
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


func _next_chapter() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs:
		gs.story_chapter = chapter + 1
		gs.story_retry = false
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
		elif _advance or t > type_time + 0.9 + text.length() * 0.02:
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
	create_tween().tween_property(_subtitle, "modulate:a", 1.0, 0.6).set_delay(0.4)
	await _wait(2.0)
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
	_update_belt()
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
func _place(w: Wrestler, at: Vector2, facing: int, ground := -1.0) -> void:
	w.global_position = Vector2(at.x, _floor_y if ground < 0.0 else ground)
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


## Take a wrestler out of the scene (hidden, and nothing touches them)...
func _bench(w: Wrestler) -> void:
	w.lose_item()
	w.pose_override = ""
	w.state = Wrestler.State.OUT
	w.velocity = Vector2.ZERO
	w.global_position = Vector2(-2000.0, 0.0)


## ...and bring them back in, standing at `at`.
func _unbench(w: Wrestler, at: Vector2, facing: int, ground := -1.0) -> void:
	w.state = Wrestler.State.NORMAL
	w._set_lying(false)
	_place(w, at, facing, ground)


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


# ------------------------------------------------------------ puppets and props

## Someone who's only in the cut-scenes, standing at `at` (3D, their feet).
func _puppet(sheet: String, at: Vector3, facing := 1, pose := "idle", size := 1.0) -> StoryPuppet:
	var p := StoryPuppet.new(load(sheet), size)
	p.position = at
	p.facing = facing
	p.pose(pose)
	_main.arena.add_child(p)
	_puppets.append(p)
	return p


## Walk a puppet to `to`. Doesn't wait unless you await it. Walking into or
## out of the ring, they go to the edge and hop over the apron (instead of
## walking straight through it).
func _walk_puppet(p: StoryPuppet, to: Vector3, speed := 1.6) -> void:
	var hop := _ring_crossing(p.position, to)
	if not hop.is_empty():
		await _walk_puppet_straight(p, hop[0], speed)
		await _hop_puppet(p, hop[1], 0.45, 0.4)
	await _walk_puppet_straight(p, to, speed)


## Where a walk from `from` to `to` (3D) gets into or out of the ring: [the
## edge on this side, the edge on the other side], or [] if it doesn't (or
## there's no ring).
func _ring_crossing(from: Vector3, to: Vector3) -> Array:
	var ring: StageBlock = _main.ring if _main else null
	if ring == null or ring.width <= 0.0 or not is_instance_valid(ring):
		return []
	var mat := Arena.to_3d(ring.global_position)
	var half := Vector2(ring.width, ring.depth) / 2.0 / Arena.PIXELS_PER_METER
	var inside := func(q: Vector3) -> bool:
		return absf(q.x - mat.x) < half.x and absf(q.z - mat.z) < half.y
	var up := func(q: Vector3) -> bool:
		return inside.call(q) and q.y > mat.y - 0.3
	var from_up: bool = up.call(from)
	if from_up == up.call(to) or (not from_up and inside.call(from)) or (from_up and inside.call(to)):
		return []  # Same level (or one end under the ring, which nobody walks to).
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if flat.length() < 0.05:
		return []
	# Find the edge along the way.
	var lo := 0.0
	var hi := 1.0
	for i in 16:
		var mid := (lo + hi) / 2.0
		if inside.call(from + flat * mid) == from_up:
			lo = mid
		else:
			hi = mid
	var edge := from + flat * lo
	var dir := flat.normalized()
	var in_ring := edge + dir * (-0.35 if from_up else 0.35)
	var on_floor := edge + dir * (0.45 if from_up else -0.45)
	in_ring.y = from.y if from_up else to.y
	on_floor.y = to.y if from_up else from.y
	return [in_ring, on_floor] if from_up else [on_floor, in_ring]


## A puppet hops to `to` (onto the apron and through the ropes, or back out):
## an arc `height` meters over the higher end.
func _hop_puppet(p: StoryPuppet, to: Vector3, height: float, seconds: float) -> void:
	var from := p.position
	var was := p.frame
	if absf(to.x - from.x) > 0.02:
		p.facing = 1 if to.x > from.x else -1
	p.frame = WrestlerView.Frame.APEX
	# Going up: up first, then over (so they're never inside the apron). Going
	# down: over the edge first, then down.
	var rising := to.y > from.y
	var t := 0.0
	while t < seconds and not _skipping and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := minf(t / seconds, 1.0)
		var k_up := clampf(k / 0.45, 0.0, 1.0) if rising else clampf((k - 0.55) / 0.45, 0.0, 1.0)
		var k_over := clampf((k - 0.3) / 0.7, 0.0, 1.0) if rising else clampf(k / 0.7, 0.0, 1.0)
		var pos := from.lerp(to, k_over)
		pos.y = lerpf(from.y, to.y, k_up) + height * 4.0 * k * (1.0 - k)
		p.position = pos
	p.position = to
	p.frame = was


func _walk_puppet_straight(p: StoryPuppet, to: Vector3, speed: float) -> void:
	while p.position.distance_to(to) > 0.01 and not _skipping and is_inside_tree():
		await get_tree().process_frame
		p.step_toward(to, speed, get_process_delta_time())
	p.position = to
	p.stop()


## Hold the title belt up over your head (a wrestler, or a puppet).
func _hold_up_belt(who: Node) -> void:
	if _belt == null:
		_belt = Sprite3D.new()
		_belt.texture = load("res://art/story_belt.png")
		_belt.pixel_size = 0.03
		_belt.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_belt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_main.arena.add_child(_belt)
	_belt.show()
	_belt.set_meta("holder", who)


func _drop_belt() -> void:
	if _belt:
		_belt.hide()
		_belt.remove_meta("holder")


func _update_belt() -> void:
	if _belt == null or not _belt.visible or not _belt.has_meta("holder"):
		return
	var who: Node = _belt.get_meta("holder")
	var feet := Vector3.ZERO
	if who is Wrestler:
		feet = _at(who) + Vector3(0, 1.2 * ((who as Wrestler).sprite_scale - 1.0), 0)
		(who as Wrestler).pose_override = "press_up"
	elif who is Node3D:
		feet = (who as Node3D).global_position
	_belt.global_position = feet + Vector3(0, 1.28, 0.05)


## Cut to the TV: scanlines, a LIVE bug and a caption along the bottom.
func _tv_on(caption: String) -> void:
	if _tv == null:
		_tv = Control.new()
		_tv.size = Vector2(1280, 720)
		_tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lines := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		for y in 4:
			for x in 4:
				lines.set_pixel(x, y, Color(0, 0, 0, 0.32 if y < 2 else 0.0))
		var scan := TextureRect.new()
		scan.texture = ImageTexture.create_from_image(lines)
		scan.stretch_mode = TextureRect.STRETCH_TILE
		scan.size = Vector2(1280, 720)
		scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tv.add_child(scan)
		var tint := ColorRect.new()
		tint.color = Color(0.3, 0.45, 1.0, 0.08)
		tint.size = Vector2(1280, 720)
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tv.add_child(tint)
		var live := _label("● LIVE", 26, HORIZONTAL_ALIGNMENT_LEFT)
		live.position = Vector2(60, 100)
		live.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
		_tv.add_child(live)
		var logo := _label("SUNDAY NIGHT\nSLAMFEST", 22, HORIZONTAL_ALIGNMENT_RIGHT)
		logo.position = Vector2(960, 96)
		logo.size = Vector2(260, 60)
		logo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		_tv.add_child(logo)
		var bar := ColorRect.new()
		bar.color = Color(0.6, 0.05, 0.08, 0.9)
		bar.position = Vector2(0, 470)
		bar.size = Vector2(1280, 54)
		_tv.add_child(bar)
		_tv_lower = _label("", 30, HORIZONTAL_ALIGNMENT_CENTER)
		_tv_lower.position = Vector2(0, 476)
		_tv_lower.size = Vector2(1280, 44)
		_tv.add_child(_tv_lower)
		_ui.add_child(_tv)
		_ui.move_child(_tv, 0)
	_tv_lower.text = caption
	_tv.show()


func _tv_off() -> void:
	if _tv:
		_tv.hide()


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

	_hint = _label("Enter / %s: next      Esc / %s: skip" % [_pad(JOY_BUTTON_A), _pad(JOY_BUTTON_START)], 16, HORIZONTAL_ALIGNMENT_RIGHT)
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
		_plan(1, action, FULL_JUMP_FRAMES if action == "jump" else 3)  # Next frame, so it counts as a fresh press.


## A controller button's name the way the pad labels it ("A", "Cross").
func _pad(button: int) -> String:
	var gs := get_node_or_null("/root/GameSettings")
	return gs.button_name(button) if gs else str(button)
