class_name Broadcast
extends Control
## The TV look over a show's match: a title card for the show before the
## entrances, the show's bug in the corner (its name and a LIVE tag), and a
## lower third with who's in the match when the bell rings. Only on a show
## with a name (Career, or the stadium). main.gd adds it to the HUD.

const INTRO_TIME := 2.8        ## Seconds the title card is up (Enter skips it).
const LOWER_THIRD_TIME := 4.5
const BAR := Color(0.06, 0.05, 0.09, 0.92)
const RED := Color(0.85, 0.1, 0.14)

var show_title: String = ""
var subtitle: String = ""      ## Under the show's name: "Live from the TV Arena".
var matchup: String = ""       ## "HANK VS DUKE".
var details: String = ""       ## "Triple Threat  ·  for the TV title".
var _bug: Control
var _lower_third: Control  ## The lower third while it's on screen.
var _skip := false


func setup(title: String, sub: String, who: String, what: String) -> void:
	show_title = title
	subtitle = sub
	matchup = who
	details = what
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The show's title card, before anything else: the name slams in over a
## band, with LIVE and where it's from under it.
func intro() -> void:
	if show_title == "":
		return
	var card := Control.new()
	card.size = Vector2(1280, 720)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.size = Vector2(1280, 720)
	card.add_child(shade)
	var band := _slant(Vector2(0, 250), Vector2(1280, 200), BAR, 40.0)
	card.add_child(band)
	card.add_child(_slant(Vector2(0, 246), Vector2(1280, 6), UiStyle.GOLD, 40.0))
	card.add_child(_slant(Vector2(0, 448), Vector2(1280, 6), UiStyle.GOLD, 40.0))
	var name_label := _text(show_title.to_upper(), 96, UiStyle.TITLE_FONT, UiStyle.GOLD)
	name_label.position = Vector2(0, 262)
	name_label.size = Vector2(1280, 130)
	card.add_child(name_label)
	var sub := _text(subtitle.to_upper(), 26, UiStyle.BOLD_FONT, Color.WHITE)
	sub.position = Vector2(0, 392)
	sub.size = Vector2(1280, 40)
	card.add_child(sub)
	var live := _live_tag()
	live.position = Vector2(590, 200)
	card.add_child(live)
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	name_label.position.x = -300.0
	tw.parallel().tween_property(name_label, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := 0.0
	while t < INTRO_TIME and not _skip and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
	if not is_inside_tree():
		return
	var out := create_tween()
	out.tween_property(card, "modulate:a", 0.0, 0.3)
	await out.finished
	card.queue_free()
	_show_bug()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_skip = true


## The show's bug, bottom right, for the whole match.
func _show_bug() -> void:
	if _bug or show_title == "":
		return
	_bug = Control.new()
	_bug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bug.position = Vector2(1000, 626)
	add_child(_bug)
	_bug.add_child(_slant(Vector2.ZERO, Vector2(262, 40), BAR, 12.0))
	_bug.add_child(_slant(Vector2(0, 38), Vector2(262, 3), UiStyle.GOLD, 12.0))
	var live := _live_tag()
	live.position = Vector2(14, 8)
	live.scale = Vector2(0.8, 0.8)
	_bug.add_child(live)
	var name_label := _text(show_title.to_upper(), 22, UiStyle.BOLD_FONT, UiStyle.GOLD)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.position = Vector2(70, 4)
	name_label.size = Vector2(186, 32)
	name_label.clip_text = true
	_bug.add_child(name_label)


## When the bell rings: who's in it and what it is, bottom left.
func lower_third() -> void:
	_show_bug()
	if matchup == "":
		return
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(-700, 560)
	add_child(box)
	_lower_third = box
	box.add_child(_slant(Vector2.ZERO, Vector2(660, 48), BAR, 18.0))
	box.add_child(_slant(Vector2(0, 46), Vector2(660, 30), Color(UiStyle.GOLD, 0.95), 18.0))
	var who := _text(matchup.to_upper(), 30, UiStyle.TITLE_FONT, Color.WHITE)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	who.position = Vector2(40, 2)
	who.size = Vector2(600, 44)
	who.clip_text = true
	box.add_child(who)
	var what := _text(details.to_upper(), 18, UiStyle.BOLD_FONT, Color(0.08, 0.06, 0.1))
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	what.remove_theme_constant_override("outline_size")
	what.position = Vector2(34, 48)
	what.size = Vector2(600, 28)
	what.clip_text = true
	box.add_child(what)
	var tw := create_tween()
	tw.tween_property(box, "position:x", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(LOWER_THIRD_TIME)
	tw.tween_property(box, "position:x", -700.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(box.queue_free)


## Is the lower third on screen? (The match ticker sits above it meanwhile.)
func lower_third_up() -> bool:
	return _lower_third != null and is_instance_valid(_lower_third) and not _lower_third.is_queued_for_deletion()


func _live_tag() -> Control:
	var tag := Control.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := ColorRect.new()
	pill.color = RED
	pill.size = Vector2(68, 30)
	tag.add_child(pill)
	var dot := ColorRect.new()
	dot.color = Color.WHITE
	dot.size = Vector2(8, 8)
	dot.position = Vector2(8, 11)
	tag.add_child(dot)
	var word := _text("LIVE", 20, UiStyle.BOLD_FONT, Color.WHITE)
	word.remove_theme_constant_override("outline_size")
	word.position = Vector2(18, 1)
	word.size = Vector2(48, 28)
	tag.add_child(word)
	return tag


## A bar with its right end cut on a slant, TV style.
func _slant(at: Vector2, size: Vector2, color: Color, cut: float) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	p.polygon = PackedVector2Array([at, at + Vector2(size.x, 0), at + Vector2(size.x - cut, size.y), at + Vector2(0, size.y)])
	return p


func _text(text: String, font_size: int, font: Font, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l
