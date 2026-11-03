extends Control
## Career mode's screen. With no career yet: pick one of the wrestlers you
## made (or go and make one), and how good the opponents are. With one:
## your popularity, the belts, the year's twelve big shows and how the TV
## match and the show went each month, your rival, manager and partner,
## what's happened since the last match, and the next match: play it
## ("FIGHT!") or sim it. A choice that comes up has to be answered first.
## main.tscn comes back here after each match.

@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var creator_scene: String = "res://scenes/creator.tscn"
@export_file("*.tscn") var cutscene_scene: String = "res://scenes/career_cutscene.tscn"  ## Storyline scenes play backstage ("" for the old card).

const BOX := Vector2(280, 78)
const BACKDROP := preload("res://scripts/ui_backdrop.gd")
const GOLD := Color(1.0, 0.8, 0.25)
const WIN := Color(0.4, 0.9, 0.45)
const LOSS := Color(1.0, 0.4, 0.35)

var career: Career
var _status: Label
var _buttons: HBoxContainer
var _level: String = "normal"
var _level_button: Button
var _age: int = Career.START_AGE
var _age_button: Button
var _retire_button: Button
var _confirm_retire := false
var _overlay_open := false
var _audio: Node


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio")
	career = Career.load_saved()
	GameSettings.career = career
	if career and career.retiring and career.scene.is_empty():
		_status = _label("", 22)
		add_child(_status)
		_buttons = HBoxContainer.new()
		add_child(_buttons)
		_show_retirement(career.retire())  # The farewell tour's over.
		GameSettings.career = null
		return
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
		_play_pending_scenes()
	else:
		_show_new()
	if _audio:
		_audio.play_menu_music()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _overlay_open and career:
			get_tree().reload_current_scene()  # Back to the calendar.
		else:
			_quit()


# --- A new career ---

func _show_new() -> void:
	var title := _label("CAREER", 44)
	title.position = Vector2(0, 18)
	title.size = Vector2(1280, 56)
	add_child(title)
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
		_status.text = "Over the Top is in February, the Massive Show in April, Cash Grab in October."
	var create := _button("Create a Wrestler", _create)
	_level_button = _button("", _cycle_level)
	_refresh_level()
	_age_button = _button("", _cycle_age)
	_refresh_age()
	if not Career.hall_of_fame().is_empty():
		_button("Hall of Fame", _show_hall)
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


func _cycle_age() -> void:
	_age = Career.START_AGES[(Career.START_AGES.find(_age) + 1) % Career.START_AGES.size()]
	_refresh_age()
	if _audio:
		_audio.play("ui_move")


func _refresh_age() -> void:
	_age_button.text = "Starting age: %d" % _age


func _create() -> void:
	GameSettings.creator_return = scene_file_path
	if _audio:
		_audio.play("ui_lock")
	LoadingScreen.go(self, creator_scene)


func _start(id: String) -> void:
	career = Career.create(id, _level, _age)
	career.save()
	GameSettings.career = career
	if _audio:
		_audio.play("ui_lock")
	get_tree().reload_current_scene()


# --- The calendar ---

