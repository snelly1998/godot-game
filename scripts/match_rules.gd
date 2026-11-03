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
##  fatal4   - Four Corners: the same with four. In both, nobody is put out:
##             the first pin or submission, on anyone, wins the match.
##  tornado  - Tornado Tag: two teams of two, all four in the ring at once
##             (no tags). The first pin or submission wins it for that team.
##  nhb      - No Holds Barred: no rope breaks, weapons about, pins count
##             anywhere. Walk into the gate behind the ring (Up, against the
##             back barricade) and the whole fight goes backstage, to a
##             corridor off to one side of the arena; the ARENA door at the
##             back of it brings everyone back.
##  casket   - no pins or submissions. Whoever's knocked down inside the
##             casket at ringside (front right) (slammed or whipped into it) gets the lid
##             closed on them by anyone standing beside it. Get up before
##             it shuts, and you climb out. Shut it, and you've won.
##  chamber  - a steel chamber round ringside with glass pods. Two start,
##             a pod opens every CHAMBER_INTERVAL, and one pin or
##             submission eliminates you. Last one left wins.
##  staple   - hardcore rules with staple guns (and chairs) about. A staple
##             freezes them in pain for a moment.
##  barbed   - the ropes are barbed wire (StageBlock.barbed): they cut you
##             instead of bouncing you back. Barbed wire bats and boards too.
##  fca      - Falls Count Anywhere: pins and submissions count anywhere,
##             and the fight can go backstage the same way as No Holds
##             Barred (the gate behind the ring, the ARENA door back). Just
##             the usual chairs and tables, no weapons laid out.
##  hardcore - Hardcore, the No DQ match: chairs, pipes, kendo sticks, trash
##             cans, a guitar and an extinguisher in the ring and round
##             ringside at the bell, more thrown in, no rope breaks, falls
##             count anywhere (but it stays at ringside).
##
## No count-outs in any of these; the standard rules (scripts/count_out.gd)
## have them.

const TYPES := ["tencount", "iron", "tapout", "tlc", "gauntlet", "triple", "fatal4", "tornado", "nhb", "casket", "chamber", "staple", "barbed", "fca", "hardcore"]
const FIRST_FALL := ["triple", "fatal4", "tornado"]  ## First pin or submission wins.
const BACKSTAGE_TRIPS := ["nhb", "fca"]  ## The gate behind the ring takes the fight out the back.
const GOALS := {
	"tencount": "TEN COUNT: no pins, no submissions. Beat them down and keep them down for the referee's 10.",
	"iron": "IRON MAN: every pin and submission is a fall. Most falls when the time runs out wins.",
	"tapout": "TAP OUT: pins don't count. Grab them while they're down, then Heavy for a submission.",
	"tlc": "WOOD & STEEL: climb the ladder and pull down the briefcase. Use everything in the ring.",
	"gauntlet": "GAUNTLET: beat every opponent, one after another. Your damage carries over.",
	"triple": "TRIPLE THREAT: everyone for themselves. Pin or submit anyone to win.",
	"fatal4": "FOUR CORNERS: everyone for themselves. Pin or submit anyone to win.",
	"tornado": "TORNADO TAG: all four in at once, no tags. Pin or submit either of them to win.",
	"nhb": "NO HOLDS BARRED: no rope breaks, falls count anywhere. Walk Up into the gate behind the ring to take it backstage.",
	"casket": "CASKET MATCH: no pins. Slam or whip them into the casket by the ring, then stand by it to shut the lid.",
	"chamber": "THE CHAMBER: another wrestler comes out of a pod every 20 seconds. Pin or submit them all to win.",
	"staple": "STAPLE GUN MATCH: no rope breaks. Grab a staple gun and Strike: a staple leaves them frozen for a free shot.",
	"barbed": "BARBED WIRE MATCH: the ropes are barbed wire. Throw and whip them into it, and use the wired bats and boards.",
	"fca": "FALLS COUNT ANYWHERE: pin them on the floor, on the ramp, backstage... Walk Up into the gate behind the ring to take it to the back.",
	"hardcore": "HARDCORE: no DQ, no count-outs, no rope breaks. Grab a weapon, and pins count anywhere.",
}

