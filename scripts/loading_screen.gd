class_name LoadingScreen
extends CanvasLayer
## The loading screen for the slow scene changes: into a match (the venue
## gets built), back out of one, and into Career, the tournament bracket and
## Create a Wrestler. The next scene loads on a background thread
## (ResourceLoader.load_threaded_request) while this shows who's fighting (or
## a wrestler from the roster), a gameplay tip and a progress bar. It hangs
## off the root, not the old scene, so it stays up while the new scene builds
## its arena in _ready, then fades away.
##   LoadingScreen.go(self, "res://scenes/main.tscn")
##   LoadingScreen.restart(self)   # Restart Match, the next story chapter.
## It plays no sound, so the menu music carries on underneath it.

## {attack} and friends become the player's own buttons (GameSettings.CONTROLS).
const TIPS := [
	"Tap {shield} just as a strike lands to parry it: no damage, and they reel for a free hit.",
	"Hold {shield} to block strikes. Grabs go straight through a shield, though.",
	"Press {grab} right as they grab you to turn it around.",
	"Press the same button as their throw, right as it starts, to reverse it. Finishers can't be reversed.",
	"Tap {jump} for a short hop, hold it for a full jump. Air attacks off a short hop come out low and fast.",
	"Grab, then hold a direction as you pick a throw: it lands where you point.",
	"Grab, then a diagonal + {grab} whips them into that corner's turnbuckle.",
	"Push into the ropes + {jump} to springboard off them.",
	"Double-tap (or hold {run}) to run off the ropes, then {heavy} for a running lariat.",
	"Walk into a turnbuckle to climb it.",
	"Next to them: Down + {grab} to pin. Mash to kick out when it's you.",
	"A foot on the ropes breaks a pin or a hold. In a hold, push toward the ropes to crawl.",
	"In a ground hold, {attack} punches them while they're down and sets back their escape.",
	"Full meter: {heavy} for your signature. Land it and your finisher is unlocked: {finisher}, next to them.",
	"{taunt} plays to the crowd for a little meter. You're wide open while you do it.",
	"Steel chairs drop in during the match: {grab} next to one to pick it up.",
	"Hip Toss (grab, then {shield}) is the throw that wins ring-outs.",
	"The pause menu has the move list, Instant Replay and Game Speed.",
]
const FADE := 0.2
## Up at least this long (real seconds), so it doesn't just flash past.
## Headless (the tests) it's as quick as it can be.
const MIN_TIME := 1.2
## The bar: loading the files fills it to here, building the new scene the rest.
const LOADED_AT := 0.8
const LAYER := 120  ## Over everything, the pause menu (20) included.
const PICTURE := Rect2(12, 0, 24, 48)  ## The standing wrestler, in 48 px frame units.

enum Step { LOADING, BUILDING, DONE }

static var _current: LoadingScreen = null

var path := ""
var _step := Step.LOADING
var _started := 0
var _fill := 0.0         ## Where the bar is heading.
var _root: Control
var _bar: ProgressBar
var _status: Label


## Off to `scene_path`, behind the loading screen. Does nothing for "" (the
## tests blank the scene paths) or while one is already on its way.
static func go(from: Node, scene_path: String) -> void:
	if scene_path == "" or (_current != null and is_instance_valid(_current)):
		return
	var screen := LoadingScreen.new()
	screen.path = scene_path
	_current = screen
	from.get_tree().root.add_child(screen)


## The same scene again, from the top (reload_current_scene, with the screen).
static func restart(from: Node) -> void:
	var scene := from.get_tree().current_scene
	if scene == null or scene.scene_file_path == "":
		from.get_tree().reload_current_scene()
		return
	go(from, scene.scene_file_path)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_msec()
	_build()
	_root.modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(_root, "modulate:a", 1.0, FADE)
	# Extra loading threads, except in the browser (the iPhone build), which has none to spare.
	if ResourceLoader.load_threaded_request(path, "", not OS.has_feature("web")) != OK:
		_fail()


func _process(delta: float) -> void:
	if _step == Step.LOADING:
		var progress := []
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not progress.is_empty():
				_fill = maxf(_fill, float(progress[0]) * LOADED_AT)
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			_swap()
		else:
			_fail()
	# The bar slides up to where it's heading (in real time: a match runs slowed).
	var real := delta / maxf(Engine.time_scale, 0.01)
	_bar.value = move_toward(_bar.value, _fill, real * 2.0)


## Nothing gets through to the old scene (or the new one) while it's up.
func _input(_event: InputEvent) -> void:
	if _step != Step.DONE:
		get_viewport().set_input_as_handled()


