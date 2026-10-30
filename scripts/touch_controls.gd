extends CanvasLayer
class_name TouchControls
## On-screen controls for Player 1 on a phone or tablet: an analog stick on
## the left and a fan of round buttons under the right thumb.
##
## Every finger is tracked on its own (by its touch index), so you can hold
## the stick and press buttons at the same time. Pressing a control calls
## Input.action_press() on the p1_ action it drives, exactly like a key or
## pad button would, so the rest of the game (wrestler.gd) can't tell the
## difference: a tap on Jump is a short hop and a hold is a full jump, a tap
## on Shield parries and a hold blocks, three taps of Strike is a combo, and
## Grab or the throw button reverses. Slide a finger from one button onto
## another to switch to it.
##
## The stick is analog: a small push walks slowly, a full push walks at full
## speed, in any direction (up and down walk around the ring). Flick it
## sideways twice, quickly, to run (the same as a double tap).
##
## Shown when GameSettings.touch_mode is "auto" on a touchscreen (and hidden
## again while a controller or keyboard is being used), always for "on", never for
## "off". With "on", a mouse works as a finger too, for trying it on a PC.
##
## edit() opens the layout editor: drag any control to move it, tap one and
## use Size - / + to resize it, and Opacity - / + for how see-through they
## all are. Saved to LAYOUT_FILE.

signal editing_done

const LAYOUT_FILE := "user://touch.cfg"
const DIRECTIONS := ["left", "right", "up", "down"]
## Each control: the p1_ action it drives, its label, and its default center
## (on the 1280x720 screen) and radius. "stick" is the movement stick.
const CONTROLS := {
	"stick": {"action": "", "label": "", "pos": Vector2(190, 540), "radius": 110.0},
	"attack": {"action": "attack", "label": "STRIKE", "pos": Vector2(1120, 585), "radius": 64.0},
	"heavy": {"action": "heavy", "label": "HEAVY", "pos": Vector2(985, 640), "radius": 50.0},
	"grab": {"action": "grab", "label": "GRAB", "pos": Vector2(1010, 505), "radius": 50.0},
	"jump": {"action": "jump", "label": "JUMP", "pos": Vector2(1215, 470), "radius": 50.0},
	"shield": {"action": "shield", "label": "SHIELD", "pos": Vector2(1095, 440), "radius": 46.0},
	"finisher": {"action": "finisher", "label": "FINISH", "pos": Vector2(1215, 345), "radius": 44.0},
	"taunt": {"action": "taunt", "label": "TAUNT", "pos": Vector2(1232, 120), "radius": 34.0},
}
const COLORS := {
	"stick": Color(0.45, 0.7, 1.0), "attack": Color(1.0, 0.45, 0.35), "heavy": Color(1.0, 0.6, 0.25),
	"grab": Color(0.45, 0.9, 0.5), "jump": Color(0.45, 0.75, 1.0), "shield": Color(0.75, 0.55, 1.0),
	"finisher": Color(1.0, 0.8, 0.2), "taunt": Color(0.85, 0.85, 0.85),
}
const KNOB_RADIUS := 0.45          ## The stick's knob, as a share of its ring.
const DEAD_ZONE := 0.18            ## Stick pushed less than this (of its ring) counts as centered.
## A direction counts as held past this much push (after the dead zone)...
## Sideways is light, so a small push walks slowly. Up and down take more,
## so a mostly sideways push still picks side moves, not up or down ones.
const PRESS_AT := {"left": 0.08, "right": 0.08, "up": 0.4, "down": 0.4}
const RELEASE_AT := 0.75           ## ...and is let go below this share of that (so it doesn't flicker).
const HIT_SLOP := 1.2              ## Buttons take touches a little outside their circle.
const STICK_ZONE := Rect2(0, 150, 600, 570)  ## A floating stick appears where your thumb lands in here.
const MOUSE_FINGER := 99           ## The "finger" index a real mouse uses.
const SCALE_RANGE := Vector2(0.6, 1.8)
const OPACITY_RANGE := Vector2(0.2, 1.0)

