class_name CareerCutscene
extends Node3D
## Career mode's backstage cut-scenes. Instead of a portrait and a line of
## text, the storyline's scenes play out backstage: you're in the locker
## room (or out in the parking lot, or called into the boss's office), and
## whoever has something to say walks up to you, with their music hitting
## as they come in. Then they say it. An offer ends with your answer, right
## there in the scene, and the storyline it starts may have its own scene
## straight after.
##
## The career screen hands the lines over in `pending` (static, so it
## survives the scene change) and comes here; when it's over it goes back.
## Enter / A / click moves the lines on, Esc / Start skips.

## The lines to play: [speaker id, text] (scripts/career_story.gd).
static var pending: Array = []
## The title over the scene (the storyline, or "" for none).
static var pending_title: String = ""
## Where it happens, if not the usual (place_for): "ring" for a storyline's promo.
static var pending_place: String = ""

const TYPE_SPEED := 45.0      ## Letters per second.
const WALK_SPEED := 1.7       ## Meters a second.
const TALK_GAP := 1.25        ## How far apart two people stand to talk.

@export_file("*.tscn") var career_scene: String = "res://scenes/career.tscn"

var career: Career
var lines: Array = []
var _set: Dictionary = {}     ## StorySets' answer: where things are.
var _where: String = ""       ## "locker_room", "parking_lot" or "office".
var _you: StoryPuppet
var _people: Dictionary = {}  ## Speaker id -> their puppet.
var _camera: Camera3D
var _cam_focus := Vector3.ZERO
var _cam_target := Vector3.ZERO
var _audio: Node
var _skipping := false
var _advance := false
var _choice := -1
var _ui: CanvasLayer
var _box: PanelContainer
var _speaker: Label
var _line: Label
var _title: Label
var _choices: HBoxContainer


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio")
	var gs := get_node_or_null("/root/GameSettings")
	career = gs.career if gs and gs.career else Career.load_saved()
	lines = pending.duplicate()
	pending = []
	_build_world()
	_build_ui()
	if career == null:
		_back()
		return
	_play()


# --- The set and the people in it ---

## Where it happens: the boss's office if he (or his family) is in it, the
## parking lot for an ambush or a stranger, otherwise the locker room.
static func place_for(c: Career, raw: Array) -> String:
	for line in raw:
		if line[0] in [Career.BOSS, "shay", "steph"]:
			return "office"
	if c != null and not c.event.is_empty() and String(c.event.get("kind", "")) in ["brand", "stable"]:
		return "parking_lot"
	var h := 0
	for line in raw:
		h += String(line[0]).hash()
	return "parking_lot" if absi(h) % 3 == 0 else "locker_room"


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.45, 0.55)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	_where = pending_place if pending_place != "" else place_for(career, lines)
	pending_place = ""
	match _where:
		"office": _set = StorySets.office(self)
		"parking_lot": _set = StorySets.parking_lot(self)
		"ring": _set = StorySets.promo_ring(self)
		_: _set = StorySets.locker_room(self)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	_camera.make_current()
	if career == null:
		return
	_you = _puppet(career.wrestler, _your_spot(), 1)
	_frame([_you.position], 0.0)


## Where you're standing when it starts.
func _your_spot() -> Vector3:
	match _where:
		"office": return _set["desk"] + Vector3(-0.6, 0, 1.3)
		"parking_lot": return _set["car"] + Vector3(-0.4, 0, 1.0)
		"ring": return _set["center"] + Vector3(-0.7, 0, 0.6)
	return _set["bench"] + Vector3(0.2, 0, 0.6)


## Where people come in from: the door (to your right).
func _entrance() -> Vector3:
	if _where == "ring":
		return _set["door"]
	return _set["door"] + Vector3(0.4, 0, 0.9)


func _puppet(id: String, at: Vector3, facing: int) -> StoryPuppet:
	var sheet: Texture2D = null
	var size := 1.0
	if Managers.has(id):
		sheet = Managers.sheet(id)
	elif Roster.has(id):
		sheet = Roster.sheet(id)
		size = float(Roster.info(id).get("scale", 1.0))
	var p := StoryPuppet.new(sheet if sheet else load("res://art/wrestler_p1.png"), size)
	p.position = at
	p.facing = facing
	add_child(p)
	return p


## Someone who's about to speak: they walk up to you first, if they're not
## here yet (their music hits as they come in).
func _bring_in(id: String) -> void:
	if id == career.wrestler or _people.has(id):
		return
	var p := _puppet(id, _entrance(), -1)
	_people[id] = p
	var spot := _you.position + Vector3(TALK_GAP + 0.55 * (_people.size() - 1), 0, 0.15 * (_people.size() - 1))
	_theme(id)
	_frame([_you.position, p.position], 0.6)
	await _walk(p, spot)
	p.facing = -1
	_you.facing = 1
	_frame([_you.position, p.position], 0.0)


func _walk(p: StoryPuppet, to: Vector3) -> void:
	if _skipping:
		p.position = to
		return
	var step_time := 0.0
	while p.position.distance_to(to) > 0.01 and not _skipping and is_inside_tree():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		p.step_toward(to, WALK_SPEED, dt)
		step_time += dt
		if step_time > 0.32:
			step_time = 0.0
			if _audio:
				_audio.play("step", null, -12.0)
	p.position = to
	p.stop()


## Their entrance music, if they've got some.
func _theme(id: String) -> void:
	var track := "theme_" + id
	if _audio and ResourceLoader.exists("res://audio/music/" + track + ".ogg"):
		_audio.play_music(track, 0.3)