const COUNT_TIME := 0.8            ## Ten Count: seconds per number of the referee's count.
const COUNT_TO := 10
const GAUNTLET_BREAK := 2.5        ## Gauntlet: seconds between one opponent going down and the next coming out.
const GAUNTLET_RECOVER := 30.0     ## ...and how much damage the runner shakes off in that time.
const BACKSTAGE_SHIFT := 4000.0    ## No Holds Barred: the corridor out the back, this far right of the arena...
const BACKSTAGE_WALLS := Rect2(40.0 + BACKSTAGE_SHIFT, -420.0, 1200.0, 840.0)  ## ...and its walls (x, depth).
const BACKSTAGE_DOOR_X := 1060.0 + BACKSTAGE_SHIFT  ## The ARENA door in its back wall (see Arena._build_backstage()).
const EXIT_WIDTH := 70.0           ## Half the width of the gate (or the door) you walk into...
const EXIT_TIME := 0.4             ## ...and how long you walk into it to go through.
const TRAVEL_COOLDOWN := 3.0       ## Not straight back again.
const CASKET_SPOT := Vector2(1100.0, 430.0)  ## Casket Match: the casket, on the floor in front of the ring (x, depth)...
const CASKET_SIZE := Vector3(170.0, 40.0, 70.0)  ## ...this long, high and deep (2D pixels).
const LID_TIME := 2.0              ## Seconds standing by it to shut the lid.
const CASKET_REACH := 90.0         ## How close to the casket counts as beside it.
const CASKET_DOWN := 0.6           ## Knocked down in the casket: this much longer down...
const CASKET_DOWN_PER_PERCENT := 0.02  ## ...plus this much per 1% (toll()).
const CHAMBER_INTERVAL := 20.0     ## The Chamber: seconds between pods opening.
const CHAMBER_PODS := 6            ## At most this many pods (so 8 wrestlers in all).
## The Chamber's pods round the floor: x, depth (corners first).
const POD_SPOTS := [Vector2(150.0, -390.0), Vector2(1130.0, 390.0), Vector2(1130.0, -390.0), Vector2(150.0, 390.0),
		Vector2(150.0, 0.0), Vector2(1130.0, 0.0)]
const POD_SIZE := Vector3(110.0, 170.0, 100.0)

var main: Node
var match_type: String = ""
var _label: Label                  ## The line under the HUD: the clock and score, or who's next.
var _counts := {}                  ## Ten Count: Wrestler -> seconds the referee's been counting.
var _falls := {}                   ## Iron Man: team -> falls.
var _time_left: float = 0.0
var _sudden_death: bool = false
var _next_in: float = -1.0         ## Gauntlet: seconds until the next opponent (-1: nobody's waiting).
var _beaten: int = 0
var backstage: bool = false        ## No Holds Barred: the fight's in the corridor out the back right now.
var _exit_push := {}               ## No Holds Barred: Wrestler -> seconds walking into the gate (or door).
var _travel_cooldown: float = 0.0
var casket: StageBlock = null      ## Casket Match.
var _lid: float = 0.0              ## How shut it is (1 = won).
var _in_casket: Wrestler = null    ## Who's lying in it.
var _closer: Wrestler = null       ## Who's shutting the lid.
var _pods: Array[StageBlock] = []  ## The Chamber, in the order they open.
var _pod_timer: float = CHAMBER_INTERVAL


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
		"nhb":
			_set_up_nhb()
			_set_up_nhb_weapons()
		"fca":
			_set_up_nhb()
		"hardcore":
			_set_up_weapons([Item.Kind.CHAIR, Item.Kind.KENDO, Item.Kind.TRASH_CAN, Item.Kind.PIPE,
					Item.Kind.GUITAR, Item.Kind.EXTINGUISHER, Item.Kind.CHAIR, Item.Kind.THUMBTACKS])
			main.max_items = 9
		"casket":
			for block in main.props:
				if block.kind == "casket":
					casket = block
			for w in main.wrestlers:
				(main._panels[main.wrestlers.find(w)]["stocks"] as Label).hide()  # Only the lid wins it.
		"chamber":
			main.arena.add_chamber(main.walls, main.get_node("Gameplay/Floor").global_position.y)
			for block in main.props:
				if block.kind == "pod":
					_pods.append(block)
			main.entrant_entered.connect(func(w: Wrestler, _n: int): w.wall_name = "STEEL")
			for w in main.wrestlers:
				w.wall_name = "STEEL"
		"staple":
			_set_up_weapons([Item.Kind.STAPLE_GUN, Item.Kind.STAPLE_GUN, Item.Kind.CHAIR])
		"barbed":
			_set_up_weapons([Item.Kind.BARBED_BAT, Item.Kind.BARBED_BOARD, Item.Kind.CHAIR])
	for w in main.wrestlers:
		_watch(w)
	main.entrant_entered.connect(func(w: Wrestler, _n: int): _watch(w))
	_update_label()