## Where each control is now: id -> {"pos": Vector2, "scale": float}.
var layout := {}
var opacity: float = 0.55          ## How solid the controls are drawn (0 to 1).
var stick_fixed: bool = false      ## false: the stick appears under your thumb. true: it stays put.
var editing: bool = false
## Tests (and the layout screen) set this to show the controls anyway.
var force_show: bool = false

var _canvas: Control
var _toolbar: Control
var _stick_button: Button
var _hint: Label
var _fingers := {}                 ## Touch index -> control id it's holding (or dragging, in the editor).
var _stick_center := Vector2.ZERO  ## Where the stick is right now (floating: under the thumb).
var _stick_vec := Vector2.ZERO     ## How far it's pushed, -1 to 1 each way.
var _held := {}                    ## Action -> held.
var _selected: String = ""         ## The editor: which control Size - / + changes.
var _drag_offset := Vector2.ZERO
var _pad_in_use: bool = false      ## A controller (or keyboard) was used last, so "auto" hides us.
var _wrestler: Node                ## Player 1, for lighting up the Finisher button.
var _pulse: float = 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # The editor runs while the match is paused.
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	_build_toolbar()
	load_layout()
	_update_visible()


func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta, 1.0)
	if not editing and get_tree().paused and not _held.is_empty():
		release_all()
	if _wrestler == null or not is_instance_valid(_wrestler):
		var main := get_parent()
		_wrestler = main.get("p1") if main else null
	_update_visible()
	if visible:
		_canvas.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		release_all()


## Whether the controls should be up: the Touch Controls setting, whether a
## controller's in use, and whether Player 1 is a human at all.
func should_show() -> bool:
	if editing or force_show:
		return true
	var mode := _mode()
	if mode == "off":
		return false
	if mode == "auto" and (not touch_screen() or _pad_in_use):
		return false
	return _wrestler == null or _wrestler.get("brain") == null


## A touchscreen the controls show on by themselves (touch mode Auto). The
## Steam Deck has one, but it has real buttons too, so not there (the same
## check as GameSettings.on_steam_deck, which this script can't reach in tests).
static func touch_screen() -> bool:
	var deck := OS.has_feature("steamdeck") or OS.get_environment("SteamDeck") == "1"
	return DisplayServer.is_touchscreen_available() and not deck


func _update_visible() -> void:
	var want := should_show()
	if want != visible:
		visible = want
		if not want:
			release_all()


func _mode() -> String:
	var gs := get_node_or_null("/root/GameSettings")
	return gs.touch_mode if gs else "auto"


# ------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton \
			or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pad_in_use = true  # Keys or a pad: put the touch controls away (on "auto").
		return
	var finger := -1
	var pos := Vector2.ZERO
	var down := false
	var moved := false
	if event is InputEventScreenTouch:
		_pad_in_use = false
		finger = event.index
		pos = event.position
		down = event.pressed
	elif event is InputEventScreenDrag:
		finger = event.index
		pos = event.position
		moved = true
	elif _mouse_is_finger(event):
		finger = MOUSE_FINGER
		pos = event.position
		if event is InputEventMouseButton:
			if event.button_index != MOUSE_BUTTON_LEFT:
				return
			down = event.pressed
		else:
			moved = true
			if not _fingers.has(MOUSE_FINGER):
				return
	else:
		return
	if not visible:
		return
	var used := false
	if editing:
		used = _edit_touch(finger, pos, down, moved)
	elif not get_tree().paused:
		used = _play_touch(finger, pos, down, moved)
	if used:
		get_viewport().set_input_as_handled()


## A real mouse (not one Godot makes up from a touch) acts as a finger when
## the setting is "on", or in the editor.
func _mouse_is_finger(event: InputEvent) -> bool:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return false
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	return editing or force_show or _mode() == "on"


