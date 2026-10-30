extends Control
## Create a Wrestler: make your own, or edit anyone on the roster.
##
## Pick who to edit at the top ("New wrestler", the ones you've made, then
## the built-in roster), then go through the tabs: Look, Gear, Body, Moves
## and Entrance. Every row is a button: press it (or Left / Right on it) to
## change it. The wrestler on the left is drawn live from your choices.
## On the Gear tab, "Outfit" switches between their outfits: add up to
## Outfits.MAX_EXTRA more and pick one on the character select screen.
## Save puts them on the character select screen (Roster saves them to
## user://wrestlers.json). An edited built-in wrestler can be reset.
##
## Works with mouse, keyboard and gamepad, like the other menus. Names are
## typed on the keyboard; with a controller, press A on a name box for the
## on-screen keyboard. Or press "Random name".

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"

const TABS := ["Look", "Gear", "Body", "Moves", "Entrance"]
const KEY_ROWS := ["1234567890", "QWERTYUIOP", "ASDFGHJKL'", "ZXCVBNM.-!"]  ## The on-screen keyboard.
const POINTS := 10        ## Stat points to spend on Power, Speed and Air (1-5 each).
const FAVORITE_BONUS := [1.3, 1.25, 1.2]

## Colors to pick from: [name, [r, g, b, a]].
const PALETTE := [
	["Black", [30, 30, 36, 255]], ["Charcoal", [60, 60, 70, 255]], ["Silver", [190, 195, 205, 255]],
	["White", [240, 240, 240, 255]], ["Red", [220, 50, 50, 255]], ["Crimson", [150, 30, 40, 255]],
	["Orange", [240, 140, 40, 255]], ["Gold", [240, 200, 60, 255]], ["Yellow", [250, 230, 90, 255]],
	["Lime", [150, 220, 60, 255]], ["Green", [40, 150, 70, 255]], ["Teal", [30, 140, 140, 255]],
	["Sky", [90, 170, 240, 255]], ["Blue", [40, 90, 210, 255]], ["Navy", [40, 50, 100, 255]],
	["Purple", [130, 50, 170, 255]], ["Pink", [235, 100, 175, 255]], ["Brown", [110, 75, 50, 255]],
	["Tan", [205, 170, 120, 255]],
]
const HAIR_PALETTE := [
	["Black", [22, 18, 24, 255]], ["Dark brown", [60, 40, 30, 255]], ["Brown", [110, 78, 50, 255]],
	["Auburn", [150, 70, 40, 255]], ["Ginger", [210, 90, 40, 255]], ["Blond", [250, 225, 120, 255]],
	["Platinum", [240, 238, 225, 255]], ["Grey", [150, 140, 135, 255]], ["Blue", [60, 110, 230, 255]],
	["Pink", [240, 110, 180, 255]], ["Green", [70, 190, 90, 255]],
]
const SKINS := [
	["Pale", [240, 196, 160, 255], [196, 150, 116, 255]], ["Light", [232, 176, 136, 255], [186, 130, 96, 255]],
	["Tan", [214, 156, 112, 255], [170, 116, 80, 255]], ["Olive", [200, 140, 100, 255], [156, 104, 72, 255]],
	["Brown", [176, 116, 80, 255], [135, 86, 58, 255]], ["Dark", [128, 84, 58, 255], [96, 62, 42, 255]],
	["Deep", [96, 62, 44, 255], [70, 44, 32, 255]], ["Undead", [206, 178, 160, 255], [160, 132, 118, 255]],
	["Green", [130, 190, 100, 255], [96, 146, 72, 255]],
]
const HAIRS := [["Short", "top"], ["Bald", "none"], ["Bald on top", "sides"], ["Long", "long"], ["Pompadour", "pompadour"]]
const FACES := [["Clean-shaven", ""], ["Beard", "beard"], ["Mustache", "mustache"], ["Beard and mustache", "both"]]
const HEADS := [["Nothing", ""], ["Luchador mask", "mask"], ["Cowboy hat", "hat"]]
const OUTFITS := [["Trunks", ""], ["Long pants", "pants"], ["Suit", "suit"]]
const PROPS := [["None", ""], ["Beer cans", "cans"], ["A snake", "snake"], ["A sock puppet", "sock"], ["A guitar", "guitar"]]
const BUILDS := [["Lean", 9], ["Average", 10], ["Muscled", 11], ["Jacked", 12], ["Hulking", 14]]
## Size: how big they look and how tall the hurtbox is, how heavy, and how
## it changes their speed and jumps.
const SIZES := [
	{"name": "Tiny", "scale": 0.7, "body": 0.75, "weight": 0.65, "speed": 1.1, "jump": 1.06},
	{"name": "Small", "scale": 0.88, "body": 0.9, "weight": 0.85, "speed": 1.05, "jump": 1.03},
	{"name": "Normal", "scale": 1.0, "body": 1.0, "weight": 1.0, "speed": 1.0, "jump": 1.0},
	{"name": "Big", "scale": 1.12, "body": 1.06, "weight": 1.22, "speed": 0.92, "jump": 0.96},
	{"name": "Giant", "scale": 1.32, "body": 1.18, "weight": 1.5, "speed": 0.8, "jump": 0.88},
]
const FIRST_NAMES := ["Big", "Mad Dog", "Iron", "Rowdy", "Turbo", "Stone", "Captain", "Sweet", "Wild", "Diamond",
		"The Mighty", "Buzzsaw", "Rocket", "Bulldog", "Radiant", "Big Money", "Golden Boy", "Hot Shot", "Kid", "Dr."]
const LAST_NAMES := ["Vinnie", "Thunder", "Kowalski", "Brutus", "McGraw", "Sterling", "Danger", "Steele", "Malone",
		"Moose", "Cobra", "Rodriguez", "Tank", "O'Brien", "Jackhammer", "Volkov", "Dynamite", "Gunn", "Blaze", "Riley"]

var editing: String = ""          ## Roster id being edited ("" = a new wrestler).
var entry: Dictionary = {}        ## Everything about them (see Roster), as it'll be saved.
var look: Dictionary = {}         ## Their look (SpriteMaker), changed by the rows: the outfit they're wearing.
var gear: Array = []              ## Their outfits: [name, look]. 0 is the main look, the rest are extras.
var wearing := 0                  ## Which of `gear` is in `look` (and on the preview).
var build := {"size": 2, "power": 3, "speed": 3, "air": 3}

var _choices: Array = []          ## Who you can edit: "" (new), then Roster ids.
var _tab: int = 0
var _tab_buttons: Array[Button] = []
var _rows: VBoxContainer
var _who_button: Button
var _title: Label
var _status: Label
var _preview: TextureRect
var _preview_name: Label
var _preview_bars: Dictionary = {}
var _move_preview: MovePreview    ## Their signature or finisher on a dummy, while that row is picked.
var _points_label: Label
var _delete_button: Button
var _save_button: Button
var _frames: Dictionary = {}      ## Pose index -> ImageTexture for the look as it is now.
var _anim_time: float = 0.0
var _look_changed := false        ## Editing a built-in: only save a look if it changed...
var _stats_changed := false       ## ...and stats only if they changed.
var _gear_changed := false        ## ...and outfits only if they changed.
var _confirm_delete := false
var _audio: Node
var _name_edit: LineEdit
var _tag_edit: LineEdit
var _tag_auto := true             ## The short name follows the name until you type one.
var _unsaved := false             ## Changed since the last save: Back asks first.
var _confirm_back := false
var _focus_first_row := false     ## After a new tab is built, focus its first row.
var _hint: Label
var _pad_used := false            ## The last button pressed was on a controller.
var _keyboard: ColorRect          ## The on-screen keyboard (controllers), null when shut.
var _keyboard_edit: LineEdit      ## The name box it types into.
var _keyboard_text: Label
var _keyboard_keys: Array[Button] = []
var _keyboard_caps := 0           ## 0: capitals start each word, 1: ABC, 2: abc.


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio")
	_title = _label("CREATE A WRESTLER", 40)
	_title.theme_type_variation = &"Title"
	_title.position = Vector2(0, 14)
	_title.size = Vector2(1280, 50)
	add_child(_title)
	_build_preview()
	var who_box := HBoxContainer.new()
	who_box.position = Vector2(500, 72)
	who_box.add_theme_constant_override("separation", 10)
	add_child(who_box)
	var who_label := _label("Editing", 22)
	who_label.custom_minimum_size = Vector2(110, 44)
	who_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	who_box.add_child(who_label)
	_who_button = _value_button(who_box, _cycle_who, 600)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(500, 126)
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(136, 42)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_show_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	_rows = VBoxContainer.new()
	_rows.position = Vector2(500, 182)
	_rows.add_theme_constant_override("separation", 5)
	add_child(_rows)
	_status = _label("", 18)
	_status.modulate = Color(1, 1, 1, 0.7)
	_status.position = Vector2(0, 688)
	_status.size = Vector2(1280, 28)
	add_child(_status)
	_refresh_choices()
	open("")
	_show_tab(0)
	if not GameSettings.creator_draft.is_empty():
		_restore_draft()
	else:
		_who_button.grab_focus()
	_show_hint()
	Input.joy_connection_changed.connect(func(_id, _connected): _show_hint())
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	if _audio:
		_audio.play_music("theme_menu")