## Loaded: swap the scenes over, wait out the new one's _ready, then go.
func _swap() -> void:
	_step = Step.BUILDING
	var scene: PackedScene = ResourceLoader.load_threaded_get(path)
	_fill = LOADED_AT
	_status.text = "SETTING UP THE RING..." if path == "res://scenes/main.tscn" else "ALMOST THERE..."
	# Draw that before the new scene's _ready holds everything up.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_packed(scene)
	await get_tree().process_frame  # The new scene goes in (and builds) here.
	await get_tree().process_frame
	_fill = 1.0
	var left := (0.0 if DisplayServer.get_name() == "headless" else MIN_TIME) \
			- (Time.get_ticks_msec() - _started) / 1000.0
	if left > 0.0:
		await get_tree().create_timer(left, true, false, true).timeout
	_bar.value = 1.0
	_finish()


## Couldn't load it on a thread: the plain way, then.
func _fail() -> void:
	push_warning("LoadingScreen: threaded load of %s failed, loading it the plain way." % path)
	_step = Step.BUILDING
	get_tree().change_scene_to_file(path)
	_finish()


func _finish() -> void:
	_step = Step.DONE
	_current = null
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_property(_root, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)


func _exit_tree() -> void:
	if _current == self:
		_current = null


# --- The look ---------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # No clicks through to the old scene.
	add_child(_root)
	var bg: Control = preload("res://scripts/ui_backdrop.gd").new()
	_root.add_child(bg)

	var card := _card()
	var people: Array = card["people"]
	if people.size() >= 2:  # A match: one each side, facing each other.
		_splash(people[0], Vector2(0.06, 0.1), false)
		_splash(people[1], Vector2(0.94, 0.1), true)
		var vs := _label("VS", 96, true)
		vs.add_theme_color_override("font_color", UiStyle.GOLD)
		_anchor(vs, Vector2(0.5, 0.36), Vector2(300, 120))
	elif people.size() == 1:
		_splash(people[0], Vector2(0.06, 0.1), false)

	var title := _label(card["title"], 64, true)
	_anchor(title, Vector2(0.5, 0.11), Vector2(1100, 90))
	var sub := _label(card["sub"], 28)
	sub.add_theme_color_override("font_color", UiStyle.GOLD)
	_anchor(sub, Vector2(0.5, 0.2), Vector2(1100, 40))

	# The tip, in a panel along the bottom.
	var panel := PanelContainer.new()
	_root.add_child(panel)
	_anchor(panel, Vector2(0.5, 0.75), Vector2(640, 110))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var head := Label.new()
	head.text = "TIP"
	head.theme_type_variation = &"Title"
	head.add_theme_font_size_override("font_size", 26)
	head.add_theme_color_override("font_color", UiStyle.GOLD)
	box.add_child(head)
	var tip := Label.new()
	tip.text = _fill_buttons(TIPS.pick_random())
	tip.add_theme_font_size_override("font_size", 26)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(600, 0)
	box.add_child(tip)

	# The bar, under it.
	_status = _label("LOADING...", 24)
	_status.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_anchor(_status, Vector2(0.5, 0.875), Vector2(640, 30))
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _bar_box(Color(0.05, 0.04, 0.09, 0.9), Color(1, 1, 1, 0.14)))
	_bar.add_theme_stylebox_override("fill", _bar_box(UiStyle.GOLD, Color(1.0, 0.93, 0.6)))
	_root.add_child(_bar)
	_anchor(_bar, Vector2(0.5, 0.925), Vector2(640, 18))


## What it says, and who's on it, for where we're going.
func _card() -> Dictionary:
	var gs := get_node_or_null("/root/GameSettings")
	var card := {"title": "LOADING", "sub": "", "people": [_random_wrestler()]}
	if gs == null:
		return card
	match path:
		"res://scenes/main.tscn":
			card = _match_card(gs)
		"res://scenes/career.tscn":
			card["title"] = "CAREER"
			var c: Career = gs.career
			if c and Roster.has(c.wrestler):
				card["people"] = [_person(c.wrestler, 0)]
				card["sub"] = "%s  |  %d-%d" % [c.show_name(), c.wins, c.losses]
		"res://scenes/bracket.tscn":
			card["title"] = "TOURNAMENT"
			card["sub"] = "The bracket"
		"res://scenes/creator.tscn":
			card["title"] = "CREATE A WRESTLER"
		"res://scenes/menu.tscn":
			card["title"] = "MAIN MENU"
	return card