func _play_touch(finger: int, pos: Vector2, down: bool, moved: bool) -> bool:
	if moved:
		var on: String = _fingers.get(finger, "")
		if on == "stick":
			_move_stick(pos)
			return true
		# Slide a finger from one button onto another: that one's pressed instead.
		var under := _control_at(pos)
		if on != "" and under != "" and under != "stick" and under != on:
			_fingers[finger] = under
			if not is_held(on):
				_set_action(CONTROLS[on]["action"], false)
			_set_action(CONTROLS[under]["action"], true)
		return on != ""
	if not down:
		var id: String = _fingers.get(finger, "")
		_fingers.erase(finger)
		if id == "stick":
			_stick_vec = Vector2.ZERO
			_apply_stick()
		elif id != "" and not is_held(id):
			_set_action(CONTROLS[id]["action"], false)
		return id != ""
	var id := _control_at(pos)
	if id == "" and not stick_fixed and STICK_ZONE.has_point(pos) and not _fingers.values().has("stick"):
		id = "stick"
	if id == "":
		return false
	_fingers[finger] = id
	if id == "stick":
		if not stick_fixed:
			_stick_center = _clamp_stick(pos)
		else:
			_stick_center = _pos("stick")
		_move_stick(pos)
	else:
		_set_action(CONTROLS[id]["action"], true)
	return true


## The control under `pos` (the stick only when it's fixed in place), or "".
func _control_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in CONTROLS:
		if id == "stick" and not (stick_fixed or editing):
			continue
		var d := pos.distance_to(_pos(id))
		if d <= radius_of(id) * HIT_SLOP and d < best_d:
			best = id
			best_d = d
	return best


func _move_stick(pos: Vector2) -> void:
	var r := radius_of("stick")
	var off := pos - _stick_center
	# A floating stick follows a thumb that slides past its edge.
	if not stick_fixed and off.length() > r:
		_stick_center = _clamp_stick(pos - off.normalized() * r)
		off = pos - _stick_center
	var v := off / r
	if v.length() > 1.0:
		v = v.normalized()
	# Rescale past the dead zone, so a light push walks slowly and a full one at full speed.
	var push := v.length()
	_stick_vec = Vector2.ZERO if push < DEAD_ZONE else v / push * inverse_lerp(DEAD_ZONE, 1.0, push)
	_apply_stick()


## Keep a floating stick's ring on the screen.
func _clamp_stick(p: Vector2) -> Vector2:
	var r := radius_of("stick")
	return Vector2(clampf(p.x, r, 1280.0 - r), clampf(p.y, r, 720.0 - r))


## Turn the stick into the four direction actions, with their strength.
## Each one is let go as the stick comes back under RELEASE_AT, so two quick
## flicks sideways are two fresh presses (a double tap: run).
func _apply_stick() -> void:
	var amounts := {"left": -_stick_vec.x, "right": _stick_vec.x, "up": -_stick_vec.y, "down": _stick_vec.y}
	for dir in DIRECTIONS:
		var amount: float = maxf(amounts[dir], 0.0)
		var held: bool = _held.get(dir, false)
		var press_at: float = PRESS_AT[dir]
		if amount >= press_at or (held and amount >= press_at * RELEASE_AT):
			Input.action_press("p1_" + dir, minf(amount * 1.1, 1.0))
			_held[dir] = true
		elif held:
			_set_action(dir, false)


func _set_action(action: String, on: bool) -> void:
	if on:
		Input.action_press("p1_" + action)
		_held[action] = true
	else:
		Input.action_release("p1_" + action)
		_held.erase(action)


## Let go of everything (pausing, hiding, the app losing focus).
func release_all() -> void:
	for action in _held.keys():
		Input.action_release("p1_" + action)
	_held.clear()
	_fingers.clear()
	_stick_vec = Vector2.ZERO


func is_held(id: String) -> bool:
	return _fingers.values().has(id)


# ------------------------------------------------------------ layout

func _pos(id: String) -> Vector2:
	return layout[id]["pos"]


