class_name MatchRating
extends Control
## The match's star rating, wrestling-magazine style: 0 to 5 stars in
## quarters, in the top-right corner. main.gd adds one; like MatchAudio it
## just listens to the wrestlers' signals.
##
## Points come from what the crowd would pop for: lots of different moves
## (the same move over and over is worth less each time), big slams and
## throws, near falls (a kick-out at two after a finisher is the best thing
## there is), reversals, rope breaks, comebacks, signatures, finishers, high
## flying and things breaking. Stars grow with points but slow down near the
## top, so five stars takes a real match. The rating never goes down.
##
## When the match ends a card shows the final rating, which also looks at
## how even it was: a squash loses a little, a back-and-forth match gains.

const MAX_STARS := 5.0
const POINTS_SCALE := 120.0      ## stars = 5 * (1 - e^(-points / POINTS_SCALE)).
const BIG_MOVE := 12.0           ## Damage for a move to count as a big one.
const FINISHER_KICKOUT_TIME := 8.0  ## Seconds after a finisher a kick-out still counts as kicking out of it.
const STAR_SIZE := 28.0

var main: Node
var points: float = 0.0
var highlights: Array[String] = []   ## The best moments, best first (shown on the final card).

var _tracked := {}                   ## Wrestler -> true once its signals are connected.
var _uses := {}                      ## Move name -> times landed.
var _damage_by_team := {}            ## Team -> damage dealt.
var _finished_at := {}               ## Wrestler -> time a finisher last hit them.
var _count := 0                      ## The referee's count in the last pin.
var _time := 0.0
var _shown: float = 0.0              ## Stars on screen (catches up with stars()).
var _pulse: float = 0.0
var _moments := []                   ## [value, text] for the highlights.
var _card: Control
var show_card := true                ## main.gd's results card shows the rating itself.
var _number: Label                   ## "3 1/4" beside the stars.