## LB / LT (and Player 1's shield) go a tab left, RB / RT (and grab) a tab
## right, whatever the triggers are bound to in a match.
func _add_tab_actions() -> void:
	if InputMap.has_action("creator_tab_prev"):
		return
	for pair in [["creator_tab_prev", "p1_shield", JOY_BUTTON_LEFT_SHOULDER, JOY_AXIS_TRIGGER_LEFT],
			["creator_tab_next", "p1_grab", JOY_BUTTON_RIGHT_SHOULDER, JOY_AXIS_TRIGGER_RIGHT]]:
		InputMap.add_action(pair[0], 0.5)
		for e in InputMap.action_get_events(pair[1]):
			if e is InputEventKey:
				InputMap.action_add_event(pair[0], e.duplicate())
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = pair[2]
		InputMap.action_add_event(pair[0], b)
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = pair[3]
		m.axis_value = 1.0
		InputMap.action_add_event(pair[0], m)


func _process(delta: float) -> void:
	# Shoulder buttons and triggers (and shield / grab) flip through the tabs.
	# Checked here, not as input events: a trigger sends a stream of them
	# while it's pressed.
	if _keyboard == null and not _typing():
		_add_tab_actions()
		if Input.is_action_just_pressed("creator_tab_prev"):
			_show_tab(posmod(_tab - 1, TABS.size()))
		elif Input.is_action_just_pressed("creator_tab_next"):
			_show_tab(posmod(_tab + 1, TABS.size()))
	# The preview breathes, walks a few steps, then shows off.
	_anim_time += delta
	var t := fmod(_anim_time, 6.0)
	var pose := "idle"
	if t < 1.6:
		pose = "breathe" if fmod(t, 0.8) > 0.4 else "idle"
	elif t < 3.4:
		pose = "walk_%d" % (int((t - 1.6) / 0.9 * 8.0) % 8)
	elif t < 4.6:
		pose = _show_off_pose()
	else:
		pose = "flex"
	_preview.texture = _frame(SpriteMaker.pose_index(pose))
	_preview.visible = not _move_preview.playing()


func _unhandled_input(event: InputEvent) -> void:
	if _keyboard:
		# X deletes, Y is a space, B or Start is done.
		if event is InputEventJoypadButton and event.pressed:
			match event.button_index:
				JOY_BUTTON_X: _keyboard_delete()
				JOY_BUTTON_Y: _keyboard_type(" ")
				JOY_BUTTON_START: _close_keyboard()
		if event.is_action_pressed("ui_cancel"):
			_close_keyboard()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and (event is InputEventJoypadButton or not _typing()):
		_back()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_pad_used = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad_used = false


## Typing in a name box with the keyboard (so Shift and Esc are for that).
func _typing() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return not _pad_used and focused is LineEdit and (focused as LineEdit).is_editing()


func _show_hint() -> void:
	if Input.get_connected_joypads().is_empty():
		_hint.text = "Esc: back    Shift / H: tabs    Left / Right: change"
	else:
		var b := func(button: Variant) -> String: return GameSettings.button_name(button)
		_hint.text = "%s: back    %s / %s: tabs    Left / Right: change    %s on a name: type" % [
				b.call(JOY_BUTTON_B), b.call(JOY_BUTTON_LEFT_SHOULDER), b.call(JOY_BUTTON_RIGHT_SHOULDER), b.call(JOY_BUTTON_A)]


# ------------------------------------------------------------ who's being edited

func _refresh_choices() -> void:
	_choices = [""]
	for id in Roster.ids():
		if Roster.is_custom(id):
			_choices.append(id)
	_choices.append_array(Roster.ORDER)


func _cycle_who(step: int) -> void:
	var i := _choices.find(editing)
	open(_choices[posmod(i + step, _choices.size())])
	_build_rows()  # The name boxes show the new wrestler.


## Load wrestler `id` into the editor ("" = start a new one).
func open(id: String) -> void:
	editing = id
	_confirm_delete = false
	_look_changed = false
	_stats_changed = false
	_gear_changed = false
	wearing = 0
	if id == "":
		entry = _new_entry()
		look = _random_look()
		build = {"size": 2, "power": 3, "speed": 3, "air": 3}
		_look_changed = true
		_stats_changed = true
	else:
		entry = Roster.info(id).duplicate(true)
		look = Roster.look_of(id)
		build = (entry.get("build", _guess_build(entry)) as Dictionary).duplicate()
		for k in build:
			build[k] = int(build[k])  # Saved as JSON, which makes them floats.
	if not entry.has("entrance"):
		var e := Entrance.entrance_of(id)
		entry["entrance"] = {"style": e["style"], "pyro": e["pyro"], "pose": ""}
	if not entry.has("theme"):
		entry["theme"] = id if Roster.ORDER.has(id) else "hank"
	gear = [["Main gear", look]]
	if id != "":
		for n in range(2, Roster.outfit_count(id)):
			gear.append([Roster.outfit_name(id, n), Roster.outfit_look(id, n)])
	_tag_auto = id == ""
	_unsaved = false
	_confirm_back = false
	_frames.clear()
	_refresh()


func _new_entry() -> Dictionary:
	return {
		"name": _random_name(), "tag": "", "bio": "Nobody's heard of them. Yet.",
		"favorites": {"lariat": 1.3, "throws": 1.2}, "signature": "signature_boot", "signature_name": "HURRICANE BOOT",
		"finisher": "hurricane_leg_drop", "theme": "hank", "entrance": {"style": "pyro", "pyro": "Fire", "pose": ""},
	}


## Stat points for a built-in wrestler, worked back from their stats.
func _guess_build(d: Dictionary) -> Dictionary:
	var size := 2
	var best := 99.0
	for i in SIZES.size():
		var diff := absf(float(SIZES[i]["scale"]) - float(d.get("scale", 1.0)))
		if diff < best:
			best = diff
			size = i
	var s: Dictionary = SIZES[size]
	return {
		"size": size,
		"power": clampi(roundi((float(d["power"]) - 0.85) / 0.075) + 1, 1, 5),
		"speed": clampi(roundi((float(d["speed"]) / float(s["speed"]) - 0.88) / 0.06) + 1, 1, 5),
		"air": 5 if int(d["jumps"]) >= 3 else clampi(roundi((float(d["jump"]) / float(s["jump"]) - 0.94) / 0.035) + 1, 1, 4),
	}


# ------------------------------------------------------------ the rows