## Keep everyone in `points` in shot (0: cut straight there).
func _frame(points: Array, _ease: float) -> void:
	var mid := Vector3.ZERO
	for p in points:
		mid += p
	mid /= maxf(points.size(), 1)
	var spread := 0.0
	for p in points:
		spread = maxf(spread, absf(p.x - mid.x))
	_cam_target = mid + Vector3(0, 0.75, 0)
	var distance := clampf(3.2 + spread * 1.6, 3.2, 7.0)
	_camera.position = _cam_target + Vector3(0.25, 0.55, distance)
	_cam_focus = _cam_target
	_camera.look_at(_cam_focus, Vector3.UP)


func _process(delta: float) -> void:
	if _camera == null or _you == null:
		return
	# Follow whoever's walking in: keep them and you in shot.
	var points := [_you.position]
	for id in _people:
		points.append((_people[id] as StoryPuppet).position)
	var mid := Vector3.ZERO
	for p in points:
		mid += p
	mid /= points.size()
	var spread := 0.0
	for p in points:
		spread = maxf(spread, absf(p.x - mid.x))
	var target := mid + Vector3(0, 0.75, 0)
	var distance := clampf(3.2 + spread * 1.6, 3.2, 7.0)
	var k := minf(1.0, delta * 2.5)
	_cam_focus = _cam_focus.lerp(target, k)
	_camera.position = _camera.position.lerp(target + Vector3(0.25, 0.55, distance), k)
	_camera.look_at(_cam_focus, Vector3.UP)


# --- What happens ---

func _play() -> void:
	if pending_title != "":
		_title.text = pending_title.to_upper()
		_title.show()
	await _wait(0.6)
	for line in lines:
		if _skipping:
			break
		var who: String = line[0]
		await _bring_in(who)
		var p: StoryPuppet = _you if who == career.wrestler else _people.get(who)
		if p:
			p.pose("point" if who != career.wrestler else "idle")
		await _say(Career.name_of(who).to_upper() if who != career.wrestler else Career.tag_of(who), line[1])
		if p:
			p.pose("idle")
	_box.hide()
	if not career.event.is_empty() and String(career.event.get("id", "")) in ["offer", "signing", "farewell"]:
		await _ask()
	await _wait(0.3)
	_back()


## The offer: answer it here.
func _ask() -> void:
	_skipping = false
	_title.text = String(career.event.get("text", "")).to_upper()
	_title.show()
	var first: Button = null
	var choices: Array = career.event.get("choices", [])
	for i in choices.size():
		var b := Button.new()
		b.text = choices[i]
		b.custom_minimum_size = Vector2(240, 54)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func(): _choice = i)
		_choices.add_child(b)
		if first == null:
			first = b
	_choices.show()
	if first:
		first.grab_focus()
	while _choice < 0 and is_inside_tree():
		await get_tree().process_frame
	_choices.hide()
	if _audio:
		_audio.play("ui_lock")
	var answered := _choice
	career.answer(answered)
	# How they take it.
	var visitor: StoryPuppet = _people.values()[0] if not _people.is_empty() else null
	if visitor:
		visitor.pose("taunt" if answered == 0 else "point")
		await _wait(0.8)
		if answered != 0:
			await _walk(visitor, _entrance())  # They storm off.


func _say(who: String, text: String) -> void:
	if _skipping:
		return
	_box.show()
	_speaker.text = who
	_line.text = "\"%s\"" % text
	_line.visible_ratio = 0.0
	_advance = false
	var type_time := maxf(text.length() / TYPE_SPEED, 0.1)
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
		elif _advance or t > type_time + 1.2 + text.length() * 0.03:
			break
	_advance = false
	if _audio:
		_audio.play("ui_move", null, -6.0)


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skipping and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()


func _input(event: InputEvent) -> void:
	if _choices and _choices.visible:
		return  # (The buttons take it.)
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skipping = true
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack") or event.is_action_pressed("p1_jump") \
			or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_advance = true


func _back() -> void:
	if career:
		career.save()
	if career_scene != "" and is_inside_tree():
		LoadingScreen.go(self, career_scene)


# --- The letterbox and the dialogue box ---

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	for y in [0.0, 720.0 - 70.0]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.position = Vector2(0, y)
		bar.size = Vector2(1280, 70)
		_ui.add_child(bar)
	_title = Label.new()
	_title.position = Vector2(0, 18)
	_title.size = Vector2(1280, 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	_title.hide()
	_ui.add_child(_title)
	_box = PanelContainer.new()
	_box.position = Vector2(160, 470)
	_box.size = Vector2(960, 150)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.1, 0.88)
	style.set_border_width_all(3)
	style.border_color = Color(1.0, 0.82, 0.3, 0.8)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	_box.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	_box.add_child(col)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 24)
	_speaker.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	col.add_child(_speaker)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(920, 80)
	_line.add_theme_font_size_override("font_size", 26)
	col.add_child(_line)
	_box.hide()
	_ui.add_child(_box)
	_choices = HBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.position = Vector2(0, 560)
	_choices.size = Vector2(1280, 60)
	_choices.add_theme_constant_override("separation", 24)
	_choices.hide()
	_ui.add_child(_choices)
	var hint := Label.new()
	hint.text = "Enter / A: next     Esc: skip"
	hint.position = Vector2(0, 680)
	hint.size = Vector2(1260, 30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 16)
	hint.modulate = Color(1, 1, 1, 0.6)
	_ui.add_child(hint)