func setup(match_main: Node) -> void:
	main = match_main
	position = Vector2(1280.0 - 5.0 * STAR_SIZE - 82.0, 8.0)
	size = Vector2(5.0 * STAR_SIZE + 70.0, STAR_SIZE + 8.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number = Label.new()
	_number.position = Vector2(5.0 * STAR_SIZE + 12.0, 0)
	_number.size = Vector2(54.0, size.y)
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.add_theme_font_size_override("font_size", 16)
	_number.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	add_child(_number)
	main.match_ended.connect(_on_match_ended)
	for w in main.wrestlers:  # Everyone already in the match counts from the start.
		_track(w)


func _process(delta: float) -> void:
	_time += delta
	for w in main.wrestlers:  # Over the Top entrants come in during the match.
		if not _tracked.has(w):
			_track(w)
	var target := stars()
	if _shown < target:
		_shown = target
		_pulse = 1.0
		_number.text = stars_text(_shown)
	_pulse = maxf(_pulse - delta * 3.0, 0.0)
	queue_redraw()


## The rating right now, rounded down to a quarter star.
func stars() -> float:
	return floorf(_raw_stars(points) * 4.0) / 4.0


## The rating at the end: the live one, plus or minus how even it was.
func final_stars() -> float:
	return clampf(floorf((_raw_stars(points) + _balance_bonus()) * 4.0) / 4.0, 0.0, MAX_STARS)


static func _raw_stars(p: float) -> float:
	return MAX_STARS * (1.0 - exp(-p / POINTS_SCALE))


## "3 1/4", "1/2", "5" or "DUD" (no stars at all).
static func stars_text(s: float) -> String:
	var whole := int(s)
	var part := s - whole
	var fraction := "3/4" if part >= 0.75 else ("1/2" if part >= 0.5 else ("1/4" if part >= 0.25 else ""))
	if whole == 0:
		return fraction if fraction != "" else "DUD"
	return str(whole) + ("" if fraction == "" else " " + fraction)


func add(value: float, moment: String = "") -> void:
	points += value
	if moment != "":
		_moments.append([value, moment])


# --- What scores ---

func _track(w: Wrestler) -> void:
	_tracked[w] = true
	w.move_landed.connect(_on_move_landed.bind(w))
	w.pin_started.connect(func(): _count = 0)
	w.pin_count.connect(func(count: int): _count = count)
	w.kicked_out.connect(_on_kick_out.bind(w))
	w.reversal.connect(func(): add(6.0, "Reversal by " + _name(w)))
	w.rope_break.connect(func(): add(2.5))
	w.comeback.connect(func(): add(5.0, _name(w) + " fired up"))
	w.no_sold.connect(func(): add(4.0, _name(w) + " no-sold it"))
	w.parried.connect(func(): add(3.0, "Parry by " + _name(w)))
	w.signature_landed.connect(func(move_name: String): add(4.0, move_name.capitalize()))
	w.finisher_impact.connect(func(move_name: String):
		var victim := w.finisher_target()
		if victim:
			_finished_at[victim] = _time
		add(9.0, move_name.capitalize()))
	w.submission_started.connect(func(): add(1.5))
	w.springboarded.connect(func(): add(1.5))
	w.springboard_hit.connect(func(_m): add(2.5))  # A high-flying spot that lands.
	w.corner_splash.connect(func(): add(2.0))
	w.high_flying.connect(func(bonus: float): add(4.0 + bonus * 0.1, "High flyer by " + _name(w)))
	w.table_broken.connect(func(): add(6.0, "Through the table"))
	w.tacked.connect(func(): add(5.0, "Onto the thumbtacks"))
	w.prop_broken.connect(func(_block: StageBlock): add(7.0, "Through the announce table"))
	w.wall_crash.connect(func(hard: bool): add(3.0 if hard else 1.0))
	w.fell_from_shed.connect(func(_thrown: bool, through_roof: bool):
		add(12.0, "Through the roof of the Cell" if through_roof else "Off the top of the Cell"))
	w.dragged_off_cage.connect(func(): add(3.0, "Dragged off the cage"))
	w.went_over_top.connect(func(): add(2.0))


## A different move is worth a lot more than the same one again.
func _on_move_landed(move_name: String, damage: float, w: Wrestler) -> void:
	var n: int = _uses.get(move_name, 0)
	_uses[move_name] = n + 1
	var value := damage * 0.12 / (1.0 + n * 0.6)
	if n == 0:
		value += 1.2  # Something new.
	if damage >= BIG_MOVE:
		value += 1.5 / (1.0 + n * 0.5)
	_damage_by_team[w.team] = _damage_by_team.get(w.team, 0.0) + damage
	add(value)


## A near fall: the later the count, the hotter (and kicking out of a
## finisher, the hottest).
func _on_kick_out(w: Wrestler) -> void:
	var after_finisher: bool = _finished_at.has(w) and _time - float(_finished_at[w]) < FINISHER_KICKOUT_TIME
	_finished_at.erase(w)
	var value := 2.0 + 4.0 * _count + minf(w.percent / 100.0, 1.5) * 2.0
	var moment := ""
	if after_finisher:
		value += 12.0
		moment = _name(w) + " kicked out of the finisher"
	elif _count >= 2:
		moment = "Near fall on " + _name(w)
	add(value, moment)


## Two sides: a squash loses up to half a star, an even fight gains a quarter.
func _balance_bonus() -> float:
	if _damage_by_team.size() != 2:
		return 0.0
	var a: float = _damage_by_team.values()[0]
	var b: float = _damage_by_team.values()[1]
	if a + b < 60.0:
		return 0.0
	var share := minf(a, b) / (a + b)
	if share >= 0.4:
		return 0.25
	if share < 0.2:
		return -0.5
	return 0.0


func _name(w: Wrestler) -> String:
	if w.character != "" and Roster.has(w.character):
		return String(Roster.info(w.character)["tag"])
	return w.tag


# --- Drawing ---

func _draw() -> void:
	var back := Rect2(Vector2.ZERO, size)
	draw_rect(back, Color(0, 0, 0, 0.45))
	var grow := 1.0 + _pulse * 0.25
	for i in 5:
		var center := Vector2(10.0 + STAR_SIZE * (i + 0.5), size.y / 2.0)
		var fill := clampf(_shown - i, 0.0, 1.0)
		draw_star(self, center, STAR_SIZE * 0.48 * (grow if fill > 0.0 and i == ceili(_shown) - 1 else 1.0), fill)


## One star at `center`, filled from the left by `fill` (0..1, in quarters).
static func draw_star(canvas: CanvasItem, center: Vector2, radius: float, fill: float) -> void:
	var points_list := PackedVector2Array()
	for k in 10:
		var r := radius if k % 2 == 0 else radius * 0.45
		var a := -PI / 2.0 + k * PI / 5.0
		points_list.append(center + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(points_list, Color(0.32, 0.3, 0.28, 0.95))
	if fill > 0.0:
		var x := center.x - radius + 2.0 * radius * fill
		var clip := PackedVector2Array([Vector2(center.x - radius - 1.0, center.y - radius - 1.0),
				Vector2(x, center.y - radius - 1.0), Vector2(x, center.y + radius + 1.0),
				Vector2(center.x - radius - 1.0, center.y + radius + 1.0)])
		for piece in Geometry2D.intersect_polygons(points_list, clip):
			canvas.draw_colored_polygon(piece, Color(1.0, 0.82, 0.25))
	var outline := points_list.duplicate()
	outline.append(points_list[0])
	canvas.draw_polyline(outline, Color(0, 0, 0, 0.8), 1.5)


# --- The final card ---

func _on_match_ended(_winner: Wrestler, _how: String) -> void:
	if main.story:
		return  # The story has its own ending.
	var final := final_stars()
	var balance := _balance_bonus()
	if balance > 0.0:
		_moments.append([5.0, "Back and forth"])
	elif balance < 0.0:
		_moments.append([5.0, "Squash match"])
	_moments.sort_custom(func(x, y): return x[0] > y[0])
	highlights.clear()
	for m in _moments:
		if not highlights.has(m[1]):
			highlights.append(m[1])
		if highlights.size() >= 3:
			break
	if _uses.size() >= 6:
		highlights.append("%d different moves" % _uses.size())
	_shown = final
	_number.text = stars_text(final)
	if show_card:
		_show_card(final)


func _show_card(final: float) -> void:
	_card = Control.new()
	_card.position = Vector2(440, 400)
	_card.size = Vector2(400, 150)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.6)
	panel.size = _card.size
	_card.add_child(panel)
	var title := _label("MATCH RATING: " + stars_text(final) + ("" if final == 0.0 else (" STAR" if final == 1.0 else " STARS")), 18, Vector2(0, 8))
	_card.add_child(title)
	var big := _BigStars.new()
	big.stars = final
	big.position = Vector2(200 - 5 * 18.0, 34)
	big.size = Vector2(5 * 36.0, 36)
	_card.add_child(big)
	var notes := _label("\n".join(highlights) if not highlights.is_empty() else "Not much happened.", 15, Vector2(0, 76))
	notes.modulate = Color(1, 1, 1, 0.85)
	_card.add_child(notes)
	get_parent().add_child(_card)
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.4).set_delay(0.6)


func _label(text: String, font_size: int, at: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.size = Vector2(400, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


class _BigStars extends Control:
	var stars: float = 0.0

	func _draw() -> void:
		for i in 5:
			MatchRating.draw_star(self, Vector2(36.0 * (i + 0.5), 18.0), 17.0, clampf(stars - i, 0.0, 1.0))