func _show_tab(i: int) -> void:
	_tab = i
	_move_preview.stop()
	for n in _tab_buttons.size():
		_tab_buttons[n].button_pressed = n == i
	var focused := get_viewport().gui_get_focus_owner()
	_focus_first_row = focused == null or _rows.is_ancestor_of(focused)
	_build_rows()


## Each row: [label, getter (returns the text), step function (+1 / -1)],
## or a text field, or a plain button.
func _row_defs() -> Array:
	var l: Dictionary = look["look"]
	match TABS[_tab]:
		"Look":
			return [
				["text", "Name", "name"],
				["text", "Short name", "tag"],
				["text", "Catchphrase", "bio"],
				["cycle", "Alignment", func(): return "Heel (bad guy)" if _align() == "heel" else "Face (good guy)", func(_s): _toggle_align()],
				["button", "Random name", func(): _set_name(_random_name())],
				["cycle", "Skin", func(): return _skin_name(), func(s): _step_skin(s)],
				["cycle", "Hair", func(): return _pick_name(HAIRS, l.get("hair", "top")), func(s): _set_look("hair", _step_pick(HAIRS, l.get("hair", "top"), s))],
				["color", "Hair color", "hair_color", HAIR_PALETTE, false],
				["cycle", "Face", func(): return _pick_name(FACES, _face()), func(s): _set_face(_step_pick(FACES, _face(), s))],
				["color", "Beard color", "beard_color", HAIR_PALETTE, false],
				["cycle", "The Eyebrow", func(): return "Raised" if l.get("eyebrow") else "Normal", func(_s): _set_look("eyebrow", not l.get("eyebrow", false))],
				["button", "Random look", func(): _randomize_look()],
			]
		"Gear":
			return [
				["cycle", "Outfit", func(): return "%d/%d: %s" % [wearing + 1, gear.size(), gear[wearing][0]], func(s): _wear(wearing + s)],
				["button", "Add an outfit" if gear.size() <= Outfits.MAX_EXTRA else "No room for more outfits", func(): _add_outfit()],
				["button", "Take this outfit off the list" if wearing > 0 else "(The main gear stays)", func(): _remove_outfit()],
				["cycle", "On the head", func(): return _pick_name(HEADS, _head()), func(s): _set_head(_step_pick(HEADS, _head(), s))],
				["color", "Mask color" if _head() == "mask" else "Hat color", "head_color", PALETTE, false],
				["color", "Mask trim" if _head() == "mask" else "Hat band", "head_trim", PALETTE, true],
				["color", "Glasses", "glasses", PALETTE, true],
				["cycle", "Outfit", func(): return _pick_name(OUTFITS, _outfit()), func(s): _set_outfit(_step_pick(OUTFITS, _outfit(), s))],
				["color", "Pants" if _outfit() != "" else "Trunks", "trunks", PALETTE, false],
				["color", "Boots", "boots", PALETTE, false],
				["color", "Jacket", "jacket", PALETTE, false],
				["color", "Tie", "tie", PALETTE, false],
				["color", "Wrist tape", "cuffs", PALETTE, true],
				["cycle", "Brings", func(): return _pick_name(PROPS, _prop()), func(s): _set_prop(_step_pick(PROPS, _prop(), s))],
			]
		"Body":
			return [
				["cycle", "Size", func(): return SIZES[build["size"]]["name"], func(s): _step_build("size", s, 0, SIZES.size() - 1)],
				["cycle", "Build", func(): return _pick_name(BUILDS, int(l.get("torso", 10))), func(s): _set_look("torso", _step_pick(BUILDS, int(l.get("torso", 10)), s))],
				["cycle", "Power", func(): return _stars(build["power"]), func(s): _step_points("power", s)],
				["cycle", "Speed", func(): return _stars(build["speed"]), func(s): _step_points("speed", s)],
				["cycle", "Air", func(): return _stars(build["air"]) + ("  (triple jump)" if build["air"] >= 5 else ""), func(s): _step_points("air", s)],
				["points"],
			]
		"Moves":
			return [
				["cycle", "Best move", func(): return _favorite_name(0), func(s): _step_favorite(0, s)],
				["cycle", "Second best", func(): return _favorite_name(1), func(s): _step_favorite(1, s)],
				["cycle", "Third best", func(): return _favorite_name(2), func(s): _step_favorite(2, s)],
				["cycle", "Signature", func(): return _signature_label(entry["signature"]), func(s): _step_signature(s), "signature"],
				["text", "Signature name", "signature_name"],
				["cycle", "Finisher", func(): return _finisher_label(entry["finisher"]), func(s): _step_finisher(s), "finisher"],
				["cycle", "Fights like", func(): return _style_label(), func(s): _step_style(s)],
				["cycle", "Archetype", func(): return Archetypes.display_name(Archetypes.of(entry)), func(s): _step_archetype(s)],
				["info", func(): return Archetypes.info(Archetypes.of(entry))["blurb"]],
			]
		_:
			var e: Dictionary = entry["entrance"]
			return [
				["cycle", "Music", func(): return _theme_label(), func(s): _step_theme(s)],
				["action", "Import an MP3 for their music", _import_song],
				["cycle", "Style", func(): return Entrance.STYLES[e["style"]]["name"], func(s): _step_entrance("style", Entrance.STYLE_ORDER, s)],
				["info", func(): return Entrance.STYLES[e["style"]]["desc"]],
				["cycle", "Pyro", func(): return Entrance.PYRO_KINDS[e.get("fx", "")], func(s): _step_entrance("fx", Entrance.PYRO_KINDS.keys(), s)],
				["cycle", "Pyro color", func(): return e["pyro"], func(s): _step_entrance("pyro", Entrance.PYRO_ORDER, s)],
				["cycle", "Lights", func(): return Entrance.LIGHTS[e.get("lights", "")], func(s): _step_entrance("lights", Entrance.LIGHTS.keys(), s)],
				["cycle", "Light color", func(): return _light_color_name(e.get("light", "")), func(s): _step_entrance("light", Entrance.LIGHT_COLORS, s)],
				["cycle", "Into the ring", func(): return Entrance.WAYS_IN[e.get("way_in", "")], func(s): _step_entrance("way_in", Entrance.WAYS_IN.keys(), s)],
				["cycle", "Ring pose", func(): return Entrance.POSES.get(e.get("pose", ""), "The style's own"), func(s): _step_entrance("pose", Entrance.POSES.keys(), s)],
				["action", "Watch the entrance", _watch_entrance],
			]