func _watch(w: Wrestler) -> void:
	w.stapled.connect(_on_stapled.bind(w))
	w.barbed_wire.connect(_on_barbed_wire.bind(w))


## Before the arena's built (main._build_venue()): the casket, the
## Chamber's pods, the corridor out the back, the barbed wire. Returns true
## if that's the whole venue (no announce tables).
static func build_venue(m: Node, floor_y: float) -> bool:
	match m.match_type:
		"barbed":
			m.ring.barbed = true
		"casket":
			m._add_prop("casket", Vector2(CASKET_SPOT.x, floor_y - CASKET_SIZE.y), Vector2(CASKET_SIZE.x, CASKET_SIZE.y),
					CASKET_SPOT.y, CASKET_SIZE.z, false)
		"chamber":
			# No announce tables in here: pods instead, one for everyone still to come.
			var waiting: Array = m._rumble_queue
			for i in mini(waiting.size(), CHAMBER_PODS):
				var spot: Vector2 = POD_SPOTS[i]
				var pod: StageBlock = m._add_prop("pod", Vector2(spot.x, floor_y - POD_SIZE.y), Vector2(POD_SIZE.x, POD_SIZE.y),
						spot.y, POD_SIZE.z, false)
				var id: String = waiting[i]["character"]
				pod.set_meta("entrant", Roster.info(id)["tag"] if m.use_roster and Roster.has(id) else "#%d" % (i + 3))
			m._add_ring_steps(floor_y)
			return true
		"nhb", "fca":
			# The corridor out the back: its own floor, road cases and crates.
			var corridor := StageBlock.new()
			corridor.kind = "floor"
			corridor.width = BACKSTAGE_WALLS.size.x + 40.0
			corridor.thickness = 100.0
			corridor.depth = 1400.0
			corridor.position = Vector2(BACKSTAGE_WALLS.get_center().x, floor_y)
			corridor.collision_mask = 0
			m.gameplay.add_child(corridor)
			var x := BACKSTAGE_SHIFT
			m._add_prop("road_case", Vector2(x + 190.0, floor_y - 150.0), Vector2(130.0, 150.0), -330.0, 90.0, false)
			m._add_prop("road_case", Vector2(x + 1090.0, floor_y - 70.0), Vector2(110.0, 70.0), 320.0, 70.0, false)
			m._add_prop("crate", Vector2(x + 900.0, floor_y - 90.0), Vector2(90.0, 90.0), -330.0, 80.0, true)
			m._add_prop("crate", Vector2(x + 400.0, floor_y - 90.0), Vector2(90.0, 90.0), 300.0, 80.0, true)
	return false


## Weapons lying about at the bell: in the ring and out on the floor.
func _set_up_weapons(kinds: Array) -> void:
	var ring: StageBlock = main.ring
	var mat_y: float = ring.global_position.y - 5.0
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y - 5.0
	var spots := [[Vector2(ring.rope_left() + 90.0, mat_y), -60.0], [Vector2(ring.rope_right() - 90.0, mat_y), 60.0],
			[Vector2(180.0, floor_y), 330.0], [Vector2(1100.0, floor_y), -330.0],
			[Vector2(180.0, floor_y), -300.0], [Vector2(1100.0, floor_y), 300.0], [Vector2(640.0, mat_y), 0.0]]
	for i in kinds.size():
		main.spawn_item(kinds[i], spots[i % spots.size()][0], spots[i % spots.size()][1])
	main.max_items = 6


func _on_stapled(w: Wrestler) -> void:
	main.arena.camera.add_shake(0.25)
	main._show_message("STAPLED!", 0.6, "", "", "warn")


