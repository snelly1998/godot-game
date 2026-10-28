extends Control
## Highlights: the instant replays you saved (and the big moments that saved
## themselves), to watch again from the menu. Pick one to play it, with the
## same buttons as the instant replay: scrub, slow motion, cameras.
## See scripts/highlight_store.gd for where they're kept.

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"

var _ui: Control
var _list: VBoxContainer
var _scroll: ScrollContainer
var _empty: Label
var _auto_button: Button
var _back_button: Button
var _stage: Node3D = null    ## The highlight playing (a copy of its arena).
var _replay: Replay = null
var _watched_id: String = ""


func _ready() -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	var title := _label("HIGHLIGHTS", 42)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 50)
	_ui.add_child(title)
	var back := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.12, 0.85)
	style.border_color = UiStyle.GOLD
	style.border_width_top = 4
	style.set_corner_radius_all(6)
	back.add_theme_stylebox_override("panel", style)
	back.position = Vector2(206, 80)
	back.size = Vector2(868, 490)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(back)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(220, 94)
	_scroll.size = Vector2(840, 462)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_ui.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.custom_minimum_size = Vector2(820, 0)
	_scroll.add_child(_list)
	_empty = _label("No highlights yet.\n\nPause a match, pick Instant Replay and press Save Highlight.\nFinishers and table spots save themselves too.", 22)
	_empty.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_empty.position = Vector2(220, 220)
	_empty.size = Vector2(840, 200)
	_ui.add_child(_empty)

	_auto_button = _button("", func():
		HighlightStore.set_auto_save(not HighlightStore.auto_save())
		_refresh_auto())
	_auto_button.position = Vector2(300, 590)
	_auto_button.size = Vector2(440, 50)
	_ui.add_child(_auto_button)
	_back_button = _button("Back", _back)
	_back_button.position = Vector2(760, 590)
	_back_button.size = Vector2(220, 50)
	_ui.add_child(_back_button)
	_refresh_auto()
	_fill()


func _refresh_auto() -> void:
	_auto_button.text = "Save Big Moments by Themselves: " + ("On" if HighlightStore.auto_save() else "Off")


## One row per highlight: watch it, or delete it.
func _fill(focus_id: String = "") -> void:
	for c in _list.get_children():
		c.queue_free()
	var clips := HighlightStore.list()
	_empty.visible = clips.is_empty()
	var first: Button = null
	var focus: Button = null
	for info in clips:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_list.add_child(row)
		var watch := _button("", _watch.bind(info["id"]))
		watch.text = "%s\n%s  ·  %s  ·  %.0f s%s" % [info.get("title", "Highlight"), info.get("match", ""),
				info.get("date", ""), info.get("length", 0.0), "" if not info.get("auto", false) else "  ·  Saved itself"]
		watch.alignment = HORIZONTAL_ALIGNMENT_LEFT
		watch.custom_minimum_size = Vector2(680, 66)
		watch.add_theme_font_size_override("font_size", 19)
		watch.set_meta("id", info["id"])
		row.add_child(watch)
		var del := _button("Delete", func(): pass)
		del.custom_minimum_size = Vector2(130, 66)
		del.pressed.connect(_delete.bind(info["id"], del))
		row.add_child(del)
		if first == null:
			first = watch
		if info["id"] == focus_id:
			focus = watch
	_link_focus.call_deferred()
	var target: Button = focus if focus else (first if first else _back_button)
	target.grab_focus.call_deferred()


## The list's last row goes down to the buttons at the bottom.
func _link_focus() -> void:
	var rows := _list.get_children().filter(func(r): return not r.is_queued_for_deletion())
	if rows.is_empty():
		_auto_button.focus_neighbor_top = NodePath()
		return
	var last: Control = rows[-1].get_child(0)
	last.focus_neighbor_bottom = _auto_button.get_path()
	rows[-1].get_child(1).focus_neighbor_bottom = _back_button.get_path()
	_auto_button.focus_neighbor_top = last.get_path()
	_back_button.focus_neighbor_top = last.get_path()


## Press Delete twice: once to make sure.
func _delete(id: String, button: Button) -> void:
	if button.text != "Sure?":
		button.text = "Sure?"
		return
	HighlightStore.delete(id)
	_fill()


func _watch(id: String) -> void:
	var stage := HighlightStore.load_stage(id)
	if stage == null:
		_empty.text = "That highlight couldn't be loaded."
		_empty.show()
		return
	_watched_id = id
	_stage = stage
	add_child(_stage)
	_replay = Replay.new()
	_replay.setup_clip(_stage)
	add_child(_replay)
	_ui.hide()
	$Background.hide()
	_replay.start(_stop_watching)


## Back from a highlight: to the list, on the one you watched.
func _stop_watching() -> void:
	_replay.queue_free()
	_stage.queue_free()
	_replay = null
	_stage = null
	_ui.show()
	$Background.show()
	_fill(_watched_id)


func _unhandled_input(event: InputEvent) -> void:
	if _replay == null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(action)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