func _build_rows() -> void:
	# The rows are made again, so remember which one had the focus.
	var focused := get_viewport().gui_get_focus_owner()
	var focus_at := _row_controls().find(focused) if focused and _rows.is_ancestor_of(focused) else -1
	if _focus_first_row:
		focus_at = 0
		_focus_first_row = false
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_points_label = null
	_name_edit = null
	_tag_edit = null
	for def in _row_defs():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_rows.add_child(row)
		var kind: String = def[0]
		if kind == "points":
			_points_label = _label("", 18)
			_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_points_label.custom_minimum_size = Vector2(700, 40)
			row.add_child(_points_label)
			continue
		if kind == "info":
			var info := _label("", 16)
			info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			info.modulate = Color(1, 1, 1, 0.65)
			info.custom_minimum_size = Vector2(720, 34)
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.set_meta("get", def[1])
			row.add_child(info)
			continue
		var name_label := _label(def[1], 20)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.custom_minimum_size = Vector2(170, 42)
		row.add_child(name_label)
		match kind:
			"text":
				var edit := LineEdit.new()
				edit.custom_minimum_size = Vector2(520, 42)
				edit.add_theme_font_size_override("font_size", 20)
				edit.max_length = 40 if def[2] != "tag" else 12
				edit.text = str(entry.get(def[2], ""))
				edit.placeholder_text = _tag_from(entry["name"]) if def[2] == "tag" else ""
				edit.text_changed.connect(_on_text.bind(def[2]))
				edit.gui_input.connect(func(event: InputEvent):
					if event is InputEventJoypadButton and event.is_action_pressed("ui_accept"):
						edit.accept_event()
						_open_keyboard(edit, def[2]))
				row.add_child(edit)
				if def[2] == "signature_name":
					edit.set_meta("preview", "signature")
				if def[2] == "name":
					_name_edit = edit
				elif def[2] == "tag":
					_tag_edit = edit
			"button", "action":  # An action doesn't change the wrestler.
				var b := Button.new()
				b.text = def[1]
				name_label.text = ""
				b.custom_minimum_size = Vector2(520, 42)
				b.add_theme_font_size_override("font_size", 20)
				b.pressed.connect(def[2])
				if kind == "button":
					b.pressed.connect(_changed)
					b.pressed.connect(_refresh)
				row.add_child(b)
			"cycle":
				var b := _value_button(row, _step_row.bind(def), 520)
				b.set_meta("get", def[2])
				if def.size() > 4:
					b.set_meta("preview", def[4])  # Picked: the move plays on the dummy.
			"color":
				var key: String = def[2]
				var palette: Array = def[3]
				var b := _value_button(row, func(s: int):
					_step_color(key, palette, def[4], s)
					_changed()
					_refresh(), 470)
				b.set_meta("get", func(): return _color_name(key, palette))
				var swatch := ColorRect.new()
				swatch.custom_minimum_size = Vector2(40, 42)
				swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
				swatch.set_meta("key", key)
				row.add_child(swatch)
				var shown := _color_row_shown(key)
				row.visible = shown
	_refresh()
	var list := _row_controls()
	if focus_at >= 0 and not list.is_empty():
		list[mini(focus_at, list.size() - 1)].grab_focus()


## Left / Right (or a press) on a "cycle" row.
func _step_row(s: int, def: Array) -> void:
	def[3].call(s)
	_changed()
	_refresh()
	if def.size() > 4:
		_preview_move(def[4], true)  # The move they just picked, from the start.


## The buttons and name boxes in the rows that are showing, top to bottom.
func _row_controls() -> Array[Control]:
	var list: Array[Control] = []
	for row in _rows.get_children():
		if not (row as Control).visible or row.is_queued_for_deletion():
			continue
		for c in row.get_children():
			if c is Button or c is LineEdit:
				list.append(c)
	return list


## Up/down between the rows, left/right changes the row. Done again whenever
## rows show or hide (a mask brings in its color rows).
func _fix_focus() -> void:
	var focusable: Array[Control] = [_who_button]
	focusable.append_array(_row_controls())
	focusable.append_array([_save_button, _delete_button])
	for i in focusable.size():
		var c := focusable[i]
		var up := focusable[posmod(i - 1, focusable.size())]
		var down := focusable[(i + 1) % focusable.size()]
		c.focus_neighbor_top = c.get_path_to(up)
		c.focus_neighbor_bottom = c.get_path_to(down)
		c.focus_previous = c.get_path_to(up)
		c.focus_next = c.get_path_to(down)
	for b in _tab_buttons:
		b.focus_neighbor_bottom = b.get_path_to(focusable[1] if focusable.size() > 1 else _who_button)


func _refresh() -> void:
	var nice_name: String = entry.get("name", "")
	if editing == "":
		_title.text = "CREATE A WRESTLER"
		_who_button.text = "<  New wrestler  >"
	else:
		_title.text = "EDIT: " + nice_name.to_upper()
		var suffix := "  (yours)" if Roster.is_custom(editing) else ("  (edited)" if Roster.is_edited(editing) else "")
		_who_button.text = "<  %s%s  >" % [Roster.info(editing)["name"], suffix]
	for row in _rows.get_children():
		for c in row.get_children():
			if c.has_meta("get"):
				var text: String = c.get_meta("get").call()
				c.text = ("<  %s  >" % text) if c is Button else text
			if c is ColorRect and c.has_meta("key"):
				var v = _color_value(c.get_meta("key"))
				c.color = SpriteMaker._c(v) if v != null else Color(0, 0, 0, 0)
		var key = _row_key(row)
		if key != "":
			row.visible = _color_row_shown(key)
	_preview_name.text = "%s\n\"%s\"" % [nice_name, entry.get("bio", "")]
	var bars := _bars()
	for stat in bars:
		_preview_bars[stat].size.x = 220.0 * bars[stat]
	if _points_label:
		var left := POINTS - _spent()
		_points_label.text = "Points left: %d   (each of Power, Speed and Air goes 1 to 5)" % left
	if _delete_button:
		if editing == "":
			_delete_button.text = "Delete"
			_delete_button.disabled = true
		elif Roster.is_custom(editing):
			_delete_button.disabled = false
			_delete_button.text = "Really delete?" if _confirm_delete else "Delete"
		else:
			_delete_button.disabled = not Roster.is_edited(editing)
			_delete_button.text = "Really reset?" if _confirm_delete else "Reset to original"
		_fix_focus()


func _row_key(row: Node) -> String:
	for c in row.get_children():
		if c is ColorRect and c.has_meta("key"):
			return c.get_meta("key")
	return ""


## Some colors only matter with the right gear on.
func _color_row_shown(key: String) -> bool:
	var l: Dictionary = look["look"]
	match key:
		"hair_color": return l.get("hair", "top") != "none" and look.get("mask") == null
		"beard_color": return _face() != ""
		"head_color", "head_trim": return _head() != ""
		"jacket", "tie": return _outfit() == "suit"
	return true


# ------------------------------------------------------------ changing the look

func _set_look(key: String, value) -> void:
	var l: Dictionary = look["look"]
	if value == null or (value is String and value == "") or (value is bool and not value):
		l.erase(key)
	else:
		l[key] = value
	_look_dirty()


func _look_dirty() -> void:
	if wearing == 0 or _body_changed():
		_look_changed = true
	if wearing > 0:
		_gear_changed = true
	_frames.clear()


# ------------------------------------------------------------ outfits

## Change into outfit `n` (round the list). Skin, hair and the rest of the
## body go with them.
func _wear(n: int) -> void:
	gear[wearing][1] = look
	wearing = posmod(n, gear.size())
	look = Outfits.on_body(gear[wearing][1], look)
	gear[wearing][1] = look
	_frames.clear()
	_build_rows()


## A new outfit, the same as the one they've got on, to change.
func _add_outfit() -> void:
	if gear.size() > Outfits.MAX_EXTRA:
		_say("That's as many outfits as they can have.")
		return
	gear[wearing][1] = look
	gear.append(["Outfit %d" % (gear.size() + 1), look.duplicate(true)])
	_gear_changed = true
	_wear(gear.size() - 1)
	_say("New outfit: change the gear, then save.")


func _remove_outfit() -> void:
	if wearing == 0:
		_say("The main gear can't go. Change it instead.")
		return
	gear.remove_at(wearing)
	for i in range(1, gear.size()):
		if gear[i][0].begins_with("Outfit "):
			gear[i][0] = "Outfit %d" % (i + 1)
	_gear_changed = true
	var body := look
	wearing = 0
	look = Outfits.on_body(gear[0][1], body)
	gear[0][1] = look
	_frames.clear()
	_build_rows()


## The main look, with the body as it is now.
func main_look() -> Dictionary:
	return Outfits.on_body(gear[0][1], look) if wearing > 0 else look


## Editing an extra outfit: was the body changed (that's the main look too)?
func _body_changed() -> bool:
	var a: Dictionary = look["look"]
	var b: Dictionary = gear[0][1]["look"]
	for key in Outfits.BODY_KEYS:
		if a.get(key) != b.get(key):
			return true
	return false


func _skin() -> Array:
	SpriteMaker.poses()  # Loads the default skin color.
	return look["look"].get("skin", SpriteMaker._data["skin"])


func _skin_name() -> String:
	return _palette_name(SKINS, _skin())


