extends Control
## Career mode's screen. With no career yet: pick one of the wrestlers you
## made (or go and make one), and how good the opponents are. With one: the
## year's twelve shows, how each went, and "FIGHT!" for this month's.
## main.tscn comes back here after each match.

@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var creator_scene: String = "res://scenes/creator.tscn"

const BOX := Vector2(280, 110)
const GOLD := Color(1.0, 0.8, 0.25)
const WIN := Color(0.4, 0.9, 0.45)
const LOSS := Color(1.0, 0.4, 0.35)

var career: Career
var _status: Label
var _buttons: HBoxContainer
var _level: String = "normal"
var _level_button: Button
var _retire_button: Button
var _confirm_retire := false
var _audio: Node


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio")
	career = Career.load_saved()
	GameSettings.career = career
	var title := _label("CAREER", 44)
	title.position = Vector2(0, 18)
	title.size = Vector2(1280, 56)
	add_child(title)
	_status = _label("", 22)
	_status.position = Vector2(0, 590)
	_status.size = Vector2(1280, 34)
	add_child(_status)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.position = Vector2(0, 640)
	_buttons.size = Vector2(1280, 52)
	_buttons.add_theme_constant_override("separation", 20)
	add_child(_buttons)
	if career:
		_show_calendar()
	else:
		_show_new()
	if _audio:
		_audio.play_music("theme_menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_quit()


# --- A new career ---

func _show_new() -> void:
	var sub := _label("Pick your wrestler. Your career starts in %s." % Career.month_name(Career.START_MONTH), 20)
	sub.modulate = Color(1, 1, 1, 0.65)
	sub.position = Vector2(0, 70)
	sub.size = Vector2(1280, 30)
	add_child(sub)
	var mine: Array = Roster.ids().filter(func(id): return Roster.is_custom(id))
	var scroll := ScrollContainer.new()  # Room for two rows; scroll for more.
	scroll.position = Vector2(60, 120)
	scroll.size = Vector2(1180, 450)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)
	var first: Button = null
	for id in mine:
		var b := Button.new()
		b.text = Roster.info(id)["name"]
		b.icon = _portrait(id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(275, 210)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_start.bind(id))
		grid.add_child(b)
		if first == null:
			first = b
	if mine.is_empty():
		_status.text = "You haven't made a wrestler yet. Create one, then come back here."
	else:
		_status.text = "Over the Top is in February, Rasslemadness in April, Cash Grab in October."
	var create := _button("Create a Wrestler", _create)
	_level_button = _button("", _cycle_level)
	_refresh_level()
	_button("Back", _quit)
	# The newest wrestler is the one you most likely just made.
	if not mine.is_empty():
		(grid.get_child(grid.get_child_count() - 1) as Button).grab_focus()
	else:
		create.grab_focus()


func _cycle_level() -> void:
	_level = Career.LEVELS[(Career.LEVELS.find(_level) + 1) % Career.LEVELS.size()]
	_refresh_level()
	if _audio:
		_audio.play("ui_move")


func _refresh_level() -> void:
	_level_button.text = "Opponents: %s" % _level.capitalize()


func _create() -> void:
	GameSettings.creator_return = scene_file_path
	if _audio:
		_audio.play("ui_lock")
	get_tree().change_scene_to_file(creator_scene)


func _start(id: String) -> void:
	career = Career.create(id, _level)
	career.save()
	GameSettings.career = career
	if _audio:
		_audio.play("ui_lock")
	get_tree().reload_current_scene()


# --- The calendar ---

func _show_calendar() -> void:
	var sub := _label("%s   ·   Year %d   ·   Record %d-%d" % [Roster.info(career.wrestler)["name"], career.year,
			career.wins, career.losses], 22)
	sub.modulate = Color(1, 1, 1, 0.8)
	sub.position = Vector2(0, 70)
	sub.size = Vector2(1280, 30)
	add_child(sub)
	var face := TextureRect.new()
	face.texture = _portrait(career.wrestler)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	face.size = Vector2(96, 96)
	face.position = Vector2(40, 10)
	add_child(face)
	for m in range(1, 13):
		_month_box(m)
	var ppv := career.show()
	_status.text = "%s:   %s   ·   %s   ·   %s" % [Career.month_name(career.month), ppv["name"],
			GameSettings.MATCH_NAMES.get(ppv["match"], ppv["match"]), career.card_line()]
	var fight := _button("FIGHT!", _fight)
	_retire_button = _button("Retire", _retire)
	_button("Main menu", _quit)
	fight.grab_focus()


## One box per month, three rows of four: the show, its match, and how it went.
func _month_box(m: int) -> void:
	var ppv: Dictionary = Career.SHOWS[m - 1]
	var box := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(5)
	style.border_color = Color(1, 1, 1, 0.15)
	var now := m == career.month
	var result: Variant = career.result_for(m)
	if now:
		style.border_color = GOLD
		style.set_border_width_all(4)
	elif result != null:
		style.border_color = (WIN if result else LOSS).darkened(0.3)
	box.add_theme_stylebox_override("panel", style)
	box.size = BOX
	box.position = Vector2(50 + ((m - 1) % 4) * (BOX.x + 20), 130 + ((m - 1) / 4) * (BOX.y + 24))
	add_child(box)
	var month := _label(Career.month_name(m).to_upper(), 15)
	month.modulate = Color(1, 1, 1, 0.55)
	month.position = Vector2(0, 10)
	month.size = Vector2(BOX.x, 20)
	box.add_child(month)
	var name_label := _label(ppv["name"], 22)
	name_label.position = Vector2(0, 36)
	name_label.size = Vector2(BOX.x, 30)
	if now:
		name_label.add_theme_color_override("font_color", GOLD)
	box.add_child(name_label)
	var line: String = GameSettings.MATCH_NAMES.get(ppv["match"], ppv["match"])
	if result != null:
		line += "   ·   " + ("WON" if result else "LOST")
	elif now:
		line += "   ·   NEXT"
	var info := _label(line, 16)
	info.position = Vector2(0, 76)
	info.size = Vector2(BOX.x, 22)
	if result != null:
		info.add_theme_color_override("font_color", WIN if result else LOSS)
	box.add_child(info)
	if now:
		var tween := create_tween().set_loops()
		tween.tween_property(box, "modulate", Color(1.25, 1.15, 0.9), 0.5)
		tween.tween_property(box, "modulate", Color.WHITE, 0.5)


func _fight() -> void:
	GameSettings.mode = GameSettings.Mode.CAREER
	GameSettings.career = career
	GameSettings.slots[0] = "Human"  # You're Player 1, on the first controller.
	GameSettings.apply_pad_mapping()
	GameSettings.entrance_pending = true
	if _audio:
		_audio.play("ui_lock")
	if match_scene != "":  # Empty in tests.
		get_tree().change_scene_to_file(match_scene)


## Press twice: it deletes the save.
func _retire() -> void:
	if not _confirm_retire:
		_confirm_retire = true
		_retire_button.text = "Sure? Press again"
		return
	Career.delete_saved()
	GameSettings.career = null
	get_tree().reload_current_scene()


func _quit() -> void:
	GameSettings.career = null
	GameSettings.mode = GameSettings.Mode.VS
	if _audio:
		_audio.play("ui_back")
	get_tree().change_scene_to_file(menu_scene)


# --- Building the UI in code (like the bracket) ---

## Their first frame (standing), for a portrait.
func _portrait(id: String) -> Texture2D:
	var frame := AtlasTexture.new()
	frame.atlas = Roster.sheet(id)
	frame.region = Rect2(0, 0, 48, 48)
	return frame


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 50)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	_buttons.add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