func radius_of(id: String) -> float:
	return float(CONTROLS[id]["radius"]) * float(layout[id]["scale"])


func reset_layout() -> void:
	layout.clear()
	for id in CONTROLS:
		layout[id] = {"pos": CONTROLS[id]["pos"], "scale": 1.0}
	opacity = 0.55
	stick_fixed = false


func load_layout() -> void:
	reset_layout()
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_FILE) != OK:
		return
	for id in CONTROLS:
		var pos = cfg.get_value("layout", id + "_pos", null)
		if pos is Vector2:
			layout[id]["pos"] = pos
		layout[id]["scale"] = clampf(float(cfg.get_value("layout", id + "_scale", 1.0)), SCALE_RANGE.x, SCALE_RANGE.y)
	opacity = clampf(float(cfg.get_value("options", "opacity", opacity)), OPACITY_RANGE.x, OPACITY_RANGE.y)
	stick_fixed = bool(cfg.get_value("options", "stick_fixed", false))


func save_layout() -> void:
	var cfg := ConfigFile.new()
	for id in CONTROLS:
		cfg.set_value("layout", id + "_pos", layout[id]["pos"])
		cfg.set_value("layout", id + "_scale", layout[id]["scale"])
	cfg.set_value("options", "opacity", opacity)
	cfg.set_value("options", "stick_fixed", stick_fixed)
	cfg.save(LAYOUT_FILE)


# ------------------------------------------------------------ editor

## Open the layout editor. editing_done is sent when Done is pressed.
func edit() -> void:
	release_all()
	editing = true
	_selected = ""
	_toolbar.visible = true
	_refresh_toolbar()
	_update_visible()


func finish_editing() -> void:
	save_layout()
	editing = false
	_fingers.clear()
	_toolbar.visible = false
	_update_visible()
	editing_done.emit()


func _edit_touch(finger: int, pos: Vector2, down: bool, moved: bool) -> bool:
	if moved:
		var id: String = _fingers.get(finger, "")
		if id == "":
			return false
		var r := radius_of(id)
		var p := pos + _drag_offset
		layout[id]["pos"] = Vector2(clampf(p.x, r, 1280.0 - r), clampf(p.y, 100.0 + r * 0.5, 720.0 - r * 0.5))
		return true
	if not down:
		var had := _fingers.has(finger)
		_fingers.erase(finger)
		return had
	if pos.y < 96.0:
		return false  # The toolbar's buttons.
	var id := _control_at(pos)
	_selected = id
	_refresh_toolbar()
	if id == "":
		return false
	_fingers[finger] = id
	_drag_offset = _pos(id) - pos
	return true


func _build_toolbar() -> void:
	_toolbar = Control.new()
	_toolbar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toolbar.visible = false
	add_child(_toolbar)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.02, 0.06, 0.8)
	back.size = Vector2(1280, 96)
	_toolbar.add_child(back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(16, 12)
	row.size = Vector2(1248, 46)
	_toolbar.add_child(row)
	_tool_button(row, "Size -", _resize.bind(-0.1))
	_tool_button(row, "Size +", _resize.bind(0.1))
	_tool_button(row, "Opacity -", _change_opacity.bind(-0.1))
	_tool_button(row, "Opacity +", _change_opacity.bind(0.1))
	_stick_button = _tool_button(row, "", func():
		stick_fixed = not stick_fixed
		_refresh_toolbar())
	_stick_button.custom_minimum_size.x = 210
	_tool_button(row, "Reset", func():
		reset_layout()
		_selected = ""
		_refresh_toolbar())
	_tool_button(row, "Done", finish_editing)
	_hint = Label.new()
	_hint.position = Vector2(0, 64)
	_hint.size = Vector2(1280, 28)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_toolbar.add_child(_hint)


func _tool_button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 46)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _resize(step: float) -> void:
	if _selected == "":
		_hint.text = "Tap a button first, then Size - / + to resize it."
		return
	layout[_selected]["scale"] = clampf(float(layout[_selected]["scale"]) + step, SCALE_RANGE.x, SCALE_RANGE.y)
	_refresh_toolbar()