func _show_calendar() -> void:
	var face := TextureRect.new()
	face.texture = _portrait(career.wrestler, Titles.belt_of(career.wrestler, career.belts))
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	face.size = Vector2(110, 110)
	face.position = Vector2(30, 6)
	add_child(face)
	var name_label := _label(Career.name_of(career.wrestler).to_upper(), 34)
	name_label.position = Vector2(0, 8)
	name_label.size = Vector2(1280, 44)
	add_child(name_label)
	var sub := _label("%s   ·   %s   ·   Year %d   ·   Age %d   ·   Record %d-%d   ·   Popularity %d   ·   %s" % [
			career.alignment.capitalize(), career.spot(), career.year, career.age, career.wins, career.losses,
			career.popularity, Career.money_text(career.money)], 19)
	sub.modulate = Color(1, 1, 1, 0.8)
	sub.position = Vector2(0, 52)
	sub.size = Vector2(1280, 26)
	add_child(sub)
	var bar := ColorRect.new()  # Popularity.
	bar.color = Color(1, 1, 1, 0.12)
	bar.position = Vector2(440, 82)
	bar.size = Vector2(400, 8)
	add_child(bar)
	var fill := ColorRect.new()
	fill.color = GOLD
	fill.size = Vector2(400.0 * career.popularity / 100.0, 8)
	bar.add_child(fill)
	# The belts, each with its champion (in gold when it's you).
	var belt_line := HBoxContainer.new()
	belt_line.alignment = BoxContainer.ALIGNMENT_CENTER
	belt_line.add_theme_constant_override("separation", 10)
	belt_line.position = Vector2(0, 96)
	belt_line.size = Vector2(1280, 28)
	belt_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for belt in Career.BELTS:
		var icon := TextureRect.new()
		icon.texture = Titles.held_texture(belt)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(57, 22)
		belt_line.add_child(icon)
		var holder := _label("%s: %s" % [Career.BELT_SHORT[belt], career.champion_line(belt)], 18)
		if career.holds(belt):
			holder.add_theme_color_override("font_color", GOLD)
		belt_line.add_child(holder)
		if belt != Career.BELTS[-1]:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(18, 0)
			belt_line.add_child(gap)
	add_child(belt_line)
	for m in range(1, 13):
		_month_box(m)
	var people := _label(_people_line(), 18)
	people.modulate = Color(1, 1, 1, 0.75)
	people.position = Vector2(0, 412)
	people.size = Vector2(1280, 50)
	add_child(people)
	var news := _label("\n".join(career.news.slice(0, 4)), 17)
	news.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	news.position = Vector2(0, 458)
	news.size = Vector2(1280, 84)
	add_child(news)
	_status.position = Vector2(0, 556)
	_status.size = Vector2(1280, 70)
	_buttons.add_theme_constant_override("separation", 10)
	if not career.event.is_empty():
		_show_event()
		return
	_show_next_match()
	var details: Array[String] = [GameSettings.MATCH_NAMES.get(career.match_type(), career.match_type())]
	var title: String = career.card.get("title", "")
	if title != "":
		details.append("for the %s title" % Career.BELT_SHORT.get(title, title))
	var note: String = career.card.get("note", "")
	if note != "":
		details.append(note)
	var goal: Dictionary = career.card.get("goal", {})
	if not goal.is_empty():
		details.append("Booker: %s" % BookerGoals.text(goal))
	_status.text = "   ·   ".join(details)
	_status.add_theme_font_size_override("font_size", 18)
	_status.position = Vector2(0, 600)
	_status.size = Vector2(1280, 34)
	if career.injury > 0:
		_status.text += "\nYou're hurt: rest, or wrestle hurt (you start the match at %d%%)." % int(Career.HURT_PERCENT)
	var fight := _button("Wrestle hurt" if career.injury > 0 else "FIGHT!", _fight)
	_button("Sim it", _sim)
	if career.can_pick_match():
		_button("Pick match", _show_pick_match)
	# Up in the corner (the row's full): the show's card and the goals.
	var corner := VBoxContainer.new()
	corner.position = Vector2(1090, 10)
	corner.size = Vector2(170, 0)
	corner.add_theme_constant_override("separation", 6)
	add_child(corner)
	for b in [["Show card", _show_card], ["Goals %d/%d" % [career.goals_done.size(), CareerGoals.GOALS.size()], _show_goals]]:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(170, 38)
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(b[1])
		corner.add_child(button)
	if career.injury > 0 and not career.card.has("cash_in"):
		_button("Rest", _rest)
	if career.can_cash_in():
		_button("Cash in", _show_cash_in)
	_button("Training (%d)" % career.points, _show_training)
	_button("Rankings", _show_rankings)
	_button("Records", _show_records)
	_button("Turn " + ("heel" if career.alignment == "face" else "face"), _turn)
	_retire_button = _button("Retire", _retire)
	_button("Main menu", _quit)
	if _buttons.get_child_count() > 8:  # Squeeze them in.
		_buttons.add_theme_constant_override("separation", 6)
		for b: Button in _buttons.get_children():
			b.custom_minimum_size.x = 96
			b.add_theme_font_size_override("font_size", 17)
	fight.grab_focus()


## "May, week 2" (the TV match) or "May" (the big show).
## The next match, up front: who it's against (with their faces), and when.
func _show_next_match() -> void:
	var head := _label("NEXT MATCH   ·   %s   ·   %s" % [_when(), career.show_name()], 16)
	head.add_theme_color_override("font_color", GOLD)
	head.position = Vector2(0, 540)
	head.size = Vector2(1280, 22)
	add_child(head)
	var who := _label(career.matchup().to_upper(), 30)
	who.position = Vector2(200, 560)
	who.size = Vector2(880, 40)
	who.autowrap_mode = TextServer.AUTOWRAP_OFF
	who.clip_text = true
	add_child(who)
	if career.foes().size() == 1 and career.match_type() != "tag":
		var h := career.head_to_head(career.foes()[0])
		var h2h := _label("Head to head: %s" % ("first meeting" if h[0] + h[1] == 0 else "%d-%d" % h), 15)
		h2h.modulate = Color(1, 1, 1, 0.7)
		h2h.position = Vector2(200, 522)
		h2h.size = Vector2(880, 20)
		add_child(h2h)
	if career.match_type() in ["rumble", "chamber", "gauntlet"]:
		return  # (Too many faces.)
	var side := [career.wrestler]
	if career.match_type() == "tag" and career.card.get("partner", "") != "":
		side.append(career.card["partner"])
	for i in side.size():
		_face(side[i], Vector2(40 + i * 70, 520), false)
	var them: Array = career.foes()
	for i in them.size():
		_face(them[i], Vector2(1170 - i * 70, 520), true)


