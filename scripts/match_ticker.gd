class_name MatchTicker
extends Control
## The small callouts during a match ("ROPE BREAK!", "SALT IN THE EYES!", run-ins,
## table spots...) in one place: a TV-style ticker, bottom left, in the
## broadcast look. At most MAX_LINES at once (the oldest makes way), the same
## line twice just stays up longer, and anything said during a finisher's
## cut-scene waits until it's over. The big moments (the count, a near fall,
## the finish) still go in the middle of the screen: main.gd's _big_message.

const MAX_LINES := 3
const LINE_HEIGHT := 34.0
const GAP := 6.0
const FONT_SIZE := 22
const BOTTOM := 676.0          ## Where the newest line sits (its bottom edge).
const MIN_TIME := 1.6          ## Real seconds a line stays up, at least.
const STALE := 2.5             ## A line that waited longer than this for a cut-scene is dropped.
const BAR := Color(0.06, 0.05, 0.09, 0.88)
const WARN := Color(0.9, 0.18, 0.2)  ## The accent for DQ warnings and the hardcore stuff.

var main: Node
var _lines: Array[Dictionary] = []   ## {node, text, key, left}, oldest first.
var _waiting: Array[Dictionary] = [] ## Said during a cut-scene: {text, seconds, key, tone, at}.
var _clock := 0.0


func setup(match_main: Node) -> void:
	main = match_main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Put a line on the ticker for about `seconds`. Lines with the same `key`
## replace each other (the ref's count goes 1, 2, 3 on one line).
func push(text: String, seconds := MIN_TIME, key := "", tone := "") -> void:
	text = text.replace("\n", "  ").strip_edges()
	if text == "":
		return
	if _in_cutscene():
		_waiting.append({"text": text, "seconds": seconds, "key": key, "tone": tone, "at": _clock})
		return
	var left := maxf(seconds, MIN_TIME)
	for line in _lines:
		if (key != "" and line["key"] == key) or line["text"] == text:
			if line["text"] != text:
				line["node"].queue_free()
				line["node"] = _make_line(text, tone)
				line["node"].position = Vector2(0, _slot_y(_lines.find(line), _lines.size()))
				line["text"] = text
			line["left"] = maxf(line["left"], left)
			return
	while _lines.size() >= MAX_LINES:
		_drop(_lines[0])
	var node := _make_line(text, tone)
	node.position = Vector2(-60, _slot_y(_lines.size()))  # In at the bottom; the others move up.
	node.modulate.a = 0.0
	_lines.append({"node": node, "text": text, "key": key, "left": left})


## The lines up now, oldest first (tests read these).
func texts() -> Array[String]:
	var out: Array[String] = []
	for line in _lines:
		out.append(line["text"])
	return out


## Take down the line with this key (the cover, once the count starts).
func forget(key: String) -> void:
	for line in _lines.duplicate():
		if line["key"] == key:
			_drop(line)
	_waiting = _waiting.filter(func(w: Dictionary) -> bool: return w["key"] != key)


func clear() -> void:
	for line in _lines.duplicate():
		_drop(line)
	_waiting.clear()


func _process(delta: float) -> void:
	# Real time: slow motion and the Game Speed setting don't drag lines out.
	var real := delta / maxf(Engine.time_scale, 0.05)
	_clock += real
	if not _waiting.is_empty() and not _in_cutscene():
		var held := _waiting.duplicate()
		_waiting.clear()
		for w in held:
			if _clock - float(w["at"]) <= STALE:
				push(w["text"], w["seconds"], w["key"], w["tone"])
	for line in _lines.duplicate():
		line["left"] -= real
		if line["left"] <= 0.0:
			_drop(line)
	var bottom := _bottom()
	for i in _lines.size():
		var node: Control = _lines[i]["node"]
		var target := Vector2(0, _slot_y(i, _lines.size()))
		node.position = node.position.lerp(target, 1.0 - exp(-24.0 * real))
		var fade := clampf(float(_lines[i]["left"]) / 0.3, 0.0, 1.0)
		node.modulate.a = minf(node.modulate.a + real * 6.0, fade)


func _drop(line: Dictionary) -> void:
	_lines.erase(line)
	var node: Control = line["node"]
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, 0.15)
	tw.tween_callback(node.queue_free)


## Where line `i` (of `count`, oldest first) sits: the newest at the bottom.
func _slot_y(i: int, count := -1) -> float:
	if count < 0:
		count = i + 1
	return _bottom() - (count - i) * (LINE_HEIGHT + GAP) + GAP


## The newest line's bottom edge: above the show's lower third while it's
## up, and above the letterbox bars.
func _bottom() -> float:
	var y := BOTTOM
	var broadcast = main.get("broadcast") if main else null
	if broadcast and is_instance_valid(broadcast) and broadcast.lower_third_up():
		y = minf(y, 548.0)
	return y


func _in_cutscene() -> bool:
	return main != null and main.get("arena") != null and main.arena.camera.cinematic


## One line: a dark bar with a slanted end and a gold (or red) edge, like
## the show's lower third.
func _make_line(text: String, tone: String) -> Control:
	var font: Font = UiStyle.BOLD_FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 52.0
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.add_child(_slant(Vector2.ZERO, Vector2(width, LINE_HEIGHT), BAR, 12.0))
	box.add_child(_slant(Vector2.ZERO, Vector2(8, LINE_HEIGHT), WARN if tone == "warn" else UiStyle.GOLD, 0.0))
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(20, 0)
	label.size = Vector2(width - 20.0, LINE_HEIGHT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 0)
	box.add_child(label)
	return box


func _slant(at: Vector2, bar_size: Vector2, color: Color, cut: float) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	p.polygon = PackedVector2Array([at, at + Vector2(bar_size.x, 0), at + Vector2(bar_size.x - cut, bar_size.y), at + Vector2(0, bar_size.y)])
	return p