func _on_barbed_wire(w: Wrestler) -> void:
	main.arena.camera.add_shake(0.45)
	main.arena.cheer()
	main._show_message("INTO THE BARBED WIRE!", 0.8, "", "", "warn")


func _process(delta: float) -> void:
	if not main._started or main._game_over:
		return
	match match_type:
		"tencount": _update_counts(delta)
		"iron": _update_clock(delta)
		"gauntlet": _update_gauntlet(delta)
		"nhb", "fca": _update_nhb(delta)
		"casket": _update_casket(delta)
		"chamber": _update_chamber(delta)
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
		"chamber":
			var waiting: int = main._rumble_queue.size()
			_label.text = "Everyone's in! Last one left wins." if waiting == 0 else \
					"Next pod opens in %d     (%d still to come)" % [ceili(_pod_timer), waiting]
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
					if number >= 6:
						main._big_message("%d!" % number, 0.7)  # Getting close: big on screen.
					else:
						main._show_message("%d!" % number, 0.7, "ten", "%s IS DOWN: %d" % [main._display_name(w), number])
		elif w.state in [Wrestler.State.HITSTUN, Wrestler.State.GETUP, Wrestler.State.GRABBED, Wrestler.State.FINISHED]:
			pass  # Hold the count.
		else:
			_counts.erase(w)


func _counted_out(w: Wrestler) -> void:
	main.arena.cheer()
	main._last_fall = "TEN COUNT"
	main._big_message("10! %s STAYS DOWN!" % main._display_name(w), 1.2)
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
		main._big_message("TIME! IT'S A TIE.\nSUDDEN DEATH: NEXT FALL WINS!", 2.0)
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


# --- Triple Threat, Four Corners and Tornado Tag ---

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


# --- Wood & Steel ---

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
	main.spawn_item(Item.Kind.LADDER, Vector2(180.0, floor_y), 300.0, true)  # Folded up: carry it in and set it up.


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


## A line for main.gd's struggle bar while something's happening: {text,
## hold (0 to 1)}. Empty when there's nothing.
func struggle() -> Dictionary:
	if match_type == "casket" and _in_casket and _lid > 0.0:
		var text := "%s: MASH TO SIT UP!" % main._display_name(_in_casket)
		if _in_casket.brain != null and _closer:
			text = "%s IS SHUTTING THE CASKET!" % main._display_name(_closer)
		return {"text": text, "hold": _lid}
	if match_type in BACKSTAGE_TRIPS:
		for w in _exit_push:
			return {"text": "%s IS HEADING %s!" % [main._display_name(w), "BACK TO THE RING" if backstage else "TO THE BACK"],
					"hold": _exit_push[w] / EXIT_TIME}
	return {}


# --- No Holds Barred (and Falls Count Anywhere) ---

## The corridor out the back, and the gate to it.
func _set_up_nhb() -> void:
	main.arena.add_backstage_area(main.get_node("Gameplay/Floor").global_position.y, BACKSTAGE_WALLS)
	var wide := Rect2(-250.0, -450.0, BACKSTAGE_WALLS.end.x + 500.0, 1350.0)  # Room for the corridor too.
	main.blast_zone = wide
	for w in main.wrestlers:
		w.blast_zone = wide
	_mark_exits()


## No Holds Barred: weapons at ringside, and more out the back.
func _set_up_nhb_weapons() -> void:
	_set_up_weapons([Item.Kind.CHAIR, Item.Kind.KENDO, Item.Kind.TRASH_CAN])
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y - 5.0
	var x := BACKSTAGE_SHIFT
	for spot in [[Item.Kind.PIPE, 560.0, 150.0], [Item.Kind.EXTINGUISHER, 1120.0, 60.0], [Item.Kind.TABLE, 700.0, -250.0],
			[Item.Kind.KENDO, 860.0, 230.0], [Item.Kind.TRASH_CAN, 320.0, -140.0]]:
		main.spawn_item(spot[0], Vector2(x + spot[1], floor_y), spot[2])
	main.max_items = 10