func _face(id: String, at: Vector2, flip: bool) -> void:
	if not Roster.has(id):
		return
	var face := TextureRect.new()
	face.texture = _portrait(id)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	face.flip_h = flip
	face.size = Vector2(80, 110)
	face.position = at
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)


func _when() -> String:
	return Career.month_name(career.month) + ("" if career.is_ppv() else ", TV")


## Your brand, rival, manager, partner, stable, the boss, and any title shots.
func _people_line() -> String:
	var bits: Array[String] = ["%s (%d months left)" % [career.brand, maxi(career.contract, 0)]]
	if career.injury > 0:
		bits.append("INJURED: %d month%s" % [career.injury, "" if career.injury == 1 else "s"])
	if career.rival != "":
		bits.append("Rival: %s" % Career.tag_of(career.rival))
	if career.manager != "":
		bits.append("Manager: %s" % Career.tag_of(career.manager))
	if career.partner != "":
		bits.append("Partner: %s" % Career.tag_of(career.partner))
	if not career.stable.is_empty():
		bits.append(career.stable["name"])
	bits.append("Mr. Bigsby %s" % career.boss_mood())
	var story := CareerStory.progress(career)
	if story != "":
		bits.append("Storyline: " + story)
	for belt in Career.RANKED:
		if career.rank_of(belt) > 0:
			bits.append("%s title: #%d contender" % [Career.BELT_SHORT[belt], career.rank_of(belt)])
	var holder: String = career.briefcase.get("holder", "")
	if holder != "":
		var left := int(career.briefcase["months"])
		bits.append("Briefcase: %s (%d month%s)" % ["YOU" if holder == career.wrestler else Career.tag_of(holder),
				left, "" if left == 1 else "s"])
	var line := "   ·   ".join(bits)
	if not career.shots.is_empty():
		var shots: Array[String] = []
		for belt in career.shots:
			shots.append(Career.BELT_SHORT[belt])
		line += "\nTitle shots earned: " + ", ".join(shots)
	return line


## Something's come up: answer it before the next match.
func _show_event() -> void:
	_status.text = career.event["text"]
	_status.add_theme_color_override("font_color", GOLD)
	var first: Button = null
	var choices: Array = career.event["choices"]
	for i in choices.size():
		var b := _button(choices[i], _answer.bind(i))
		if first == null:
			first = b
	first.grab_focus()


func _answer(choice: int) -> void:
	career.answer(choice)
	if _audio:
		_audio.play("ui_lock")
	get_tree().reload_current_scene()


## One box per month, three rows of four: the big show, its match, and how
## the TV match and the show went.
func _month_box(m: int) -> void:
	var ppv: Dictionary = Career.SHOWS[m - 1]
	var box := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.11, 0.2)
	style.set_border_width_all(3)
	style.set_corner_radius_all(5)
	style.border_color = Color(1, 1, 1, 0.15)
	var now := m == career.month
	var results := career.results_for(m)
	var show_result: Variant = results["ppv"]
	if now:
		style.border_color = GOLD
		style.set_border_width_all(4)
	elif show_result != null:
		style.border_color = (WIN if show_result else LOSS).darkened(0.3)
	box.add_theme_stylebox_override("panel", style)
	box.size = BOX
	box.position = Vector2(50 + ((m - 1) % 4) * (BOX.x + 20), 134 + ((m - 1) / 4) * (BOX.y + 10))
	add_child(box)
	var month := _label(Career.month_name(m).to_upper(), 16)
	month.modulate = Color(1, 1, 1, 0.65)
	month.position = Vector2(0, 4)
	month.size = Vector2(BOX.x, 18)
	box.add_child(month)
	var name_label := _label(ppv["name"], 20)
	name_label.position = Vector2(0, 22)
	name_label.size = Vector2(BOX.x, 28)
	if now:
		name_label.add_theme_color_override("font_color", GOLD)
	box.add_child(name_label)
	var line: String = GameSettings.MATCH_NAMES.get(ppv["match"], ppv["match"])
	if results["tv"] != null or show_result != null:
		line = "TV %s   ·   Show %s" % [_result_text(results["tv"]), _result_text(show_result)]
	elif now:
		line += "   ·   NEXT"
	var info := _label(line, 17)
	info.position = Vector2(0, 52)
	info.size = Vector2(BOX.x, 20)
	if show_result != null:
		info.add_theme_color_override("font_color", WIN if show_result else LOSS)
	box.add_child(info)
	if now:
		var tween := create_tween().set_loops()
		tween.tween_property(box, "modulate", Color(1.25, 1.15, 0.9), 0.5)
		tween.tween_property(box, "modulate", Color.WHITE, 0.5)


func _result_text(r: Variant) -> String:
	return "-" if r == null else ("W" if r else "L")


func _sim() -> void:
	var won := career.sim()
	if _audio:
		_audio.play("ui_lock")
	career.news.push_front("You %s (simmed)." % ("won" if won else "lost"))
	career.save()
	get_tree().reload_current_scene()