func _step_skin(step: int) -> void:
	var skin := _skin()
	var i := _nearest(SKINS, skin)
	var s: Array = SKINS[posmod(i + step, SKINS.size())]
	look["look"]["skin"] = s[1]
	look["look"]["skin_d"] = s[2]
	_look_dirty()


func _face() -> String:
	var l: Dictionary = look["look"]
	if l.get("beard") and l.get("mustache"):
		return "both"
	return "beard" if l.get("beard") else ("mustache" if l.get("mustache") else "")


func _set_face(kind: String) -> void:
	var l: Dictionary = look["look"]
	var color = _color_value("beard_color")
	if color == null:
		color = l.get("hair_color", HAIR_PALETTE[1][1])
	l.erase("beard")
	l.erase("mustache")
	if kind in ["beard", "both"]:
		l["beard"] = color
	if kind in ["mustache", "both"]:
		l["mustache"] = color
	_look_dirty()


func _head() -> String:
	if look.get("mask") != null:
		return "mask"
	return "hat" if look["look"].get("hat") else ""


func _set_head(kind: String) -> void:
	var l: Dictionary = look["look"]
	var color = _color_value("head_color")
	var trim = _color_value("head_trim")
	if color == null:
		color = look["trunks"]
	look["mask"] = null
	l.erase("hat")
	l.erase("hat_band")
	l.erase("mask_trim")
	if kind == "mask":
		look["mask"] = color
		if trim != null:
			l["mask_trim"] = trim
	elif kind == "hat":
		l["hat"] = color
		if trim != null:
			l["hat_band"] = trim
	_look_dirty()


func _outfit() -> String:
	var l: Dictionary = look["look"]
	if l.get("jacket"):
		return "suit"
	return "pants" if l.get("pants") else ""


func _set_outfit(kind: String) -> void:
	var l: Dictionary = look["look"]
	l.erase("pants")
	l.erase("jacket")
	l.erase("tie")
	if kind != "":
		l["pants"] = true
	if kind == "suit":
		l["jacket"] = [40, 50, 100, 255]
		l["tie"] = [180, 30, 40, 255]
	_look_dirty()


func _prop() -> String:
	var l: Dictionary = look["look"]
	for p in ["cans", "snake", "sock", "guitar"]:
		if l.get(p):
			return p
	return ""


func _set_prop(kind: String) -> void:
	var l: Dictionary = look["look"]
	for p in ["cans", "snake", "snake_mark", "sock", "guitar"]:
		l.erase(p)
	match kind:
		"cans": l["cans"] = [70, 110, 200, 255]
		"snake":
			l["snake"] = [70, 130, 60, 255]
			l["snake_mark"] = [235, 205, 80, 255]
		"sock": l["sock"] = [235, 230, 215, 255]
		"guitar": l["guitar"] = [200, 50, 40, 255]
	_look_dirty()


## The color behind a "color" row (or null for none).
func _color_value(key: String):
	var l: Dictionary = look["look"]
	match key:
		"trunks", "boots":
			return look[key]
		"beard_color":
			return l.get("beard", l.get("mustache"))
		"head_color":
			return look["mask"] if look.get("mask") != null else l.get("hat")
		"head_trim":
			return l.get("mask_trim") if look.get("mask") != null else l.get("hat_band")
	return l.get(key)


func _set_color(key: String, value) -> void:
	var l: Dictionary = look["look"]
	match key:
		"trunks", "boots":
			look[key] = value
		"beard_color":
			if l.get("beard"):
				l["beard"] = value
			if l.get("mustache"):
				l["mustache"] = value
		"head_color":
			if look.get("mask") != null:
				look["mask"] = value
			else:
				l["hat"] = value
		"head_trim":
			var k := "mask_trim" if look.get("mask") != null else "hat_band"
			if value == null:
				l.erase(k)
			else:
				l[k] = value
		_:
			if value == null:
				l.erase(key)
			else:
				l[key] = value
	_look_dirty()


func _step_color(key: String, palette: Array, can_be_none: bool, step: int) -> void:
	var current = _color_value(key)
	var options: Array = palette.duplicate()
	if can_be_none:
		options.push_front(["None", null])
	var i := 0 if current == null and can_be_none else _nearest(options, current)
	_set_color(key, options[posmod(i + step, options.size())][1])


func _color_name(key: String, palette: Array) -> String:
	var v = _color_value(key)
	if v == null:
		return "None"
	return _palette_name(palette, v)


## The name of the nearest color in a palette.
static func _palette_name(palette: Array, v) -> String:
	return palette[_nearest(palette, v)][0]


static func _nearest(palette: Array, v) -> int:
	if v == null:
		return 0
	var best := 0
	var best_d := INF
	for i in palette.size():
		var p = palette[i][1]
		if p == null:
			continue
		var d := 0.0
		for c in 3:
			d += pow(float(p[c]) - float(v[c]), 2)
		if d < best_d:
			best_d = d
			best = i
	return best


static func _pick_name(options: Array, value) -> String:
	for o in options:
		if o[1] == value:
			return o[0]
	return options[0][0]


static func _step_pick(options: Array, value, step: int):
	var i := 0
	for n in options.size():
		if options[n][1] == value:
			i = n
	return options[posmod(i + step, options.size())][1]


# ------------------------------------------------------------ body, stats, moves

func _stars(n: int) -> String:
	return "%d / 5" % n


func _spent() -> int:
	return int(build["power"]) + int(build["speed"]) + int(build["air"])


func _step_points(stat: String, step: int) -> void:
	var v: int = build[stat] + step
	if v < 1 or v > 5:
		_say("%s goes from 1 to 5." % stat.capitalize())
		return
	if step > 0 and _spent() >= POINTS:
		_say("No points left: take one off another stat first.")
		return
	build[stat] = v
	_stats_changed = true


func _step_build(key: String, step: int, low: int, high: int) -> void:
	build[key] = clampi(int(build[key]) + step, low, high)
	_stats_changed = true


## Stats from the build: what Roster.apply() reads.
func _stats() -> Dictionary:
	var s: Dictionary = SIZES[build["size"]]
	var air: int = build["air"]
	return {
		"scale": s["scale"], "body": s["body"], "weight": s["weight"],
		"power": 0.85 + (int(build["power"]) - 1) * 0.075,
		"speed": s["speed"] * (0.88 + (int(build["speed"]) - 1) * 0.06),
		"jump": s["jump"] * (0.94 + (mini(air, 4) - 1) * 0.035),
		"jumps": 3 if air >= 5 else (1 if air == 1 and build["size"] == SIZES.size() - 1 else 2),
	}


func _bars() -> Dictionary:
	var d := _stats() if _stats_changed or editing == "" else entry
	return {
		"Power": clampf((d["power"] - 0.8) / 0.4, 0.05, 1.0),
		"Speed": clampf((d["speed"] - 0.8) / 0.4, 0.05, 1.0),
		"Weight": clampf((d["weight"] - 0.7) / 0.6, 0.05, 1.0),
		"Air": clampf((d["jump"] - 0.9) / 0.2 * 0.6 + (d["jumps"] - 2) * 0.4, 0.05, 1.0),
	}


## Moves to pick favorites from: [name, move id] (and every throw at once).
static func favorite_options() -> Array:
	var list := [["Nothing", ""], ["Every throw", "throws"]]
	for section in PauseMenu.MOVE_LIST:
		for m in section[1]:
			if m[3] != "" and m[2] in ["strike", "air", "throw", "air_throw", "chair"] and m[3] != "grab":
				list.append([m[0], m[3]])
	return list


func _favorite_ids() -> Array:
	var favs: Dictionary = entry.get("favorites", {})
	var ids := favs.keys()
	ids.sort_custom(func(a, b): return float(favs[a]) > float(favs[b]))
	return ids


func _favorite_name(i: int) -> String:
	var ids := _favorite_ids()
	return _pick_name(favorite_options(), ids[i] if i < ids.size() else "")