func _change_opacity(step: float) -> void:
	opacity = clampf(opacity + step, OPACITY_RANGE.x, OPACITY_RANGE.y)
	_refresh_toolbar()


func _refresh_toolbar() -> void:
	_stick_button.text = "Stick: " + ("Fixed" if stick_fixed else "Floating")
	if _selected == "":
		_hint.text = "Drag a button to move it. Tap one, then Size - / + to resize it."
	else:
		var label: String = CONTROLS[_selected]["label"] if _selected != "stick" else "STICK"
		_hint.text = "%s: size %d%%, opacity %d%%" % [label, roundi(float(layout[_selected]["scale"]) * 100), roundi(opacity * 100)]


# ------------------------------------------------------------ drawing

func _draw_controls() -> void:
	var font := _canvas.get_theme_default_font()
	# The stick: its ring where it is (or rests, floating), and the knob.
	var stick_held := is_held("stick")
	var center := _stick_center if stick_held and not editing else _pos("stick")
	var r := radius_of("stick")
	var c: Color = COLORS["stick"]
	var a := opacity * (1.0 if stick_held else (0.75 if stick_fixed or editing else 0.4))
	_canvas.draw_circle(center, r, Color(0, 0, 0, 0.18 * a))
	_canvas.draw_circle(center, r, Color(c, 0.18 * a))
	_canvas.draw_arc(center, r, 0, TAU, 48, Color(c, 0.8 * a), 3.0, true)
	var knob := center + _stick_vec * r * (1.0 - KNOB_RADIUS * 0.5)
	_canvas.draw_circle(knob, r * KNOB_RADIUS, Color(c.lightened(0.3), 0.7 * a))
	if editing:
		_outline_selected("stick", center, r)
		_canvas.draw_string(font, center + Vector2(-r, 6), "STICK", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 18, Color(1, 1, 1, 0.9))
	for id in CONTROLS:
		if id != "stick":
			_draw_button(id, font)


func _draw_button(id: String, font: Font) -> void:
	var held := is_held(id)
	var r := radius_of(id) * (0.93 if held else 1.0)
	var center := _pos(id)
	var c: Color = COLORS[id]
	var a := opacity * (1.4 if held else 1.0)
	var label_alpha := 0.95
	if id == "finisher" and not editing:
		var charged: bool = _wrestler != null and _wrestler.has_method("finisher_ready") and _wrestler.finisher_ready()
		if charged:
			# Ready: it glows and throbs.
			var glow := 0.5 + 0.5 * sin(_pulse * TAU)
			_canvas.draw_circle(center, r * (1.15 + 0.1 * glow), Color(1.0, 0.85, 0.3, 0.35 * glow))
			a = maxf(a, 0.9)
		else:
			a *= 0.5
			label_alpha = 0.5
	_canvas.draw_circle(center, r, Color(0, 0, 0, 0.3 * minf(a, 1.0)))  # So they show up on the white mat too.
	_canvas.draw_circle(center, r, Color(c, 0.45 * minf(a, 1.0)))
	_canvas.draw_arc(center, r, 0, TAU, 40, Color(c.lightened(0.35), 0.9 * minf(a, 1.0)), 3.0, true)
	var size := clampi(roundi(r * 0.36), 12, 26)
	var text: String = CONTROLS[id]["label"]
	_canvas.draw_string_outline(font, center + Vector2(-r, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, 5, Color(0, 0, 0, 0.6 * label_alpha))
	_canvas.draw_string(font, center + Vector2(-r, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2, size, Color(1, 1, 1, label_alpha))
	if editing:
		_outline_selected(id, center, r)


func _outline_selected(id: String, center: Vector2, r: float) -> void:
	if id == _selected:
		_canvas.draw_arc(center, r + 6, 0, TAU, 48, Color(1.0, 0.85, 0.3), 4.0, true)