func _rest() -> void:
	career.rest()
	if _audio:
		_audio.play("ui_lock")
	get_tree().reload_current_scene()


func _turn() -> void:
	career.turn()
	if _audio:
		_audio.play("ui_lock")
	get_tree().reload_current_scene()


func _fight() -> void:
	GameSettings.mode = GameSettings.Mode.CAREER
	GameSettings.career = career
	GameSettings.slots[0] = "Human"  # You're Player 1, on the first controller.
	GameSettings.apply_pad_mapping()
	GameSettings.entrance_pending = true
	if _audio:
		_audio.play("ui_lock")
	if match_scene != "":  # Empty in tests.
		LoadingScreen.go(self, match_scene)


## Retire: a farewell tour first (a last storyline, then you retire), or
## right now (that deletes the save: press twice).
func _retire() -> void:
	var page := _overlay("RETIRE")
	var col := VBoxContainer.new()
	col.position = Vector2(290, 160)
	col.size = Vector2(700, 0)
	col.add_theme_constant_override("separation", 12)
	page.add_child(col)
	var info := _label("You're %d. Go out on a farewell tour (four matches against the people you've faced most, then you retire), or hang up the boots now." % career.age, 20)
	info.custom_minimum_size = Vector2(700, 80)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	var tour := _row_button(col, "Farewell tour", func():
		career.start_farewell()
		if _audio:
			_audio.play("ui_lock")
		get_tree().reload_current_scene())
	if career.arc.get("id", "") == Career.FAREWELL_ARC:
		tour.text = "You're on your farewell tour"
		tour.disabled = true
	elif not career.arc.is_empty():
		tour.text = "Farewell tour (ends your storyline)"
	var now := _row_button(col, "Retire now", func(): pass)
	now.pressed.connect(func():
		if not _confirm_retire:
			_confirm_retire = true
			now.text = "Sure? This ends your career. Press again"
			return
		var summary := career.retire()
		GameSettings.career = null
		page.queue_free()
		_show_retirement(summary))
	_row_button(col, "Not yet", func(): get_tree().reload_current_scene())
	(now if tour.disabled else tour).grab_focus()


func _quit() -> void:
	GameSettings.career = null
	GameSettings.mode = GameSettings.Mode.VS
	if _audio:
		_audio.play("ui_back")
	get_tree().change_scene_to_file(menu_scene)


# --- Storyline scenes ---

var _scene_lines: Array = []
var _scene_page: Control
var _scene_face: TextureRect
var _scene_name: Label
var _scene_text: Label
var _scene_next: Button


## The scene after the last storyline match, then the one before the next.
## Each is shown once (it's marked as seen before it plays).
func _play_pending_scenes() -> void:
	var lines: Array = career.scene.duplicate()
	career.scene.clear()
	var promo := false
	if not career.card.get("scene_seen", true) and career.event.is_empty() and not career.retiring:
		promo = bool(career.card.get("promo", false))
		lines.append_array(career.card.get("scene", []))
		career.card["scene_seen"] = true
	if lines.is_empty():
		return
	career.save()
	if cutscene_scene != "":
		# Backstage: they walk up to you and say it (an offer gets its answer there too).
		CareerCutscene.pending = lines
		CareerCutscene.pending_title = career.card.get("note", "") if career.card.has("arc") and career.event.is_empty() else ""
		CareerCutscene.pending_place = "ring" if promo else ""
		get_tree().change_scene_to_file.call_deferred(cutscene_scene)
		return
	_scene_lines = lines
	_scene_page = _overlay(career.card.get("note", "") if career.card.has("arc") else "")
	_scene_page.color = Color(0.0, 0.0, 0.0, 0.9)
	_scene_face = TextureRect.new()
	_scene_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scene_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_scene_face.size = Vector2(300, 300)
	_scene_face.position = Vector2(120, 170)
	_scene_page.add_child(_scene_face)
	_scene_name = _label("", 30)
	_scene_name.add_theme_color_override("font_color", GOLD)
	_scene_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scene_name.position = Vector2(470, 220)
	_scene_name.size = Vector2(700, 40)
	_scene_page.add_child(_scene_name)
	_scene_text = _label("", 28)
	_scene_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scene_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scene_text.position = Vector2(470, 270)
	_scene_text.size = Vector2(700, 200)
	_scene_page.add_child(_scene_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 620)
	row.size = Vector2(1280, 52)
	row.add_theme_constant_override("separation", 20)
	_scene_page.add_child(row)
	_scene_next = Button.new()
	_scene_next.custom_minimum_size = Vector2(200, 50)
	_scene_next.add_theme_font_size_override("font_size", 22)
	_scene_next.pressed.connect(_next_line)
	row.add_child(_scene_next)
	var skip := Button.new()
	skip.text = "Skip"
	skip.custom_minimum_size = Vector2(200, 50)
	skip.add_theme_font_size_override("font_size", 22)
	skip.pressed.connect(_end_scene)
	row.add_child(skip)
	_show_line()
	_scene_next.grab_focus()