## Where the way out is from here, for the CPUs (Wrestler meta "exit": x, depth).
func _mark_exits() -> void:
	var exit := Vector2(BACKSTAGE_DOOR_X, BACKSTAGE_WALLS.position.y) if backstage \
			else Vector2(main.ring.global_position.x, main.walls.position.y)
	for w in main.wrestlers:
		w.set_meta("exit", exit)


## Is `w` walking into the way out (the gate in the back barricade, or the
## corridor's ARENA door)?
func _at_exit(w: Wrestler) -> bool:
	if not w.state in [Wrestler.State.NORMAL, Wrestler.State.RUNNING] or not w.is_on_floor() or not w._pressed("up"):
		return false
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	if absf(w.global_position.y - floor_y) > 3.0:
		return false  # In the ring, or up on something.
	var exit: Vector2 = w.get_meta("exit", Vector2.INF)
	return absf(w.global_position.x - exit.x) < EXIT_WIDTH and w.depth <= w.walls.position.y + Wrestler.BODY_DEPTH / 2.0 + 3.0


func _update_nhb(delta: float) -> void:
	_travel_cooldown = maxf(_travel_cooldown - delta, 0.0)
	for w: Wrestler in main.wrestlers:
		if not w.is_in_play() or not _at_exit(w) or _travel_cooldown > 0.0:
			_exit_push.erase(w)
			continue
		_exit_push[w] = _exit_push.get(w, 0.0) + delta
		if _exit_push[w] >= EXIT_TIME and _can_travel():
			go_through(w)
			return


## Only when nobody's in the middle of something (a pin, a hold, a finisher, up a ladder).
func _can_travel() -> bool:
	if main._finishing and is_instance_valid(main._finishing) and main._finishing.state == Wrestler.State.FINISHER:
		return false
	for w: Wrestler in main.wrestlers:
		if w.is_in_play() and not w.state in [Wrestler.State.NORMAL, Wrestler.State.RUNNING, Wrestler.State.HITSTUN,
				Wrestler.State.KNOCKDOWN, Wrestler.State.GETUP, Wrestler.State.DIZZY, Wrestler.State.ATTACK, Wrestler.State.SHIELD]:
			return false
	return true


## Everyone goes through with `mover`: backstage, or back out to ringside.
func go_through(mover: Wrestler) -> void:
	_exit_push.clear()
	_travel_cooldown = TRAVEL_COOLDOWN
	backstage = not backstage
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	var walls: Rect2 = BACKSTAGE_WALLS if backstage else _arena_walls()
	# Coming out of the ARENA door, or through the gate behind the ring.
	var spot := Vector2(BACKSTAGE_DOOR_X, walls.position.y + 60.0) if backstage \
			else Vector2(main.ring.global_position.x, walls.position.y + 60.0)
	var everyone: Array[Wrestler] = []
	everyone.assign(main.wrestlers)
	if main.interference and main.interference.wrestler and main.interference.wrestler.is_in_play():
		everyone.append(main.interference.wrestler)
	var n := 0
	for w in everyone:
		w.walls = walls
		w.respawn_position = Vector2(walls.get_center().x, floor_y)
		if not w.is_in_play():
			continue
		var at := spot
		if w != mover:
			# Behind them through the door: along the corridor (it's at the
			# far end), or either side of the gate.
			n += 1
			var along := -110.0 * n if backstage else 110.0 * ((n + 1) / 2) * (1.0 if n % 2 else -1.0)
			at = spot + Vector2(along, 50.0)
		w.global_position = Vector2(at.x, floor_y - 1.0)
		w.depth = at.y
		w.velocity = Vector2.ZERO
		w.depth_velocity = 0.0
		w._laid_on = null
	main.walls = walls
	main.respawn_position = Vector2(walls.get_center().x, floor_y)
	_mark_exits()
	if main.referee:
		main.referee.position = Vector2(spot.x + 160.0, floor_y)
		main.referee.depth = spot.y + 40.0
	var cam: RingCamera = main.arena.camera
	cam.x_center = (walls.get_center().x - Arena.ORIGIN_2D.x) / Arena.PIXELS_PER_METER
	cam.snap()
	main.arena.cheer()
	main._show_message("THEY'RE FIGHTING BACKSTAGE!" if backstage else "BACK TO THE RING!", 1.4)


