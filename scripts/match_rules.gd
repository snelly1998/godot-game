class_name MatchRules
extends Node
## The rules for the newer match types. main.gd adds one of these for any
## match type in TYPES, and it looks after everything that type does
## differently (the referee's ten count, the Iron Man's timer and score,
## the Gauntlet's next opponent...). Like MatchRating, it reads and drives
## main.gd from the outside, so main.gd only needs a few lines for each.
##
##  tencount - no pins or submissions (main.gd turns them off). Stay down
##             through the referee's 10 and you lose a stock. Past
##             Wrestler.LONG_COUNT_FROM damage you stay down a lot longer.
##  iron     - nobody runs out of stocks. Every pin or submission is a fall
##             for the winner's team; most falls at the end of the time
##             limit wins. Level at the end: sudden death, next fall wins.
##  tapout   - submissions only. Grab someone who's down, then Heavy.
##  tlc      - a Cash Grab (main.gd runs the briefcase and its ladder), with
##             tables, chairs and a spare ladder set up at the bell and
##             more of them dropping in.
##  gauntlet - Player 1 against a line of opponents, one at a time. Their
##             damage carries over (they get a little back between fights).
##  triple   - Triple Threat: three wrestlers, every one for themselves.
##  fatal4   - Fatal 4-Way: the same with four. In both, nobody is put out:
##             the first pin or submission, on anyone, wins the match.
##  tornado  - Tornado Tag: two teams of two, all four in the ring at once
##             (no tags). The first pin or submission wins it for that team.

const TYPES := ["tencount", "iron", "tapout", "tlc", "gauntlet", "triple", "fatal4", "tornado"]
const FIRST_FALL := ["triple", "fatal4", "tornado"]  ## First pin or submission wins.
const GOALS := {
	"tencount": "TEN COUNT: no pins, no submissions. Beat them down and keep them down for the referee's 10.",
	"iron": "IRON MAN: every pin and submission is a fall. Most falls when the time runs out wins.",
	"tapout": "TAP OUT: pins don't count. Grab them while they're down, then Heavy for a submission.",
	"tlc": "TABLES, LADDERS & CHAIRS: climb the ladder and pull down the briefcase. Use everything in the ring.",
	"gauntlet": "GAUNTLET: beat every opponent, one after another. Your damage carries over.",
	"triple": "TRIPLE THREAT: everyone for themselves. Pin or submit anyone to win.",
	"fatal4": "FATAL 4-WAY: everyone for themselves. Pin or submit anyone to win.",
	"tornado": "TORNADO TAG: all four in at once, no tags. Pin or submit either of them to win.",
}

const COUNT_TIME := 0.8            ## Ten Count: seconds per number of the referee's count.
const COUNT_TO := 10
const GAUNTLET_BREAK := 2.5        ## Gauntlet: seconds between one opponent going down and the next coming out.
const GAUNTLET_RECOVER := 30.0     ## ...and how much damage the runner shakes off in that time.

var main: Node
var match_type: String = ""
var _label: Label                  ## The line under the HUD: the clock and score, or who's next.
var _counts := {}                  ## Ten Count: Wrestler -> seconds the referee's been counting.
var _falls := {}                   ## Iron Man: team -> falls.
var _time_left: float = 0.0
var _sudden_death: bool = false
var _next_in: float = -1.0         ## Gauntlet: seconds until the next opponent (-1: nobody's waiting).
var _beaten: int = 0


func setup(match_main: Node) -> void:
	main = match_main
	match_type = main.match_type
	var gs := main.get_node_or_null("/root/GameSettings")
	_label = Label.new()
	_label.position = Vector2(0, 176)
	_label.size = Vector2(1280, 30)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	main.get_node("HUD").add_child(_label)
	match match_type:
		"tencount":
			for w in main.wrestlers:
				w.long_count = true
		"iron":
			var minutes: int = 5
			if gs:
				minutes = gs.iron_minutes
			_time_left = 60.0 * minutes
			for w in main.wrestlers:
				_falls[w.team] = 0
				(main._panels[main.wrestlers.find(w)]["stocks"] as Label).hide()  # The score's up top instead.
				w.pin_won.connect(_on_fall.bind(w))
				w.submission_won.connect(_on_fall.bind(w))
		"tapout":
			for w in main.wrestlers:
				w.submissions_only = true
		"tlc":
			_set_up_tlc()
		"triple", "fatal4", "tornado":
			for w in main.wrestlers:
				(main._panels[main.wrestlers.find(w)]["stocks"] as Label).hide()
				w.pin_won.connect(_on_first_fall.bind(w, "PINFALL"))
				w.submission_won.connect(_on_first_fall.bind(w, "SUBMISSION"))
				w.hold_broken_up.connect(_on_broken_up.bind(w))
	_update_label()


func _process(delta: float) -> void:
	if not main._started or main._game_over:
		return
	match match_type:
		"tencount": _update_counts(delta)
		"iron": _update_clock(delta)
		"gauntlet": _update_gauntlet(delta)
	_update_label()


func _update_label() -> void:
	match match_type:
		"iron":
			var score: Array[String] = []
			for team in _falls:
				score.append("%s %d" % [main._team_name(team), _falls[team]])
			var clock := "SUDDEN DEATH" if _sudden_death else "%d:%02d" % [int(_time_left) / 60, int(_time_left) % 60]
			_label.text = "%s     %s" % [clock, "   ".join(score)]
		"gauntlet":
			var total: int = main.wrestlers.size() - 1 + main._rumble_queue.size()
			_label.text = "Opponent %d of %d" % [mini(_beaten + 1, total), total]
		_:
			_label.hide()


# --- Ten Count ---