func _step_favorite(i: int, step: int) -> void:
	var ids := _favorite_ids()
	while ids.size() <= i:
		ids.append("")
	var options := favorite_options()
	var value = ids[i]
	for n in options.size():  # Skip moves that are already in another slot.
		value = _step_pick(options, value, step)
		if value == "" or not ids.has(value):
			break
	ids[i] = value
	var favs := {}
	for n in ids.size():
		if ids[n] != "" and n < FAVORITE_BONUS.size():
			favs[ids[n]] = FAVORITE_BONUS[n]
	entry["favorites"] = favs
	_stats_changed = true


func _best_text() -> String:
	var names: Array[String] = []
	for id in _favorite_ids():
		names.append(_pick_name(favorite_options(), id))
	return ", ".join(names) if not names.is_empty() else "A bit of everything"


## Signature moves, named after the wrestler who made them famous.
func _signature_label(id: String) -> String:
	for w in Roster.ORDER:
		if Roster.original(w)["signature"] == id:
			return "%s (%s)" % [Roster.original(w)["signature_name"].capitalize(), Roster.original(w)["tag"].capitalize()]
	return id


func _step_signature(step: int) -> void:
	var list: Array = Wrestler.SIGNATURES.keys()
	var old: String = entry["signature"]
	var next: String = list[posmod(list.find(old) + step, list.size())]
	# Keep a name they typed; otherwise it takes the move's own name.
	var old_name := ""
	for w in Roster.ORDER:
		if Roster.original(w)["signature"] == old:
			old_name = Roster.original(w)["signature_name"]
		if Roster.original(w)["signature"] == next:
			if entry.get("signature_name", "") == "" or entry["signature_name"] == old_name:
				entry["signature_name"] = Roster.original(w)["signature_name"]
	entry["signature"] = next
	_stats_changed = true
	_build_rows()  # The name field changes too.


func _finisher_label(id: String) -> String:
	var owner := ""
	for w in Roster.ORDER:
		if Roster.original(w)["finisher"] == id:
			owner = " (%s)" % Roster.original(w)["tag"].capitalize()
	return Finishers.name_of(id).capitalize() + owner


func _step_finisher(step: int) -> void:
	var list: Array = Finishers.TIMELINES.keys()
	entry["finisher"] = list[posmod(list.find(entry["finisher"]) + step, list.size())]
	_stats_changed = true


## Whose stance, walk and strikes they use (WrestlerView.STYLES).
func _style_id() -> String:
	return entry.get("style", editing if Roster.ORDER.has(editing) else "")


func _style_label() -> String:
	var id := _style_id()
	return Roster.original(id)["name"] if WrestlerView.STYLES.has(id) else "Standard"


func _step_style(step: int) -> void:
	var list: Array = [""] + Roster.ORDER
	entry["style"] = list[posmod(list.find(_style_id()) + step, list.size())]
	_stats_changed = true


## Cruiserweight, Giant...: their own versions of some moves (Archetypes).
func _step_archetype(step: int) -> void:
	var list: Array = Archetypes.ORDER
	entry["archetype"] = list[posmod(list.find(Archetypes.of(entry)) + step, list.size())]
	_stats_changed = true


## Face or heel: run-ins side with their own kind (scripts/interference.gd).
func _align() -> String:
	return "heel" if str(entry.get("align", "face")) == "heel" else "face"


func _toggle_align() -> void:
	entry["align"] = "face" if _align() == "heel" else "heel"


## The Music row goes through everyone's theme, then the songs you imported.
func _step_theme(step: int) -> void:
	var list: Array = Roster.ORDER + MyMusic.songs()
	entry["theme"] = list[posmod(list.find(entry["theme"]) + step, list.size())]
	_play_theme()


func _theme_label() -> String:
	var t: String = entry["theme"]
	if MyMusic.is_song(t):
		return "Your song: " + MyMusic.song_name(t) if FileAccess.file_exists(t) else "(Song not found)"
	return Roster.info(t)["name"] + "'s theme" if Roster.has(t) else t


func _focus_row(n: int) -> void:
	var list := _row_controls()
	if n < list.size():
		list[n].grab_focus()


func _play_theme() -> void:
	if _audio:
		var t: String = entry["theme"]
		_audio.play_music(t if MyMusic.is_song(t) else "theme_" + t, 0.3)


## "Import an MP3": pick a song on the computer or phone; it's copied into
## the game (MyMusic) and becomes their music.
func _import_song() -> void:
	_say("Pick an MP3...")
	MyMusic.pick(self, func(path: String):
		if path == "":
			_say("No song imported. Pick an MP3 (OGG and WAV work too).")
			_build_rows()
			_focus_row(1)
			return
		entry["theme"] = path
		_changed()
		_build_rows()
		_focus_row(0)
		_play_theme()
		_say("Imported \"%s\". Save to keep it as their music." % MyMusic.song_name(path)))


func _light_color_name(v: String) -> String:
	return {"": "White", "pyro": "Same as the pyro"}.get(v, v)


## Play their entrance in the arena as it is now (saved or not), then come
## back here. The editor is kept in GameSettings.creator_draft meanwhile.
func _watch_entrance() -> void:
	var e := make_entry()
	var whole: Dictionary = Roster.info(editing).duplicate(true) if editing != "" else {}
	if e.has("look"):
		whole.erase("sheets")
	whole.merge(e, true)
	whole["of"] = editing
	Roster.set_preview(whole)
	GameSettings.creator_draft = {
		"editing": editing, "entry": entry.duplicate(true), "look": look.duplicate(true), "build": build.duplicate(),
		"tab": _tab, "unsaved": _unsaved, "look_changed": _look_changed, "stats_changed": _stats_changed,
		"tag_auto": _tag_auto, "mode": GameSettings.mode, "match_type": GameSettings.match_type,
		"slots": GameSettings.slots.duplicate(), "characters": GameSettings.characters.duplicate(),
	}
	GameSettings.mode = GameSettings.Mode.VS
	GameSettings.match_type = "standard"
	GameSettings.slots = ["Human", "CPU Easy", "Off", "Off"] as Array[String]
	GameSettings.characters[0] = Roster.PREVIEW_ID
	GameSettings.characters[1] = "duke" if editing == "hank" else "hank"  # Kept out of sight.
	GameSettings.entrance_preview = true
	if _audio:
		_audio.play("ui_lock")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## Back from watching the entrance: everything as it was.
func _restore_draft() -> void:
	var d: Dictionary = GameSettings.creator_draft
	GameSettings.creator_draft = {}
	GameSettings.entrance_preview = false
	Roster.set_preview({})
	GameSettings.mode = d["mode"]
	GameSettings.match_type = d["match_type"]
	GameSettings.slots = d["slots"]
	GameSettings.characters = d["characters"]
	open(d["editing"])
	entry = d["entry"]
	look = d["look"]
	build = d["build"]
	_unsaved = d["unsaved"]
	_look_changed = d["look_changed"]
	_stats_changed = d["stats_changed"]
	_tag_auto = d["tag_auto"]
	_frames.clear()
	_show_tab(d["tab"])
	var rows := _row_controls()
	if not rows.is_empty():
		rows[-1].grab_focus()  # Back on "Watch the entrance".
	_say("That's the entrance. Save to keep it." if _unsaved else "That's the entrance.")


func _step_entrance(key: String, options: Array, step: int) -> void:
	var e: Dictionary = entry["entrance"]
	e[key] = options[posmod(options.find(e.get(key, options[0])) + step, options.size())]
	_stats_changed = true


func _changed() -> void:
	_unsaved = true
	_confirm_back = false


func _on_text(text: String, key: String) -> void:
	entry[key] = text if key != "tag" else text.to_upper()
	_changed()
	if key == "tag":
		_tag_auto = text == ""
	if key == "name":
		if _tag_auto and _tag_edit:
			_tag_edit.placeholder_text = _tag_from(text)
	_refresh()


