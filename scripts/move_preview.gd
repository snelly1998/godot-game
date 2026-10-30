class_name MovePreview
extends Control
## Create a Wrestler's move preview: a signature or finisher played out on a
## training dummy, right in the editor's stage panel.
##
## It plays the same timeline the match does (signatures.gd / finishers.gd:
## the keyframes, spins, flips, slow motion, hit flashes and shouted calls),
## drawn flat from the side with the wrestler's own sprites, then loops. No
## buttons to press, so it works the same with touch, a controller or a mouse
## (tap it to watch from the start).

const SPRITE := 48                 ## Sprite frames are 48x48, feet at the bottom.
const PIVOT_Y := 20.0              ## Spins turn around this far above the feet (sprite pixels), like WrestlerView.
const LEAD_IN := 0.4               ## Seconds stood at the first keyframe before it starts.
const HOLD := 1.1                  ## Seconds on the last keyframe before it plays again.
const MAX_ZOOM := 2.2              ## Screen pixels per gameplay pixel, at most.
const FLOOR_MARGIN := 18.0         ## The mat, this far up from the bottom.
const DUMMY_LOOK := {
	"trunks": [60, 60, 70, 255], "boots": [30, 30, 36, 255], "mask": null,
	"look": {"skin": [168, 168, 178, 255], "skin_d": [124, 124, 136, 255], "hair": "none", "torso": 10},
}

var attacker_frame: Callable        ## func(pose index) -> Texture2D: the wrestler being made.
var attacker_scale := 1.0           ## Their size (Creator.SIZES "scale").
var show_data: Dictionary = {}      ## The timeline playing, {} when stopped.
var title := ""
var time := 0.0                     ## Into the timeline (seconds; negative during the lead-in).

var _figures := {}                  ## "attacker" / "victim" / "partner" -> TextureRect.
var _dummy_frames := {}
var _flash := {}                    ## Who -> flash seconds left.
var _zoom := 1.0
var _origin := Vector2.ZERO         ## Where the attacker's feet start, on screen.
var _rope: Control
var _mat: ColorRect
var _title_label: Label
var _call_label: Label
var _call_left := 0.0
var _shake := 0.0
var _hit := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mat = ColorRect.new()
	_mat.color = Color(0.55, 0.55, 0.62, 0.35)
	_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mat)
	_rope = Control.new()
	_rope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rope)
	var post := ColorRect.new()
	post.color = Color(0.75, 0.75, 0.8)
	post.position = Vector2(-4, -110)
	post.size = Vector2(8, 110)
	_rope.add_child(post)
	for i in 3:
		var rope := ColorRect.new()
		rope.color = [Color(0.85, 0.2, 0.2), Color(0.95, 0.95, 0.95), Color(0.2, 0.35, 0.85)][i]
		rope.position = Vector2(-30, -100 + i * 26)
		rope.size = Vector2(60, 5)
		_rope.add_child(rope)
	for who in ["partner", "victim", "attacker"]:
		var f := TextureRect.new()
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_SCALE
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(f)
		_figures[who] = f
	_title_label = _make_label(18)
	_title_label.position = Vector2(0, 4)
	_title_label.modulate = UiStyle.GOLD
	_call_label = _make_label(24)
	_call_label.position = Vector2(0, 40)
	hide()


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 100  # Over the wrestlers.
	add_child(l)
	return l


## Play `timeline` (a Signatures / Finishers TIMELINES entry) from the start, on a loop.
func play(timeline: Dictionary, heading: String) -> void:
	show_data = timeline
	title = heading
	_title_label.text = heading
	_title_label.size = Vector2(size.x, 30)
	_call_label.size = Vector2(size.x, 60)
	_fit()
	_restart()
	show()


func stop() -> void:
	show_data = {}
	hide()


func playing() -> bool:
	return not show_data.is_empty()


func _restart() -> void:
	time = -LEAD_IN
	_hit = false
	_flash.clear()
	_call_left = 0.0
	_call_label.text = ""
	_place()


func _gui_input(event: InputEvent) -> void:
	# Tap or click it: watch from the start.
	if playing() and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		_restart()
		accept_event()