## The referee counts anyone who's down. Getting back to your feet stops the
## count and starts it again from nothing; being hit again while you're
## down (or getting up) only holds it.
func _update_counts(delta: float) -> void:
	for w: Wrestler in main.wrestlers:
		if not w.is_in_play():
			_counts.erase(w)
			continue
		if w.state == Wrestler.State.KNOCKDOWN:
			var before: float = _counts.get(w, 0.0)
			var now := before + delta
			_counts[w] = now
			var number := int(now / COUNT_TIME)
			if number > int(before / COUNT_TIME):
				main.arena.camera.add_shake(0.05)
				if number >= COUNT_TO:
					_counts.erase(w)
					_counted_out(w)
				else:
					main._show_message("%d!" % number, 0.7)
		elif w.state in [Wrestler.State.HITSTUN, Wrestler.State.GETUP, Wrestler.State.GRABBED, Wrestler.State.FINISHED]:
			pass  # Hold the count.
		else:
			_counts.erase(w)


func _counted_out(w: Wrestler) -> void:
	main.arena.cheer()
	main._last_fall = "TEN COUNT"
	main._show_message("10! %s STAYS DOWN!" % main._display_name(w), 1.2)
	w._lose_stock()


## How far the referee has counted someone (0 when they're not being counted).
func count_of(w: Wrestler) -> int:
	return int(_counts.get(w, 0.0) / COUNT_TIME)


# --- Iron Man ---

func _update_clock(delta: float) -> void:
	if _sudden_death:
		return
	var before := ceili(_time_left)
	_time_left = maxf(_time_left - delta, 0.0)
	if before > 10 and ceili(_time_left) <= 10:
		main._show_message("10 SECONDS LEFT!", 1.0)
	if _time_left > 0.0:
		return
	var leader := _leader()
	if leader < 0:
		_sudden_death = true
		main.arena.cheer()
		main._show_message("TIME! IT'S A TIE.\nSUDDEN DEATH: NEXT FALL WINS!", 2.0)
		return
	_end_iron(leader)


## A pin or submission: a fall for whoever got it.
func _on_fall(w: Wrestler) -> void:
	if main._game_over or not _falls.has(w.team):
		return
	_falls[w.team] += 1
	_update_label()
	if _sudden_death:
		_end_iron(w.team)


## The team with the most falls, or -1 if it's level at the top.
func _leader() -> int:
	var best := -1
	var tied := false
	for team in _falls:
		if best < 0 or _falls[team] > _falls[best]:
			best = team
			tied = false
		elif _falls[team] == _falls[best]:
			tied = true
	return -1 if tied else best


func _end_iron(team: int) -> void:
	var most := 0
	for other in _falls:
		if other != team:
			most = maxi(most, _falls[other])
	for w: Wrestler in main.wrestlers:
		if w.team == team:
			main._end_match(w, "%d FALLS TO %d" % [_falls[team], most])
			for other: Wrestler in main.wrestlers:
				other.can_act = false
			return


# --- Triple Threat, Fatal 4-Way and Tornado Tag ---

## Someone got the fall: that's the match, whoever it was on.
func _on_first_fall(w: Wrestler, how: String) -> void:
	if main._game_over:
		return
	main._last_fall = how
	main._end_match(w, how)
	for other: Wrestler in main.wrestlers:
		other.can_act = false


## Someone stopped `w`'s pin (or hold) on a third wrestler.
func _on_broken_up(by: Wrestler, _w: Wrestler) -> void:
	if main._game_over or not main.wrestlers.has(by):
		return
	main.arena.cheer()
	main._show_message("%s BREAKS IT UP!" % main._display_name(by), 1.0)


# --- Tables, Ladders & Chairs ---

## Set the place up before the bell: a table in the ring and one at
## ringside, chairs in the corners, and a spare ladder out on the floor.
func _set_up_tlc() -> void:
	main.max_items = 8
	main.item_spawn_time = Vector2(4.0, 7.0)
	var ring: StageBlock = main.ring
	var mat_y: float = ring.global_position.y - 5.0
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y - 5.0
	main.spawn_item(Item.Kind.TABLE, Vector2(ring.rope_left() + 130.0, mat_y), ring.rope_back() + 70.0)
	main.spawn_item(Item.Kind.CHAIR, Vector2(ring.rope_left() + 60.0, mat_y), ring.rope_front() - 50.0)
	main.spawn_item(Item.Kind.CHAIR, Vector2(ring.rope_right() - 60.0, mat_y), ring.rope_back() + 50.0)
	main.spawn_item(Item.Kind.TABLE, Vector2(1100.0, floor_y), 300.0)
	main.spawn_item(Item.Kind.LADDER, Vector2(180.0, floor_y), 300.0)


# --- Gauntlet ---

## When the opponent in the ring is beaten, the runner gets a breather and
## the next one comes out (main.gd's Over the Top entrance does the rest).
func _update_gauntlet(delta: float) -> void:
	if main._rumble_queue.is_empty():
		return
	var runner: Wrestler = main.wrestlers[0]
	if runner.state == Wrestler.State.OUT:
		return
	var foe_left := false
	for w: Wrestler in main.wrestlers:
		if w.team != runner.team and w.state != Wrestler.State.OUT:
			foe_left = true
	if foe_left:
		return
	if _next_in < 0.0:
		_beaten += 1
		_next_in = GAUNTLET_BREAK
		main.arena.cheer()
		main._show_message("NEXT OPPONENT!", 1.2)
		return
	_next_in -= delta
	if _next_in <= 0.0:
		_next_in = -1.0
		runner.percent = maxf(runner.percent - GAUNTLET_RECOVER, 0.0)
		runner.percent_changed.emit(runner.percent)
		main._bring_out_entrant()