func _match_card(gs: Node) -> Dictionary:
	var card := {"title": "VS", "sub": "", "people": []}
	match gs.mode:
		GameSettings.Mode.STORY:
			var n: int = clampi(gs.story_chapter, 1, StoryMode.CHAPTER_NAMES.size())
			card["title"] = "ROAD TO RASSLEMADNESS"
			card["sub"] = "Chapter %d: %s" % [n, StoryMode.CHAPTER_NAMES[n - 1]]
			card["people"] = [{"sheet": load(StoryMode.HERO["sheet"]), "name": StoryMode.HERO["name"]}]
			return card
		GameSettings.Mode.CAREER:
			var c: Career = gs.career
			card["title"] = c.show_name().to_upper() if c else "CAREER"
			if c:
				if Roster.has(c.wrestler):
					card["people"].append(_person(c.wrestler, 0))
				for foe in c.foes():
					if Roster.has(String(foe)):
						card["people"].append(_person(String(foe), 0))
						break
				card["sub"] = "Record %d-%d" % [c.wins, c.losses]
			return card
		GameSettings.Mode.TRAINING:
			card["title"] = "TRAINING"
		GameSettings.Mode.TOURNAMENT:
			card["title"] = "TOURNAMENT"
	var slots: Array = [0] if gs.mode == GameSettings.Mode.TRAINING else gs.active_slots()
	for i in slots:
		if card["people"].size() < 2 and Roster.has(gs.characters[i]):
			card["people"].append(_person(gs.characters[i], gs.outfits[i]))
	if gs.mode == GameSettings.Mode.VS:
		var kind := String(GameSettings.MATCH_NAMES.get(gs.match_type, "Singles"))
		card["title"] = ("SINGLES" if gs.match_type == "standard" else kind.to_upper()) + " MATCH"
	var venue := String(gs.venue)
	if venue != "random" and Venue.get_info(venue).has("name"):
		card["sub"] = Venue.get_info(venue)["name"]
	return card


func _person(id: String, outfit: int) -> Dictionary:
	return {"sheet": Roster.outfit_portrait(id, outfit), "name": String(Roster.info(id).get("name", id))}


## Someone from the built-in roster (made ones can take a while to draw).
func _random_wrestler() -> Dictionary:
	var ids := Roster.ids().filter(func(id): return not Roster.is_custom(id))
	if ids.is_empty():
		return {}
	return _person(ids.pick_random(), 0)


## A wrestler, big, standing at `at` (0-1 of the screen, their top corner).
func _splash(person: Dictionary, at: Vector2, right: bool) -> void:
	if person.is_empty() or person.get("sheet") == null:
		return
	var sheet: Texture2D = person["sheet"]
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	var full := WrestlerView.frame_region(sheet, 0)
	var s := full.size.x / 48.0
	frame.region = Rect2(full.position + PICTURE.position * s, PICTURE.size * s)
	var rect := TextureRect.new()
	rect.texture = frame
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.flip_h = right
	rect.modulate = Color(1, 1, 1, 0.95)
	_root.add_child(rect)
	var dims := Vector2(180, 360)
	rect.anchor_left = at.x
	rect.anchor_right = at.x
	rect.anchor_top = at.y
	rect.anchor_bottom = at.y
	rect.offset_left = -dims.x if right else 0.0
	rect.offset_right = 0.0 if right else dims.x
	rect.offset_top = 40.0
	rect.offset_bottom = 40.0 + dims.y
	# Their name under them.
	var tag := _label(String(person.get("name", "")).to_upper(), 30, true)
	tag.anchor_left = at.x
	tag.anchor_right = at.x
	tag.anchor_top = at.y
	tag.anchor_bottom = at.y
	tag.offset_left = rect.offset_left - 20.0
	tag.offset_right = rect.offset_right + 20.0
	tag.offset_top = rect.offset_bottom + 4.0
	tag.offset_bottom = rect.offset_bottom + 48.0


## A centred label (added to the screen).
func _label(text: String, font_size: int, title := false) -> Label:
	var l := Label.new()
	l.text = text
	if title:
		l.theme_type_variation = &"Title"
	l.add_theme_font_size_override("font_size", font_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


## Centres `c` (already on the screen) on `at` (0-1 of the screen), `dims` big.
func _anchor(c: Control, at: Vector2, dims: Vector2) -> void:
	c.anchor_left = at.x
	c.anchor_right = at.x
	c.anchor_top = at.y
	c.anchor_bottom = at.y
	c.offset_left = -dims.x / 2.0
	c.offset_right = dims.x / 2.0
	c.offset_top = -dims.y / 2.0
	c.offset_bottom = dims.y / 2.0


func _bar_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(2)
	b.set_corner_radius_all(3)
	b.skew = Vector2(UiStyle.SKEW, 0)
	return b


## "{grab}" -> "Grab [K]", or the pad's button when one is plugged in (just
## "Grab" on a phone, which has no keys).
func _fill_buttons(text: String) -> String:
	var gs := get_node_or_null("/root/GameSettings")
	if gs == null:
		return text
	var pad := not Input.get_connected_joypads().is_empty()
	var phone := not pad and OS.has_feature("mobile")
	for c in gs.CONTROLS:
		var name: String = gs.CONTROLS[c]
		if not phone:
			var b: String = gs.pad_names(0, c) if pad else gs.key_names(0, c)
			name = "%s [%s]" % [name, b.get_slice(" / ", 0)]
		text = text.replace("{%s}" % c, name)
	return text