func _show_line() -> void:
	var line: Array = _scene_lines[0]
	var id: String = line[0]
	_scene_face.texture = Managers.portrait(id) if Managers.has(id) else (_portrait(id) if Roster.has(id) else null)
	_scene_name.text = Career.name_of(id).to_upper() if Roster.has(id) or Managers.has(id) else ""
	_scene_text.text = "\"%s\"" % line[1]
	_scene_next.text = "Next" if _scene_lines.size() > 1 else "Done"


func _next_line() -> void:
	_scene_lines.pop_front()
	if _audio:
		_audio.play("ui_move")
	if _scene_lines.is_empty():
		_end_scene()
	else:
		_show_line()


func _end_scene() -> void:
	get_tree().reload_current_scene()  # Back to the calendar (the scene's been seen).


# --- Rankings ---

## Each singles belt on its own card: the belt, the champion (standing),
## then the top contenders with their faces (you in gold).
func _show_rankings() -> void:
	var page := _overlay("RANKINGS")
	var row := HBoxContainer.new()
	row.position = Vector2(40, 112)
	row.size = Vector2(1200, 0)
	row.add_theme_constant_override("separation", 16)
	page.add_child(row)
	for belt in Career.RANKED:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(288, 430)
		card.add_theme_stylebox_override("panel", UiStyle.card(GOLD if career.holds(belt) else Color(1, 1, 1, 0.25)))
		row.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		var head := _label("%s TITLE" % Career.BELT_SHORT[belt].to_upper(), 24)
		head.add_theme_color_override("font_color", GOLD)
		col.add_child(head)
		var icon := UiStyle.picture(Titles.held_texture(belt), Vector2(96, 36))
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(icon)
		var champs: Array = career.champion_of(belt)
		var pics := HBoxContainer.new()
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		pics.custom_minimum_size = Vector2(0, 120)
		col.add_child(pics)
		for id in champs:
			if Roster.has(id):
				pics.add_child(UiStyle.picture(UiStyle.portrait(Roster.sheet(id)), Vector2(60, 120)))
		var champ := _label("Champion: %s" % career.champion_line(belt), 20)
		if career.holds(belt):
			champ.add_theme_color_override("font_color", GOLD)
		col.add_child(champ)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		col.add_child(gap)
		var list: Array = career.rankings.get(belt, [])
		for i in list.size():
			var id: String = list[i]
			col.add_child(_ranked_line(i + 1, id))
	var how := _label("Beat someone ranked above you to take their place. Beat a champion and you're next in line.\nNumber one, and the champion comes to see you.", 18)
	how.modulate = Color(1, 1, 1, 0.75)
	how.position = Vector2(0, 560)
	how.size = Vector2(1280, 60)
	page.add_child(how)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(200, 50)
	back.position = Vector2(540, 640)
	back.pressed.connect(func(): get_tree().reload_current_scene())
	page.add_child(back)
	back.grab_focus()


# --- The show's card, picking your match, goals ---

## Tonight's card (watch any of the other matches) and the last show's results.
func _show_card() -> void:
	var page := _overlay("THE CARD")
	for side in 2:
		var col := VBoxContainer.new()
		col.position = Vector2(30 + side * 620, 110)
		col.size = Vector2(600, 0)
		col.add_theme_constant_override("separation", 8)
		page.add_child(col)
		var head := _label("", 22)
		head.add_theme_color_override("font_color", GOLD)
		col.add_child(head)
		if side == 0:
			head.text = "TONIGHT: %s  (%s)" % [career.show_name().to_upper(), _when()]
			var you := _label("Your match: %s" % career.matchup(), 18)
			you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			you.custom_minimum_size = Vector2(600, 0)
			col.add_child(you)
			for i in career.undercard.size():
				var m: Dictionary = career.undercard[i]
				var done := CareerShow.result(m)
				if done != "":
					_card_row(col, CareerShow.line(m), done)
				else:
					var b := _row_button(col, "Watch:  " + CareerShow.line(m), _watch.bind(i))
					b.custom_minimum_size = Vector2(600, 44)
					b.add_theme_font_size_override("font_size", 17)
			if career.undercard.is_empty():
				col.add_child(_label("Nothing else on the card.", 18))
		else:
			var last: Dictionary = career.last_show
			if last.is_empty():
				head.text = "LAST SHOW"
				col.add_child(_label("Nothing yet.", 18))
				continue
			head.text = "LAST SHOW: %s  (%s)" % [String(last["show"]).to_upper(), last["when"]]
			for m in last["matches"]:
				_card_row(col, ("Your match: " if m.get("you", false) else "") + CareerShow.line(m), CareerShow.result(m))
	var how := _label("Watch a match and its result counts. The rest happen while you're in yours.", 17)
	how.modulate = Color(1, 1, 1, 0.7)
	how.position = Vector2(0, 590)
	how.size = Vector2(1280, 30)
	page.add_child(how)
	_back_button(page)