func _set_name(text: String) -> void:
	entry["name"] = text
	if _name_edit:
		_name_edit.text = text
	if _tag_auto:
		entry["tag"] = ""
		if _tag_edit:
			_tag_edit.text = ""
			_tag_edit.placeholder_text = _tag_from(text)


## The short name over their head: the last word of the name.
static func _tag_from(full: String) -> String:
	var words := full.strip_edges().split(" ", false)
	if words.is_empty():
		return "ROOKIE"
	return words[-1].to_upper().left(10)


func _random_name() -> String:
	return "%s %s" % [FIRST_NAMES.pick_random(), LAST_NAMES.pick_random()]


func _random_look() -> Dictionary:
	var skin: Array = SKINS.slice(0, 7).pick_random()
	var hair_color: Array = HAIR_PALETTE.pick_random()[1]
	var l := {"skin": skin[1], "skin_d": skin[2], "hair": HAIRS.pick_random()[1], "hair_color": hair_color,
			"torso": BUILDS.pick_random()[1]}
	if randf() < 0.35:
		l["beard"] = hair_color
	if randf() < 0.15:
		l["mustache"] = hair_color
	if randf() < 0.3:
		l["cuffs"] = PALETTE.pick_random()[1]
	if randf() < 0.12:
		l["glasses"] = PALETTE.pick_random()[1]
	var trunks: Array = PALETTE.pick_random()[1]
	var masked := randf() < 0.15
	if not masked and randf() < 0.1:
		l["hat"] = PALETTE.pick_random()[1]
	return {"trunks": trunks, "boots": PALETTE.pick_random()[1], "mask": trunks if masked else null, "look": l}


func _randomize_look() -> void:
	look = _random_look()
	_look_dirty()
	_build_rows()


# ------------------------------------------------------------ saving

## The entry as it'll be saved (see Roster).
func make_entry() -> Dictionary:
	var e := entry.duplicate(true)
	var name: String = str(e.get("name", "")).strip_edges()
	e["name"] = name if name != "" else "Rookie"
	if str(e.get("tag", "")) == "":
		e["tag"] = _tag_from(e["name"])
	e["best"] = _best_text()
	if editing == "" or Roster.is_custom(editing) or _stats_changed:
		e.merge(_stats(), true)
		e["build"] = build.duplicate()
	var main := main_look()
	if editing == "" or Roster.is_custom(editing) or _look_changed:
		var clean := main.duplicate(true)
		e["look"] = clean
		e["alt_look"] = alt_look(clean)
	if _gear_changed or (_look_changed and gear.size() > 1):
		gear[wearing][1] = look
		var extras: Array = []
		for i in range(1, gear.size()):
			var l := Outfits.on_body(gear[i][1], main)
			l["name"] = gear[i][0]
			extras.append(l)
		e["outfits"] = extras
	e.erase("sheets")
	e.erase("id")
	return e


## Mirror matches: the other wrestler wears these. Trunks (and the mask and
## jacket) go to the opposite color; dark gear goes light and back.
static func alt_look(l: Dictionary) -> Dictionary:
	var alt := l.duplicate(true)
	alt["trunks"] = _opposite(l["trunks"])
	if l.get("mask") != null:
		alt["mask"] = _opposite(l["mask"])
	if l["look"].get("jacket"):
		alt["look"]["jacket"] = _opposite(l["look"]["jacket"])
	if l["boots"] == l["trunks"]:
		alt["boots"] = alt["trunks"]
	return alt


static func _opposite(v: Array) -> Array:
	var c := Color8(int(v[0]), int(v[1]), int(v[2]))
	if c.s < 0.25:  # Black, white or grey: flip how light it is (black -> red).
		c = Color.from_hsv(0.0, 0.75, 0.85) if c.v < 0.5 else Color.from_hsv(0.6, 0.7, 0.35)
	else:
		c.h = fposmod(c.h + 0.5, 1.0)
	return [c.r8, c.g8, c.b8, 255]


func save() -> String:
	var e := make_entry()
	if editing == "" or Roster.is_custom(editing):
		editing = Roster.save_created(editing, e)
	else:
		# Keep only what's different from the original (your names from
		# Settings > Names aren't an edit: resetting them still works).
		var edit := {}
		var original := Roster.original(editing)
		var named := CustomNames.wrestler(editing, original)
		for k in e:
			if not original.has(k) or (original[k] != e[k] and named[k] != e[k]):
				edit[k] = e[k]
		Roster.save_edit(editing, edit)
	# Draw the sheets now, so character select doesn't have to.
	if e.has("look"):
		Roster.look_texture(e["look"])
		Roster.look_texture(e["alt_look"])
	for n in range(2, Roster.outfit_count(editing)):
		Roster.outfit_sheet(editing, n)
	_refresh_choices()
	_say("Saved %s. Find them on the character select screen." % e["name"])
	_unsaved = false
	if _audio:
		_audio.play("ui_lock")
	_refresh()
	return editing


func _delete() -> void:
	if editing == "":
		return
	if not _confirm_delete:
		_confirm_delete = true
		_refresh()
		return
	var was: String = Roster.info(editing)["name"]
	var custom := Roster.is_custom(editing)
	Roster.remove(editing)
	_refresh_choices()
	_say(("Deleted %s." if custom else "%s is back to the original.") % was)
	open("" if custom else editing)
	_build_rows()


func _back() -> void:
	if _unsaved and not _confirm_back:
		_confirm_back = true
		_say("Not saved yet. Press Back again to leave without saving.")
		return
	if _audio:
		_audio.play("ui_back")
	var back_to := GameSettings.creator_return if GameSettings.creator_return != "" else menu_scene
	GameSettings.creator_return = ""
	get_tree().change_scene_to_file(back_to)


func _say(text: String) -> void:
	_status.text = text


# ------------------------------------------------------------ preview

func _frame(index: int) -> Texture2D:
	if not _frames.has(index):
		_frames[index] = ImageTexture.create_from_image(SpriteMaker.frame(look, index))
	return _frames[index]


func _show_off_pose() -> String:
	match _prop():
		"cans": return "toast"
		"snake": return "present"
		"sock": return "claw"
		"guitar": return "strum"
	var e: Dictionary = entry.get("entrance", {})
	return e["pose"] if e.get("pose", "") != "" else "taunt"


func _build_preview() -> void:
	# The preview's stage: a dark panel with a spotlight on the wrestler.
	var stage := Panel.new()
	var stage_style := StyleBoxFlat.new()
	stage_style.bg_color = Color(0.07, 0.05, 0.12, 0.88)
	stage_style.border_color = UiStyle.GOLD
	stage_style.border_width_top = 4
	stage_style.set_corner_radius_all(6)
	stage.add_theme_stylebox_override("panel", stage_style)
	stage.position = Vector2(40, 72)
	stage.size = Vector2(420, 610)
	add_child(stage)
	var spot := Panel.new()
	var spot_style := StyleBoxFlat.new()
	spot_style.bg_color = Color(1.0, 0.9, 0.7, 0.07)
	spot_style.set_corner_radius_all(180)
	spot.add_theme_stylebox_override("panel", spot_style)
	spot.position = Vector2(50, 24)
	spot.size = Vector2(320, 320)
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(spot)
	_preview = TextureRect.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_preview.position = Vector2(30, 10)
	_preview.size = Vector2(360, 360)
	stage.add_child(_preview)
	_move_preview = MovePreview.new()
	_move_preview.position = Vector2(10, 10)
	_move_preview.size = Vector2(400, 345)
	_move_preview.attacker_frame = _frame
	stage.add_child(_move_preview)
	_preview_name = _label("", 22)
	_preview_name.position = Vector2(10, 360)
	_preview_name.size = Vector2(400, 64)
	_preview_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage.add_child(_preview_name)
	var y := 432.0
	for stat in ["Power", "Speed", "Weight", "Air"]:
		var l := _label(stat, 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.position = Vector2(30, y - 5)
		stage.add_child(l)
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.1)
		back.position = Vector2(130, y)
		back.size = Vector2(220, 14)
		stage.add_child(back)
		var bar := ColorRect.new()
		bar.color = UiStyle.GOLD
		bar.position = back.position
		bar.size = Vector2(0, 14)
		stage.add_child(bar)
		_preview_bars[stat] = bar
		y += 24.0
	var buttons := HBoxContainer.new()
	buttons.position = Vector2(20, 538)
	buttons.add_theme_constant_override("separation", 10)
	stage.add_child(buttons)
	_save_button = _plain_button(buttons, "Save", func(): save(), 100)
	_delete_button = _plain_button(buttons, "Delete", _delete, 170)
	_plain_button(buttons, "Back", _back, 90)
	_hint = _label("", 14)
	_hint.modulate = Color(1, 1, 1, 0.5)
	_hint.position = Vector2(0, 586)
	_hint.size = Vector2(420, 20)
	stage.add_child(_hint)