## The barricades round ringside (what main.walls was before anyone left).
func _arena_walls() -> Rect2:
	return Rect2(640.0 - Wrestler.BARRICADE_X, Wrestler.BARRICADE_DEPTH, Wrestler.BARRICADE_X * 2.0, -Wrestler.BARRICADE_DEPTH * 2.0)


# --- Casket Match ---

## Who's lying in the casket right now, or null.
func _lying_in_casket() -> Wrestler:
	for w: Wrestler in main.wrestlers:
		if w.is_in_play() and w.state == Wrestler.State.KNOCKDOWN and w._down_on_mat and in_casket(w):
			return w
	return null


## Lying (or standing) on the casket's satin, inside it.
func in_casket(w: Wrestler) -> bool:
	return casket != null and casket.covers(w.global_position.x, w.depth) \
			and absf(w.global_position.y - casket.global_position.y) < 8.0


## Someone on another team standing right by the casket, who can shut it on `victim`.
func _closer_for(victim: Wrestler) -> Wrestler:
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	for w: Wrestler in main.wrestlers:
		if w == victim or not w.is_foe(victim) or not w.is_in_play() or not w.is_on_floor() \
				or not w.state in [Wrestler.State.NORMAL, Wrestler.State.SHIELD, Wrestler.State.TAUNT]:
			continue
		if absf(w.global_position.y - floor_y) > 3.0:
			continue  # Up on the casket (or in the ring): not beside it.
		var gx := absf(w.global_position.x - casket.global_position.x) - casket.width / 2.0
		var gz := absf(w.depth - casket.depth_center) - casket.depth / 2.0
		if gx < CASKET_REACH and gz < CASKET_REACH:
			return w
	return null


func _update_casket(delta: float) -> void:
	if casket == null:
		return
	var victim := _lying_in_casket()
	if victim != _in_casket:
		if _in_casket:
			_in_casket.long_count = false
			if _lid > 0.25 and _in_casket.is_in_play():
				main.arena.cheer()
				main._show_message("%s SITS UP!" % main._display_name(_in_casket), 1.0)
		_in_casket = victim
		if victim:
			# In there, you stay down longer (more the more beaten up you
			# are), and mashing does less: like the Ten Count.
			victim._down_left += CASKET_DOWN + victim.toll() * CASKET_DOWN_PER_PERCENT
			victim.long_count = true
			main.arena.cheer()
			main._big_message("INTO THE CASKET!", 1.0)
	_closer = _closer_for(victim) if victim else null
	if _closer:
		_lid = minf(_lid + delta / LID_TIME, 1.0)
		if _lid >= 1.0:
			_shut()
	elif not victim:
		_lid = maxf(_lid - delta * 3.0, 0.0)  # Thrown back open.
	main.arena.set_casket_lid(casket, _lid)


func _shut() -> void:
	var victim := _in_casket
	victim._down_left = 999.0  # Not getting out of there.
	for w: Wrestler in main.wrestlers:
		w.can_act = false
	main.arena.camera.add_shake(0.6)
	main.arena.cheer()
	main._end_match(_closer, "CASKET")


# --- The Chamber ---

## A pod opens every CHAMBER_INTERVAL (sooner if there's nobody left to
## fight) and whoever's in it comes out.
func _update_chamber(delta: float) -> void:
	if main._rumble_queue.is_empty():
		return
	var in_play: int = main.wrestlers.filter(func(w: Wrestler): return w.state != Wrestler.State.OUT).size()
	if in_play < 2:
		_pod_timer = minf(_pod_timer, 2.0)
	_pod_timer -= delta
	if _pod_timer > 0.0:
		return
	_pod_timer = CHAMBER_INTERVAL
	var opened: int = main.wrestlers.size() - 2
	var pod: StageBlock = _pods[opened] if opened < _pods.size() else null
	var at := Vector2(640.0, main.get_node("Gameplay/Floor").global_position.y)
	var depth := 0.0
	if pod:
		main.arena.open_pod(pod)
		# Out of the door, on the ring side.
		var side := signf(640.0 - pod.global_position.x)
		at.x = pod.global_position.x + side * (pod.width / 2.0 + 35.0)
		depth = pod.depth_center
	main.arena.camera.add_shake(0.3)
	main._bring_out_entrant(at, depth)