func _card_row(col: Control, text: String, result: String) -> void:
	var l := _label(text + ("\n" + result if result != "" else ""), 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	col.add_child(l)


func _back_button(page: Control) -> void:
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(200, 50)
	back.position = Vector2(540, 640)
	back.pressed.connect(func(): get_tree().reload_current_scene())
	page.add_child(back)
	back.grab_focus()


func _watch(i: int) -> void:
	CareerShow.watch(career, i)
	GameSettings.mode = GameSettings.Mode.CAREER
	GameSettings.career = career
	GameSettings.entrance_pending = true
	if _audio:
		_audio.play("ui_lock")
	if match_scene != "":  # Empty in tests.
		LoadingScreen.go(self, match_scene)


## Your title match at the big show: you pick what kind it is.
func _show_pick_match() -> void:
	var page := _overlay("PICK THE MATCH")
	var sub := _label(career.matchup() + "   ·   for the %s title" % Career.BELT_SHORT[career.card["title"]], 20)
	sub.position = Vector2(0, 92)
	sub.size = Vector2(1280, 30)
	page.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(240, 150)
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	var first: Button = null
	for type in Career.STIPULATIONS:
		var text: String = GameSettings.MATCH_NAMES[type]
		if type == career.match_type():
			text += "   (booked)"
		var b := _row_button(grid, text, func():
			career.pick_match(type)
			if _audio:
				_audio.play("ui_lock")
			get_tree().reload_current_scene())
		b.custom_minimum_size = Vector2(390, 44)
		if first == null or type == career.match_type():
			first = b
	_back_button(page)
	first.grab_focus()


## The career goals: what's done (and when), and what's left.
func _show_goals() -> void:
	var page := _overlay("GOALS  (%d of %d)" % [career.goals_done.size(), CareerGoals.GOALS.size()])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(60, 120)
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 12)
	page.add_child(grid)
	for g in CareerGoals.GOALS:
		var done: bool = career.goals_done.has(g["id"])
		var l := _label("%s\n%s" % [g["name"].to_upper(),
				("Done: %s" % career.goals_done[g["id"]]) if done else g["text"]], 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size = Vector2(560, 0)
		if done:
			l.add_theme_color_override("font_color", GOLD)
		grid.add_child(l)
	_back_button(page)
## "2.  [face]  SHIMMER" in the rankings (you in gold).
func _ranked_line(n: int, id: String) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var number := _label("%d." % n, 19)
	number.custom_minimum_size = Vector2(30, 0)
	number.modulate = Color(1, 1, 1, 0.6)
	line.add_child(number)
	if Roster.has(id):
		line.add_child(UiStyle.picture(UiStyle.portrait(Roster.sheet(id), UiStyle.HEAD), Vector2(30, 30)))
	var name_label := _label("YOU" if id == career.wrestler else Career.name_of(id), 19)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if id == career.wrestler:
		name_label.add_theme_color_override("font_color", GOLD)
	line.add_child(name_label)
	return line


# --- Training ---

var _training: Control
var _finisher_pick := 0
var _signature_pick := 0


## A page over the calendar: spend points on stats, or learn a move.
func _show_training() -> void:
	if _training:
		_training.queue_free()
	_training = _overlay("TRAINING")
	var col := VBoxContainer.new()
	col.position = Vector2(30, 150)
	col.size = Vector2(610, 0)
	col.add_theme_constant_override("separation", 10)
	_training.add_child(col)
	var pts := _label("Points: %d   (wins earn them: more at the big shows and for titles)" % career.points, 20)
	pts.custom_minimum_size = Vector2(700, 30)
	col.add_child(pts)
	var first: Button = null
	for stat in Career.STATS:
		var cost := career.stat_cost(stat)
		var text := "%s  %d / %d" % [stat.capitalize(), int(career.stats[stat]), Career.MAX_STAT]
		text += "   ·   maxed" if cost == 0 else "   ·   +1 for %d points" % cost
		var b := _row_button(col, text, _train.bind(stat))
		b.disabled = cost == 0 or career.points < cost
		if first == null:
			first = b
	var finishers := Career.finisher_list()
	var signatures := Career.signature_list()
	var fin: Array = finishers[_finisher_pick % finishers.size()]
	var sig: Array = signatures[_signature_pick % signatures.size()]
	var now_fin: String = Finishers.name_of(career.current_finisher()) if career.current_finisher() != "" else "your own"
	var now_sig: String = career.moves.get("signature_name", "your own")
	col.add_child(_label("Finisher: %s   ·   Signature: %s" % [now_fin, now_sig], 18))
	var tier: Array = Career.FINISHER_TIERS[Career.tier_of(fin[0])]
	var unlocked := career.finisher_unlocked(fin[0])
	_row_button(col, "Finisher to learn:  %s   (%s power, change)" % [fin[1], tier[2]], func():
		_finisher_pick += 1
		_show_training())
	var learn_text := "Learn it for %d points" % Career.FINISHER_COST if unlocked \
			else "Locked: needs %d popularity (you've reached %d)" % [int(tier[0]), career.peak]
	var learn_fin := _row_button(col, learn_text, func():
		career.learn_finisher(fin[0])
		_show_training())
	learn_fin.disabled = not unlocked or career.points < Career.FINISHER_COST
	_row_button(col, "Signature to learn:  %s   (change)" % sig[1], func():
		_signature_pick += 1
		_show_training())
	var learn_sig := _row_button(col, "Learn it for %d points" % Career.SIGNATURE_COST, func():
		career.learn_signature(sig[0], sig[1])
		_show_training())
	learn_sig.disabled = career.points < Career.SIGNATURE_COST
	var shop := VBoxContainer.new()  # Spending money, on the right.
	shop.position = Vector2(660, 150)
	shop.size = Vector2(590, 0)
	shop.add_theme_constant_override("separation", 10)
	_training.add_child(shop)
	var bank := _label("Money: %s" % Career.money_text(career.money), 22)
	bank.add_theme_color_override("font_color", GOLD)
	bank.custom_minimum_size = Vector2(590, 30)
	shop.add_child(bank)
	var how := _label("Purses, merchandise (%s a month now) and the booker's bonuses." % Career.money_text(career.merch()), 16)
	how.custom_minimum_size = Vector2(590, 24)
	shop.add_child(how)
	var left := col
	col = shop
	var hire := _row_button(col, "Hire a trainer: +1 point for %s" % Career.money_text(career.trainer_cost()), _buy.bind("trainer"))
	hire.disabled = career.money < career.trainer_cost()
	if career.injury > 0:
		var physio := _row_button(col, "Physio: heal a month sooner for %s" % Career.money_text(Career.PHYSIO_COST), _buy.bind("physio"))
		physio.disabled = career.money < Career.PHYSIO_COST
	if career.age >= Career.DECLINE_AGE - 1:
		var rec := _row_button(col, "Recovery program: don't slow down this year, %s" % Career.money_text(Career.RECOVERY_COST), _buy.bind("recovery"))
		rec.disabled = career.money < Career.RECOVERY_COST or career.recovery_year == career.year
		if career.recovery_year == career.year:
			rec.text = "Recovery program: done for this year"
	var back := _row_button(col, "Done", func(): get_tree().reload_current_scene())
	for page_col in [shop, left]:
		for b in page_col.get_children():
			if b is Button:
				b.custom_minimum_size.x = 590 if page_col == shop else 610
				b.add_theme_font_size_override("font_size", 18)
	(first if first and not first.disabled else back).grab_focus()


## Cash in the briefcase: pick when.
func _show_cash_in() -> void:
	var page := _overlay("CASH IN")
	var col := VBoxContainer.new()
	col.position = Vector2(290, 150)
	col.size = Vector2(700, 0)
	col.add_theme_constant_override("separation", 10)
	page.add_child(col)
	var champ: String = career.champion_of("world")[0]
	var info := _label("A World title match against %s, now. The later you hit them, the more beaten up they are." % Career.tag_of(champ), 20)
	info.custom_minimum_size = Vector2(700, 60)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	var first: Button = null
	for timing in Career.CASH_INS:
		var how: Dictionary = Career.CASH_INS[timing]
		var b := _row_button(col, "%s   (they start at %d%%)" % [how["name"], int(how["percent"])], func():
			career.cash_in(timing)
			if _audio:
				_audio.play("ui_lock")
			get_tree().reload_current_scene())
		if first == null:
			first = b
	_row_button(col, "Not yet", func(): get_tree().reload_current_scene())
	first.grab_focus()


func _buy(what: String) -> void:
	if career.buy(what) and _audio:
		_audio.play("ui_lock")
	_show_training()


# --- Head to head ---

## Your record against everyone you've faced, most matches first.
func _show_records() -> void:
	var page := _overlay("HEAD TO HEAD")
	var list := career.records()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(140, 120)
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 6)
	page.add_child(grid)
	for r in list.slice(0, 24):
		var w := int(r["wins"])
		var l := int(r["losses"])
		var line := _label("%s   %d-%d   (last: %s)" % [Career.name_of(r["id"]), w, l, "won" if r["last"] == "W" else "lost"], 18)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.custom_minimum_size = Vector2(470, 26)
		if w > l:
			line.add_theme_color_override("font_color", WIN)
		elif l > w:
			line.add_theme_color_override("font_color", LOSS)
		grid.add_child(line)
	if list.is_empty():
		var none := _label("You haven't faced anyone yet.", 20)
		none.position = Vector2(0, 300)
		none.size = Vector2(1280, 30)
		page.add_child(none)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(200, 50)
	back.position = Vector2(540, 640)
	back.pressed.connect(func(): get_tree().reload_current_scene())
	page.add_child(back)
	back.grab_focus()