# ------------------------------------------------------------ move preview

## Show their signature ("signature") or finisher ("finisher") on the dummy.
## `again`: from the start, even if it's already the one playing (they just
## picked another move, or the same one again).
func _preview_move(kind: String, again: bool = false) -> void:
	var timeline: Dictionary = {}
	var heading := ""
	if kind == "signature" and Signatures.TIMELINES.has(entry["signature"]):
		timeline = Signatures.TIMELINES[entry["signature"]]
		var sig_name: String = entry.get("signature_name", "")
		heading = "SIGNATURE: " + (sig_name.to_upper() if sig_name != "" else _signature_label(entry["signature"]).to_upper())
	elif kind == "finisher" and Finishers.TIMELINES.has(entry["finisher"]):
		timeline = Finishers.TIMELINES[entry["finisher"]]
		heading = "FINISHER: " + Finishers.name_of(entry["finisher"]).to_upper()
	if timeline.is_empty():
		_move_preview.stop()
		return
	if not again and _move_preview.playing() and _move_preview.show_data == timeline:
		return
	_move_preview.attacker_scale = float(SIZES[build["size"]]["scale"])
	_move_preview.play(timeline, heading)


## The Signature or Finisher row picked (by pad, keys, mouse or a tap): play
## that move. Anything else: back to posing.
func _on_focus_changed(c: Control) -> void:
	if c and c.has_meta("preview"):
		_preview_move(c.get_meta("preview"))
	elif c and c != _move_preview:
		_move_preview.stop()


# ------------------------------------------------------------ on-screen keyboard

## Type into a name box with a controller: pick letters with the d-pad and A.
func _open_keyboard(edit: LineEdit, key: String) -> void:
	_keyboard_edit = edit
	_keyboard_edit.set_meta("key", key)
	_keyboard_caps = 1 if key == "tag" else 0
	_keyboard = ColorRect.new()
	_keyboard.color = Color(0.03, 0.02, 0.06, 0.85)
	_keyboard.size = Vector2(1280, 720)
	add_child(_keyboard)
	var box := VBoxContainer.new()
	box.position = Vector2(330, 150)
	box.add_theme_constant_override("separation", 8)
	_keyboard.add_child(box)
	_keyboard_text = _label("", 30)
	_keyboard_text.custom_minimum_size = Vector2(620, 60)
	box.add_child(_keyboard_text)
	_keyboard_keys.clear()
	var grid: Array = []  # Rows of buttons, for moving between them.
	for chars in KEY_ROWS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		box.add_child(line)
		var keys: Array[Button] = []
		for ch in chars:
			var b := _plain_button(line, ch, _keyboard_type.bind(ch), 54)
			b.custom_minimum_size.y = 54
			b.set_meta("char", ch)
			keys.append(b)
			_keyboard_keys.append(b)
		grid.append(keys)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	box.add_child(last)
	var caps := _plain_button(last, "", _keyboard_case, 120)
	caps.set_meta("caps", true)
	_keyboard_keys.append(caps)
	grid.append([caps, _plain_button(last, "Space", _keyboard_type.bind(" "), 190),
			_plain_button(last, "Delete", _keyboard_delete, 120), _plain_button(last, "Done", _close_keyboard, 160)])
	var help := _label("A: type    X: delete    Y: space    B: done", 16)
	help.modulate = Color(1, 1, 1, 0.6)
	help.custom_minimum_size = Vector2(620, 30)
	box.add_child(help)
	# Up / down keep roughly the same place along the row; everything wraps.
	for r in grid.size():
		var keys: Array = grid[r]
		for i in keys.size():
			var b: Button = keys[i]
			var up: Array = grid[posmod(r - 1, grid.size())]
			var down: Array = grid[(r + 1) % grid.size()]
			b.focus_neighbor_left = b.get_path_to(keys[posmod(i - 1, keys.size())])
			b.focus_neighbor_right = b.get_path_to(keys[(i + 1) % keys.size()])
			b.focus_neighbor_top = b.get_path_to(up[int(float(i) * up.size() / keys.size())])
			b.focus_neighbor_bottom = b.get_path_to(down[int(float(i) * down.size() / keys.size())])
			b.focus_previous = b.focus_neighbor_left
			b.focus_next = b.focus_neighbor_right
	_keyboard_refresh()
	(grid[1][0] as Button).grab_focus()


func _keyboard_type(ch: String) -> void:
	var text := _keyboard_edit.text
	if text.length() >= _keyboard_edit.max_length:
		return
	_keyboard_set(text + _keyboard_char(ch))


func _keyboard_delete() -> void:
	_keyboard_set(_keyboard_edit.text.left(-1))


func _keyboard_case() -> void:
	_keyboard_caps = (_keyboard_caps + 1) % 3
	_keyboard_refresh()


## A letter as it'd be typed now.
func _keyboard_char(ch: String) -> String:
	var t := _keyboard_edit.text
	var upper := _keyboard_caps == 1 or (_keyboard_caps == 0 and (t == "" or t.ends_with(" ")))
	return ch.to_upper() if upper else ch.to_lower()


func _keyboard_set(text: String) -> void:
	_keyboard_edit.text = text
	_keyboard_edit.caret_column = text.length()
	_on_text(text, _keyboard_edit.get_meta("key"))
	if _audio:
		_audio.play("ui_move")
	_keyboard_refresh()


func _keyboard_refresh() -> void:
	var t := _keyboard_edit.text
	_keyboard_text.text = (t if t != "" else " ") + "_"
	for b in _keyboard_keys:
		if b.has_meta("char"):
			b.text = _keyboard_char(b.get_meta("char"))
		elif b.has_meta("caps"):
			b.text = ["Aa", "ABC", "abc"][_keyboard_caps]


func _close_keyboard() -> void:
	if _keyboard == null:
		return
	remove_child(_keyboard)
	_keyboard.queue_free()
	_keyboard = null
	_keyboard_keys.clear()
	_keyboard_edit.grab_focus()


# ------------------------------------------------------------ UI pieces

## A "< value >" button: press for the next value, Left / Right step through.
func _value_button(parent: Control, step: Callable, width: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func():
		step.call(1)
		if _audio:
			_audio.play("ui_move"))
	b.gui_input.connect(func(event: InputEvent):
		var s := 0
		if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
			# The stick sends a stream of these as it's pushed: step once a push.
			var dir := signi(int(event.axis_value * 2.0))
			b.accept_event()
			if dir == b.get_meta("stick", 0):
				return
			b.set_meta("stick", dir)
			s = dir
		elif event.is_action_pressed("ui_left"):
			s = -1
		elif event.is_action_pressed("ui_right"):
			s = 1
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			s = -1
		if s != 0:
			b.accept_event()
			step.call(s)
			if _audio:
				_audio.play("ui_move"))
	parent.add_child(b)
	return b


func _plain_button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
