extends Control
## Ring & Belts (title menu): design your own ring and the five title belts.
##
## Ring: turn your ring on, then pick a color for each part (RingDesign.PARTS)
## and the writing on the front of the apron. A drawing of the ring on the
## right shows it as you go.
## Belts: pick a belt, then its plate's shape and the colors of its strap,
## plate, stone and stitching (Titles.design()). The belt is shown big, and
## round a wrestler's waist the way a champion wears it.
## Left and right (or pressing a row) step through the colors. Everything
## saves straight away.

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"

const ROW_W := 520.0
const PREVIEW := Rect2(640, 120, 580, 430)
const WEARER := "hank"  ## Who models the belts.

var tab := "ring"
var belt := "world"
var _rows: VBoxContainer
var _preview: Control
var _hint: Label
var _tab_buttons := {}
var _text_edit: LineEdit
var _belt_big: TextureRect
var _belt_worn: TextureRect


func _ready() -> void:
	var title := _label("RING & BELTS", 42)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 50)
	add_child(title)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(60, 76)
	tabs.add_theme_constant_override("separation", 12)
	add_child(tabs)
	for t in [["ring", "Ring"], ["belts", "Belts"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(200, 46)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(_show.bind(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	var panel := Panel.new()
	panel.position = PREVIEW.position - Vector2(10, 10)
	panel.size = PREVIEW.size + Vector2(20, 20)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_preview = RingPreview.new()
	_preview.position = PREVIEW.position
	_preview.size = PREVIEW.size
	add_child(_preview)
	_belt_big = _texture_rect(Rect2(PREVIEW.position + Vector2(40, 30), Vector2(500, 200)))
	_belt_worn = _texture_rect(Rect2(PREVIEW.position + Vector2(190, 210), Vector2(200, 200)))
	_rows = VBoxContainer.new()
	_rows.position = Vector2(60, 134)
	_rows.add_theme_constant_override("separation", 4)
	add_child(_rows)
	_hint = _label("Left and right change a color. Everything saves as you go.", 18)
	_hint.modulate = Color(1, 1, 1, 0.7)
	_hint.position = Vector2(PREVIEW.position.x, 572)
	_hint.size = Vector2(PREVIEW.size.x, 30)
	add_child(_hint)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(220, 50)
	back.add_theme_font_size_override("font_size", 24)
	back.position = Vector2(PREVIEW.get_center().x - 110, 630)
	back.pressed.connect(_back)
	add_child(back)
	_show("ring")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


func _back() -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play("ui_back")
	if menu_scene != "":  # Empty in tests.
		get_tree().change_scene_to_file(menu_scene)


func _show(which: String) -> void:
	tab = which
	for t in _tab_buttons:
		(_tab_buttons[t] as Button).button_pressed = t == tab
	_build_rows()


func _build_rows(focus := 0) -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_text_edit = null
	if tab == "ring":
		_row("Use My Ring", func(): return "On" if RingDesign.is_on() else "Off (each venue's own)",
				func(_step): RingDesign.set_on(not RingDesign.is_on()))
		for part in RingDesign.PART_ORDER:
			_row(RingDesign.PARTS[part][0], func(): return RingDesign.pick(part),
					func(step): RingDesign.cycle(part, step))
		_text_edit = LineEdit.new()
		_text_edit.placeholder_text = "Apron writing (the show's name if empty)"
		_text_edit.text = RingDesign.text
		_text_edit.max_length = RingDesign.MAX_TEXT
		_text_edit.custom_minimum_size = Vector2(ROW_W, 37)
		_text_edit.add_theme_font_size_override("font_size", 20)
		_text_edit.text_changed.connect(func(t: String):
			RingDesign.set_text(t)
			_preview.queue_redraw())
		_rows.add_child(_text_edit)
		_row("Reset the Ring", func(): return "", func(_step): RingDesign.reset())
	else:
		_row("Belt", func(): return Titles.SHORT[belt],
				func(step): belt = Titles.BELTS[posmod(Titles.BELTS.find(belt) + step, Titles.BELTS.size())])
		_row("Plate Shape", func(): return Titles.STYLE_NAMES[Titles.style_of(belt)],
				func(step): Titles.cycle_design(belt, "style", step))
		for part in Titles.DESIGN_PARTS:
			_row(Titles.DESIGN_NAMES[part], _belt_pick.bind(part), func(step): Titles.cycle_design(belt, part, step))
		_row("Reset This Belt", func(): return "", func(_step): Titles.reset_design(belt))
	_refresh()
	var rows := _rows.get_children()
	if not rows.is_empty():
		(rows[clampi(focus, 0, rows.size() - 1)] as Control).grab_focus()


func _belt_pick(part: String) -> String:
	var pick := Titles.design_pick(belt, part)
	return pick if pick != "" else "The belt's own"


## A row: its name and value on a button; pressing (or right) steps it on,
## left steps it back.
func _row(name_text: String, value: Callable, change: Callable) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(ROW_W, 37)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 20)
	b.set_meta("name", name_text)
	b.set_meta("value", value)
	var step := func(dir: int):
		change.call(dir)
		var audio := get_node_or_null("/root/Audio")
		if audio:
			audio.play("ui_move")
		_refresh()
	b.pressed.connect(step.bind(1))
	b.gui_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_left"):
			step.call(-1)
			b.accept_event()
		elif event.is_action_pressed("ui_right"):
			step.call(1)
			b.accept_event())
	_rows.add_child(b)


func _refresh() -> void:
	for c in _rows.get_children():
		if c is Button and c.has_meta("value"):
			var v := str((c.get_meta("value") as Callable).call())
			c.text = "%s%s" % [c.get_meta("name"), ("   <  %s  >" % v) if v != "" else ""]
	if _text_edit and _text_edit.text != RingDesign.text:
		_text_edit.text = RingDesign.text
	_preview.visible = tab == "ring"
	_preview.queue_redraw()
	_belt_big.visible = tab == "belts"
	_belt_worn.visible = tab == "belts"
	if tab == "belts":
		_belt_big.texture = Titles.held_texture(belt)
		var look := Roster.look_of(WEARER)
		if look.get("look") == null:
			look["look"] = {}
		look["look"]["belt"] = belt
		_belt_worn.texture = ImageTexture.create_from_image(SpriteMaker.frame(look, 0))


func _texture_rect(r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.position = r.position
	t.size = r.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	return l


## The ring from the front, a little from above: the mat, the posts and
## pads, the ropes and the apron with its writing, in your colors.
class RingPreview extends Control:
	func _draw() -> void:
		var on := RingDesign.is_on()
		var c := func(part: String, _own: Color) -> Color: return RingDesign.color_named(RingDesign.pick(part))
		var w := size.x
		var mat_top := 120.0
		var mat_front := 250.0
		var inset := 70.0
		# The mat: narrower at the back.
		draw_colored_polygon(PackedVector2Array([Vector2(inset + 40, mat_top), Vector2(w - inset - 40, mat_top),
				Vector2(w - inset, mat_front), Vector2(inset, mat_front)]), c.call("mat", Color(0.7, 0.7, 0.75)))
		# The apron, its trim and the writing.
		var apron := Rect2(inset, mat_front, w - inset * 2.0, 120)
		draw_rect(apron, c.call("apron", Color(0.45, 0.12, 0.18)))
		var trim: Color = c.call("trim", Color(0.95, 0.75, 0.2))
		draw_rect(Rect2(apron.position, Vector2(apron.size.x, 6)), trim)
		draw_rect(Rect2(apron.position + Vector2(0, apron.size.y - 6), Vector2(apron.size.x, 6)), trim)
		var text := RingDesign.text if RingDesign.text != "" else "THE SHOW'S NAME"
		var font: Font = UiStyle.TITLE_FONT
		var fs := 40
		var tw := font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(apron.get_center().x - tw / 2.0, apron.get_center().y + fs * 0.35), text.to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c.call("writing", Color(0.98, 0.9, 0.6)))
		# Posts and pads, back then front, and the three ropes between them.
		var posts: Color = c.call("posts", Color(0.3, 0.3, 0.35))
		var pads: Color = c.call("pads", Color(0.95, 0.75, 0.2))
		var own_ropes := [Color(0.85, 0.15, 0.2), Color(0.95, 0.95, 0.95), Color(0.2, 0.3, 0.85)]
		for back in [true, false]:
			var y: float = mat_top if back else mat_front
			var x0: float = inset + 40 if back else inset
			var x1: float = w - inset - 40 if back else w - inset
			var h: float = 80.0 if back else 100.0
			for i in 3:
				var ry := y - h * (0.3 + 0.32 * i)
				draw_line(Vector2(x0, ry), Vector2(x1, ry), c.call(RingDesign.ROPES[i], own_ropes[i]), 3.0 if back else 5.0)
			for x in [x0, x1]:
				draw_rect(Rect2(x - 5, y - h - 6, 10, h + 6), posts)
				draw_rect(Rect2(x - 9, y - h - 10, 18, 16), pads)
		if not on:
			var note := "Turn on Use My Ring to use these colors in your matches."
			var nw := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string(get_theme_default_font(), Vector2(w / 2.0 - nw / 2.0, 410), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.7))