func _train(stat: String) -> void:
	career.train(stat)
	if _audio:
		_audio.play("ui_lock")
	_show_training()


# --- Retirement and the Hall of Fame ---

func _show_retirement(summary: Dictionary) -> void:
	var page := _overlay("HALL OF FAME" if summary["hall"] else "RETIRED")
	var lines: Array[String] = [summary["name"],
			"%d year%s   ·   Record %s   ·   Best popularity %d" % [int(summary["years"]), "" if int(summary["years"]) == 1 else "s",
			summary["record"], int(summary["peak"])],
			"Retired at %d%s   ·   Career earnings %s" % [int(summary.get("age", Career.START_AGE)),
			" after a farewell tour" if summary.get("farewell", false) else "", Career.money_text(int(summary.get("earned", 0)))], ""]
	lines.append_array(_section("Title reigns", summary["reigns"]))
	lines.append_array(_section("Best matches", summary["best"]))
	lines.append_array(_section("Awards", summary["awards"]))
	lines.append_array(_section("Biggest rivals", summary.get("rivals", [])))
	var goals: Array = summary.get("goals", [])
	lines.append_array(_section("Goals (%d of %d)" % [goals.size(), CareerGoals.GOALS.size()],
			[", ".join(goals)] if not goals.is_empty() else []))
	if summary["hall"]:
		lines.append("Inducted into the Hall of Fame.")
	var text := _label("\n".join(lines), 17)
	text.position = Vector2(0, 96)
	text.size = Vector2(1280, 530)
	page.add_child(text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0, 640)
	row.size = Vector2(1280, 52)
	page.add_child(row)
	var done := Button.new()
	done.text = "Main menu"
	done.custom_minimum_size = Vector2(240, 50)
	done.add_theme_font_size_override("font_size", 24)
	done.pressed.connect(_quit)
	row.add_child(done)
	done.grab_focus()
	if _audio:
		_audio.crowd("cheer")


