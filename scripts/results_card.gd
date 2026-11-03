class_name ResultsCard
extends Control
## The card that slides up when a match ends: the winner, how they won,
## any title change, the match time and its star rating, then (in Vs)
## Rematch / Change Wrestlers / Main Menu. Tournament and Career show it
## while they wait to move on, with a line saying what's next.
## main.gd makes one in _end_match and friends; it sits in the HUD layer.

const SIZE := Vector2(780, 260)
const TOP := 408.0               ## Where the card sits (the ring stays in view above it).
const DELAY := 0.8               ## Seconds before it slides up: the finish gets its moment first.
const FOCUS_DELAY := 1.6         ## ...and before the buttons take a pad press (players mash after the bell).

var main: Node
var winners: Array = []          ## The winner, and their partner in a tag match.
var who := ""                    ## "SUNNY", or the team's name.
var how := ""                    ## "WINS BY PINFALL"...
var title_line := ""             ## "AND THE NEW WORLD HEAVYWEIGHT CHAMPION", or "".
var footer := ""                 ## Tournament / Career: what happens next.
var with_buttons := false        ## Vs: Rematch, Change Wrestlers, Main Menu.

var _panel: PanelContainer
var _first_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	modulate.a = 0.0
	_panel.position.y = TOP + 60.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.35).set_delay(DELAY)
	tween.tween_property(_panel, "position:y", TOP, 0.35).set_delay(DELAY) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _first_button:
		get_tree().create_timer(FOCUS_DELAY, false).timeout.connect(func():
			if is_inside_tree() and not get_tree().paused:
				_first_button.grab_focus())


func _build() -> void:
	# The bottom of the screen darkens so the card reads over the crowd.
	var shade := _Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.card(_team_color()))
	_panel.position = Vector2((1280.0 - SIZE.x) / 2.0, TOP)
	_panel.size = SIZE
	_panel.custom_minimum_size = SIZE
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	margin.add_child(row)

	# The winner (and partner), standing, on a spotlight.
	var pics := HBoxContainer.new()
	pics.add_theme_constant_override("separation", -18)
	pics.custom_minimum_size = Vector2(150, 0)
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(pics)
	for w in winners.slice(0, 2):
		if (w as Wrestler).sprite_sheet:
			var dims := Vector2(100, 200) if winners.size() == 1 else Vector2(86, 172)
			pics.add_child(UiStyle.picture(UiStyle.portrait(w.sprite_sheet), dims))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var tag := _label("WINNER" if winners.size() <= 1 else "WINNERS", 18, UiStyle.GOLD)
	if how.begins_with("IS "):  # Career: "IS ELIMINATED" (you're out, it goes on without you).
		tag.text = "RESULT"
	col.add_child(tag)
	var name_label := _label(who, 44 if who.length() <= 18 else 34)
	name_label.theme_type_variation = &"Title"
	col.add_child(name_label)
	col.add_child(_label(how, 26))
	if title_line != "":
		col.add_child(_label(title_line, 22, UiStyle.GOLD))
	col.add_child(_label(_details(), 18, UiStyle.TEXT_DIM))
	if main.rating:
		col.add_child(_stars_row())
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	if footer != "":
		col.add_child(_label(footer, 20, UiStyle.GOLD))
	if with_buttons:
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 12)
		col.add_child(buttons)
		_first_button = _button(buttons, "Rematch", func(): LoadingScreen.restart(self))
		_button(buttons, "Change Wrestlers", func():
			Engine.time_scale = 1.0
			get_tree().change_scene_to_file(main.select_scene))
		_button(buttons, "Main Menu", func(): LoadingScreen.go(self, main.menu_scene))
		var hint := _label("R: rematch     Esc: pause", 15, UiStyle.TEXT_DIM)
		col.add_child(hint)


## "Standard  ·  3:42" (and the venue's show, when there is one).
func _details() -> String:
	var parts: Array[String] = [String(GameSettings.MATCH_NAMES.get(main.match_type, main.match_type))]
	var seconds := int(main.match_time)
	parts.append("%d:%02d" % [seconds / 60, seconds % 60])
	if main.show_title != "":
		parts.append(main.show_title)
	return "   ·   ".join(parts)


## The star rating and the best moments, from scripts/match_rating.gd.
func _stars_row() -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var stars := _Stars.new()
	stars.stars = main.rating.final_stars()
	stars.custom_minimum_size = Vector2(5 * 30.0, 30)
	line.add_child(stars)
	var notes: Array = main.rating.highlights.slice(0, 3)
	var text := MatchRating.stars_text(stars.stars)
	if not notes.is_empty():
		text += "     " + "  ·  ".join(notes)
	var label := _label(text, 17, UiStyle.TEXT)
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	return line


func _team_color() -> Color:
	if winners.is_empty():
		return UiStyle.GOLD
	var w: Wrestler = winners[0]
	return w.body_color.lightened(0.15) if main._teams() else UiStyle.GOLD


func _label(text: String, font_size: int, color := UiStyle.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 44)
	b.add_theme_font_size_override("font_size", 22)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(action)
	parent.add_child(b)
	return b


class _Shade extends Control:
	func _draw() -> void:
		var clear := Color(0, 0, 0, 0)
		var dark := Color(0.02, 0.01, 0.05, 0.75)
		draw_polygon(PackedVector2Array([Vector2(0, 330), Vector2(1280, 330), Vector2(1280, 720), Vector2(0, 720)]),
				PackedColorArray([clear, clear, dark, dark]))


class _Stars extends Control:
	var stars: float = 0.0

	func _draw() -> void:
		for i in 5:
			MatchRating.draw_star(self, Vector2(30.0 * (i + 0.5), 15.0), 14.0, clampf(stars - i, 0.0, 1.0))