## Zoom and place it so the whole move (and the ropes it runs to) fits.
func _fit() -> void:
	var lo := Vector2(0, 0)
	var hi := Vector2(0, 0)
	for who in ["attacker", "victim", "partner"]:
		for key in show_data.get(who, []):
			var p: Vector2 = key[1]
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	if show_data.has("rope"):
		var r := float(show_data["rope"])
		lo.x = minf(lo.x, r)
		hi.x = maxf(hi.x, r)
	var half := SPRITE * WrestlerView.SPRITE_PX * 0.5  # Half a wrestler across, in gameplay pixels.
	var w := hi.x - lo.x + half * 2.0 * maxf(attacker_scale, 1.0)
	var h := -lo.y + SPRITE * WrestlerView.SPRITE_PX * maxf(attacker_scale, 1.0) + 40.0
	_zoom = minf(MAX_ZOOM, minf(size.x / w, (size.y - FLOOR_MARGIN - 40.0) / h))
	_origin = Vector2(size.x * 0.5 - (lo.x + hi.x) * 0.5 * _zoom, size.y - FLOOR_MARGIN)
	_mat.position = Vector2(0, _origin.y)
	_mat.size = Vector2(size.x, 6)
	_rope.visible = show_data.has("rope")
	if _rope.visible:
		_rope.position = Vector2(_origin.x + float(show_data["rope"]) * _zoom, _origin.y)
		_rope.scale = Vector2.ONE * (_zoom / MAX_ZOOM) * 1.6


func _process(delta: float) -> void:
	if not playing() or not is_visible_in_tree():
		return
	var before := time
	time += delta * _speed(time)
	var duration := float(show_data["duration"])
	if time >= duration + HOLD:
		_restart()
		return
	var t := minf(time, duration)
	if before < t:
		_events(maxf(before, 0.0), t)
	for who in _flash.keys():
		_flash[who] -= delta
	_call_left -= delta
	if _call_left <= 0.0:
		_call_label.text = ""
	_shake = maxf(0.0, _shake - delta * 30.0)
	_place()


## Slow motion where the match has it: hang time at the top of a jump, and
## right after the impact.
func _speed(t: float) -> float:
	for window in show_data.get("slow", []):
		if t >= window[0] and t < window[1]:
			return float(window[2])
	var impact := float(show_data["impact"])
	if show_data.has("impact_slow"):
		var s: Array = show_data["impact_slow"]
		if t >= impact and t < impact + float(s[1]):
			return float(s[0])
	return 1.0


## Beats, calls and the impact that happen between `from` and `to`.
func _events(from: float, to: float) -> void:
	for beat in show_data.get("beats", []):
		if from < float(beat[0]) and to >= float(beat[0]):
			var kind: String = beat[2] if beat.size() > 2 else "victim"
			match kind:
				"victim", "attacker", "partner":
					_flash[kind] = 0.1
				"slam":
					_shake = maxf(_shake, 4.0)
	for call in show_data.get("calls", []):
		if from < float(call[0]) and to >= float(call[0]):
			_say(str(call[1]))
	if not _hit and to >= float(show_data["impact"]):
		_hit = true
		_flash["victim"] = 0.15
		_shake = 10.0
		if show_data.has("name"):
			_say(CustomNames.finisher_text(show_data["name"]) + "!")


func _say(text: String) -> void:
	_call_label.text = text
	_call_left = 1.2


## Everyone where the timeline says at `time`.
func _place() -> void:
	var t := clampf(time, 0.0, float(show_data["duration"]))
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	for who in _figures:
		var f: TextureRect = _figures[who]
		f.visible = show_data.has(who)
		if not f.visible:
			continue
		var k := Finishers.sample(show_data[who], t)
		var offset: Vector2 = k[0] + Finishers.tremble(show_data, who, t)
		var depth := float(k[4])
		var px := _zoom * WrestlerView.SPRITE_PX * (attacker_scale if who != "victim" else 1.0)
		var side := SPRITE * px
		f.size = Vector2(side, side)
		f.pivot_offset = Vector2(side * 0.5, side - PIVOT_Y * px)
		# Nearer the camera: drawn in front, a touch lower.
		var feet := _origin + offset * _zoom + Vector2(0, depth * 0.15 * _zoom) + jolt
		f.position = feet - Vector2(side * 0.5, side)
		f.rotation = float(k[2]) * TAU
		var faces := -1 if who == "victim" else 1
		f.flip_h = (-faces if k[3] else faces) < 0
		f.z_index = int(clampf(depth, -50, 50)) + (1 if who == "attacker" else 0)
		var index := SpriteMaker.pose_index(k[1])
		if who == "victim":
			f.texture = _dummy_frame(index)
		else:
			f.texture = attacker_frame.call(index)
		var color := Color.WHITE if who != "partner" else Color(0.7, 0.8, 1.0)
		if _flash.get(who, 0.0) > 0.0:
			color = Color(2.5, 2.5, 2.5)
		f.self_modulate = color


func _dummy_frame(index: int) -> Texture2D:
	if not _dummy_frames.has(index):
		_dummy_frames[index] = ImageTexture.create_from_image(SpriteMaker.frame(DUMMY_LOOK.duplicate(true), index))
	return _dummy_frames[index]