func _section(heading: String, items: Array) -> Array[String]:
	var out: Array[String] = [heading.to_upper() + ":"]
	if items.is_empty():
		out.append("None")
	for item in items:
		out.append(str(item))
	out.append("")
	return out


## Everyone who's retired, newest first, one line each on a card.
func _show_hall() -> void:
	var page := _overlay("HALL OF FAME")
	var careers := Career.hall_of_fame()
	careers.reverse()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.card())
	card.position = Vector2(190, 112)
	card.custom_minimum_size = Vector2(900, 440)
	page.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	if careers.is_empty():
		var none := _label("Nobody's retired yet.", 22)
		none.modulate = Color(1, 1, 1, 0.6)
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col.add_child(none)
	for h in careers.slice(0, 12):
		var line := _label("%s   ·   %s   ·   %d years   ·   %d title reigns" % [h["name"], h["record"],
				int(h["years"]), h["reigns"].size()], 20)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tag := _label("INDUCTED" if h["hall"] else "Retired", 18)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if h["hall"]:
			tag.add_theme_color_override("font_color", GOLD)
		else:
			tag.modulate = Color(1, 1, 1, 0.6)
		var row := HBoxContainer.new()
		row.add_child(line)
		row.add_child(tag)
		col.add_child(row)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(240, 50)
	back.add_theme_font_size_override("font_size", 24)
	back.position = Vector2(520, 640)
	back.pressed.connect(func(): get_tree().reload_current_scene())
	page.add_child(back)
	back.grab_focus()


## A full-screen page over everything else, with a heading.
func _overlay(heading: String) -> Control:
	_overlay_open = true
	_buttons.hide()  # So keyboard and pad focus stay on this page.
	# Solid, with the menus' arena behind it: the calendar doesn't show through.
	var page := ColorRect.new()
	page.color = UiStyle.INK
	page.size = Vector2(1280, 720)
	add_child(page)
	var backdrop: Control = BACKDROP.new()
	backdrop.size = page.size
	page.add_child(backdrop)
	var title := _label(heading, 52)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 24)
	title.size = Vector2(1280, 76)
	page.add_child(title)
	if get_node_or_null("/root/UiFx"):
		get_node("/root/UiFx").fade_in(0.14)
	return page


func _row_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(700, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# --- Building the UI in code (like the bracket) ---

## Their first frame (standing), for a portrait. A champion wears the belt.
func _portrait(id: String, belt := "") -> Texture2D:
	if belt != "":
		var look := Roster.look_of(id)
		if look.get("look") == null:
			look["look"] = {}
		look["look"]["belt"] = belt
		return ImageTexture.create_from_image(SpriteMaker.frame(look, 0))
	var frame := AtlasTexture.new()
	frame.atlas = Roster.sheet(id)
	frame.region = WrestlerView.frame_region(frame.atlas, 0)
	return frame


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 50)
	b.add_theme_font_size_override("font_size", 20)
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
