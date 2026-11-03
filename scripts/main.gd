extends Node2D
## The match: sets up the mode picked in the menu (Vs or Training) and the
## match type (Standard, Tag Team, Over the Top or Cash Grab), connects the
## wrestlers to the HUD, runs the "3, 2, 1, GO!" countdown, shows KOs, and
## declares a winner.

# For the crowd, the announcer and sound effects (nothing here plays audio):
signal tag_made(from: Wrestler, to: Wrestler)        ## Tag Team: a tag.
signal entrant_entered(w: Wrestler, number: int)     ## Over the Top: the next entrant comes out.
signal wrestler_eliminated(w: Wrestler)              ## Over the Top: thrown out (over the top or off the screen).
signal briefcase_reach_started(w: Wrestler)          ## Cash Grab: someone's pulling at the briefcase.
signal briefcase_won(w: Wrestler)                    ## Cash Grab: they got it.
signal match_ended(winner: Wrestler, how: String)    ## how: "", "PINFALL", "SUBMISSION", "OVER THE TOP", "BRIEFCASE", "ESCAPE".
signal cage_escaped(w: Wrestler)                     ## Steel Cage: they got out.

## The arena's bounds: its top is the roof (launch someone into it and they
## bump off and fall). The barricades keep everyone in at the sides.
@export var blast_zone := Rect2(-250, -450, 1780, 1350)
@export var respawn_position := Vector2(640, 100)
@export var bag_sprite_sheet: Texture2D   ## What the training punching bag looks like.
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var tournament_scene: String = "res://scenes/bracket.tscn"  ## Where a tournament bout goes back to.
@export_file("*.tscn") var career_scene: String = "res://scenes/career.tscn"  ## Where a career match goes back to.
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"  ## The results card's Change Wrestlers.
@export var use_roster: bool = true           ## Off in scripted tests: default stats, no character picks.
@export var items_enabled: bool = true         ## Chairs, tables and ladders drop in (menu can turn this off).
@export var item_spawn_time := Vector2(7.0, 12.0)  ## Seconds between drops (random in this range).
@export var max_items: int = 2
@export var rumble_interval: float = 12.0      ## Over the Top: seconds between entrants.
@export var rumble_rope_break: float = 560.0   ## Over the Top: hits this hard send you over the ropes.

## Every message shown, big in the middle of the screen ("3", "GO!", "KICK
## OUT!"...) or small on the ticker ("ROPE BREAK!"). MatchAudio listens to
## this for the announcer.
signal message_shown(text: String)

const WRESTLER_SCENE := preload("res://scenes/wrestler.tscn")
const TEAM_COLORS := [Color(1.0, 0.35, 0.3), Color(0.3, 0.6, 1.0)]
const PLAYER_COLORS := [Color(0.3, 0.6, 1.0), Color(1.0, 0.35, 0.3), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25),
		Color(0.85, 0.45, 1.0), Color(0.3, 0.9, 0.9), Color(1.0, 0.6, 0.2), Color(0.9, 0.9, 0.9)]
const START_X := [460.0, 820.0, 560.0, 720.0]
const LOOK_TINTS := [Color(0.75, 1.0, 0.75), Color(1.0, 0.8, 0.6)]  ## Third and fourth wrestler with the same look.

var match_type: String = "standard"  ## See GameSettings.MATCH_TYPES.
var wrestlers: Array[Wrestler] = []    ## Everyone in the match (Over the Top: everyone who's come out so far).
var briefcase: Node2D = null           ## Cash Grab.
var _game_over: bool = false
var match_time: float = 0.0  ## Seconds since the bell (for the results card).
var results: ResultsCard = null  ## The card that comes up when the match is over.
var _started: bool = false
var _message_id: int = 0  # Lets an old message timer know it's been replaced.
var ticker: MatchTicker                ## The small callouts, bottom left (scripts/match_ticker.gd).
var last_message: String = ""          ## The latest message, big or on the ticker.
var _training: bool = false
var _combo: int = 0
var _best_combo: int = 0
var _combo_damage: float = 0.0
var _item_timer: float = 5.0
var _looks_used := {}                  ## "hank:0" -> how many wear that look.
var _panels: Array[Dictionary] = []    ## HUD labels for each wrestler, in order.
var _rumble_queue: Array[Dictionary] = []  ## Entrants still to come out.
var _rumble_timer: float = 0.0
var _rumble_label: Label
var _ladder_timer: float = 0.0
var _case_holder: Wrestler = null
var _last_fall: String = "PINFALL"      ## How the last stock was lost ("PINFALL" or "SUBMISSION"), for the winner screen.
## The barricades around ringside: x left to right, y is depth back to front.
var walls := Rect2(640.0 - Wrestler.BARRICADE_X, Wrestler.BARRICADE_DEPTH, Wrestler.BARRICADE_X * 2.0, -Wrestler.BARRICADE_DEPTH * 2.0)
var props: Array[StageBlock] = []      ## Announce tables (backstage: crates, road cases; the shed's roof panels).
## Satan's Shed: its walls (x, and depth as y), the roof's y and the door's x.
var shed := Rect2()
const SHED_TOP := 90.0
const SHED_DOOR_X := 1000.0

@onready var p1: Wrestler = $Gameplay/Player1
@onready var p2: Wrestler = $Gameplay/Player2
@onready var message: Label = $HUD/Message
@onready var ring: StageBlock = $Gameplay/Ring
@onready var arena: Arena = $Arena
@onready var gameplay: Node2D = $Gameplay
@onready var training_info: Label = $HUD/TrainingInfo
var pause_menu: PauseMenu  ## Esc / Start: move list, hitboxes, training weapons.
var replay: Replay  ## The pause menu's instant replay of the last few seconds.
var referee: Referee = null  ## The ref in the ring (only when pins count).
var tag_brawl: TagBrawl = null  ## Tag team: partners brawling outside (scripts/tag_brawl.gd).
var commentators: Commentators = null  ## At the front announce table (when there is one).
var managers: Array[Manager] = []  ## At ringside with their wrestlers (scripts/manager.gd).
var story: StoryMode = null  ## Story mode: the chapter being played (scripts/story.gd).
var rules: MatchRules = null  ## Ten Count, Iron Man, Tap Out, Wood & Steel, Gauntlet, Triple Threat, Four Corners and the rest (scripts/match_rules.gd).
var count_out: CountOut = null  ## The ref's count-out when someone stays outside the ring (standard rules, scripts/count_out.gd).
var tag_team_of := {}  ## Team (0, 1) -> their TagTeams.TEAMS (or STABLES) key, when the partners are a real team (or stablemates).
var entrance: Entrance = null  ## The ring entrances, while they're on (scripts/entrance.gd).
var rating: MatchRating = null  ## The match's star rating (none in Training).
var blood: Blood = null  ## Who's bleeding (scripts/blood.gd, Settings > Gameplay > Blood).
var booker: BookerGoals = null  ## Career: what the booker wants from this match (scripts/booker_goals.gd).
var celebration: Celebration = null  ## The winner's celebration after the bell (scripts/celebration.gd).
var broadcast: Broadcast = null  ## The show's TV look: title card, bug, lower third (a show with a name only).
var tournament: Tournament = null  ## Tournament mode: the bracket this bout is in (scripts/tournament.gd).
var career: Career = null  ## Career mode: this month's show (scripts/career.gd).
const CROWD_CHAIRS := 14         ## Career: chairs the crowd throws in after you beat The Mangler.
const CROWD_CHAIRS_TIME := 2.5   ## ...over this long (the results wait for them).
const CELEBRATION_TIME := 1.5   ## Extra time on the results for the winner's celebration (scripts/celebration.gd).
const SCREWJOB_DELAY := 1.2      ## Career: how long you hold Bram before the boss calls for the bell.
var interference: Interference = null  ## Run-ins from the back (Vs and Tournament, scripts/interference.gd).
var ambush_node: CareerAmbush = null  ## Career: you run in on someone else's match (scripts/career_ambush.gd).
## The title on the line (a Titles belt), or "": the career's title match, or
## a Vs title match (GameSettings.title_match).
var title_belt: String = ""
var _title_holders: Array = []  ## Who held title_belt when the bell rang.
var _belt_props: Array[BeltProp] = []
## Where it's held (scripts/venue.gd): Vs and Tournament pick it, Career
## by the show, Training is in the gym, and the story's finale in the stadium.
var venue: String = "tv"
var show_title: String = ""  ## The show's name on the apron and over the tunnel.
var side_title: String = ""  ## The brand round the ring (Career: yours; Vs: the venue's show).
const GOAL_SECONDS := 8.0  ## How long a match's "how to win" line stays up after the bell.


func _ready() -> void:
	var settings := get_node_or_null("/root/GameSettings")
	if settings:
		settings.apply_pad_mapping()
		_training = settings.mode == settings.Mode.TRAINING
		items_enabled = items_enabled and settings.items
		if not _training:
			match_type = settings.match_type
		if settings.mode == settings.Mode.TOURNAMENT and settings.tournament:
			tournament = settings.tournament
			match_type = tournament.bout_match_type()
		if settings.mode == settings.Mode.CAREER and settings.career:
			career = settings.career
			match_type = career.match_type()
			if career_scene != "":
				menu_scene = career_scene  # The pause menu's Quit goes back to the career.
		if settings.mode == settings.Mode.STORY:
			story = StoryMode.create(settings.story_chapter)
			match_type = story.match_type()
			items_enabled = items_enabled and story.items_drop()
	if settings:
		venue = _pick_venue(settings)
	# Career mode can turn your wrestler heel (or face) for the run-ins.
	Roster.align_override = {career.wrestler: career.alignment} if career else {}
	title_belt = _title_on_the_line(settings)
	_title_holders = (champions().get(title_belt, []) as Array).duplicate() if title_belt != "" else []

	if _no_ring():
		_clear_out_ring()
	elif match_type == "shed":
		_prepare_shed()
	if story and story.walls() != null:
		walls = story.walls()

	# Who's in the match: one entry per wrestler (Over the Top: per entrant).
	var lineup := _lineup(settings)
	var count := lineup.size()
	if match_type in ["rumble", "gauntlet", "chamber"]:
		_rumble_queue = lineup.slice(2)
		lineup = lineup.slice(0, 2)
	for i in lineup.size():
		var w: Wrestler = p1 if i == 0 else (p2 if i == 1 else _new_wrestler(i))
		_setup_wrestler(w, lineup[i], i, settings)
	if career:
		career.apply_to(wrestlers[0])  # Training, learned moves, wrestling hurt.
		if wrestlers.size() > 1:
			career.apply_to_foe(wrestlers[1])  # A cash-in: the champion's had a match already.
		if career.card.get("screwjob", false) and wrestlers.size() > 1:
			wrestlers[1].held_in_submission.connect(_on_screwjob_hold)  # The boss is at ringside.
	_layout_hud(count)
	if career:
		for w in wrestlers.slice(0, 2):
			if w.percent > 0.0:
				w.percent_changed.emit(w.percent)
	for i in range(wrestlers.size(), count):
		_placeholder_panel(i, _rumble_queue[i - wrestlers.size()])
	if story:
		story.setup(self)  # Before the 3D views exist: it dresses the cast.

	_build_venue()
	arena.backstage = match_type == "backstage"
	arena.street = match_type == "street"
	arena.venue = venue
	arena.show_title = show_title
	arena.side_title = career.brand if career else side_title  # The ring's sides.
	# The 2D gameplay is hidden; players see the 3D arena built from it.
	arena.setup(ring, $Gameplay/Floor, wrestlers, walls)
	if match_type == "shed":
		arena.add_shed(shed, SHED_TOP, SHED_DOOR_X, $Gameplay/Floor.global_position.y)
	gameplay.visible = false
	if not _no_ring() and p1.pins_allowed:
		referee = Referee.new(self)  # Counts pins, checks holds, breaks up rope breaks.
		add_child(referee)
	var desk := Commentators.front_table(props)
	if desk:
		commentators = Commentators.new(self, desk)  # Two guys in headsets at the front announce table.
		add_child(commentators)
	_add_managers(settings)
	ticker = MatchTicker.new()
	ticker.setup(self)
	$HUD.add_child(ticker)
	_build_cinematic_overlay()
	_build_struggle_bar()
	# The ring's four corners: climb the turnbuckle and dive off the top.
	for x in ([] if _no_ring() else [ring.rope_left() + 10.0, ring.rope_right() - 10.0]):
		for z in [ring.rope_back() + 10.0, ring.rope_front() - 10.0]:
			var t := Item.new()
			t.kind = Item.Kind.TURNBUCKLE
			t.position = Vector2(x, ring.global_position.y)
			t.depth = z
			gameplay.add_child(t)
	if _training:
		_meters[1].hide()  # The bag doesn't need one.
	match match_type:
		"tag": _setup_tag()
		"rumble": _setup_rumble()
		"cash", "tlc": _setup_cash()
		"cage": _setup_cage()
		"shed": _setup_shed()
	if _teams():
		_setup_tag_teams()
	if MatchRules.TYPES.has(match_type) and not _training:
		rules = MatchRules.new()
		rules.setup(self)
		add_child(rules)
	var ambush := career != null and career.is_ambush()
	if CountOut.TYPES.has(match_type) and not _training and not story and not _no_ring() and not ambush:
		count_out = CountOut.new()
		count_out.setup(self)
		add_child(count_out)
	var booked: Dictionary = career.run_in() if career else {}
	if ambush:
		ambush_node = CareerAmbush.new()  # Career: you run in on their match.
		ambush_node.setup(self)
		add_child(ambush_node)
	elif settings and not story and not _training and (settings.interference > 0 or not booked.is_empty()) \
			and Interference.ALLOWED.has(match_type) and use_roster:
		interference = Interference.new()
		interference.setup(self, settings.interference, booked)  # Career: the booked run-in, if any.
		add_child(interference)

	# Sound: hits, the crowd and the announcer (see scripts/match_audio.gd).
	var match_audio := MatchAudio.new()
	match_audio.setup(wrestlers, ring, _training, Venue.get_info(venue)["crowd_volume"])  # The same array, so Over the Top entrants are heard too.
	add_child(match_audio)
	if not _training:
		# The star rating in the top-right corner (scripts/match_rating.gd).
		rating = MatchRating.new()
		rating.show_card = false  # The results card shows it (_show_results).
		rating.setup(self)
		$HUD.add_child(rating)
		blood = Blood.new()
		blood.setup(self, settings.blood if settings else "on")
		add_child(blood)
		if career:
			booker = BookerGoals.new()
			booker.setup(self, career)
			$HUD.add_child(booker)
		if not story:
			celebration = Celebration.new()
			celebration.setup(self)
			add_child(celebration)
	if (show_title != "" or side_title != "") and not _training and not story:
		broadcast = Broadcast.new()
		broadcast.setup(show_title if show_title != "" else side_title, "Live from the %s" % Venue.get_info(venue)["name"], _broadcast_matchup(), _broadcast_details())
		$HUD.add_child(broadcast)

	_update_controls_label()
	apply_hitbox_setting()
	pause_menu = PauseMenu.new()
	pause_menu.setup(self)
	add_child(pause_menu)
	replay = Replay.new()
	replay.setup(self)
	add_child(replay)  # After the pause menu, so it gets Esc first while it's playing.
	if story:
		add_child(story)  # Plays the opening cut-scene, then starts the fight.
	else:
		_countdown()


## One entry per wrestler: {slot, level ("" for a human), character, team}.
## Without settings (scene run on its own with F6) it's a 2-player Vs match.
func _lineup(settings: Node) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if story:
		return story.lineup()
	if tournament:
		return tournament.bout_lineup()
	if career:
		return career.lineup()
	if settings == null or _training:
		for i in 2:
			list.append({"slot": i, "level": "", "character": "", "team": i})
		if settings:
			list[0]["character"] = settings.characters[0]
			list[0]["outfit"] = settings.outfits[0]
		return list
	for slot in settings.active_slots():
		var team: int = settings.team_of(slot) if _teams() else slot
		if match_type == "gauntlet":
			team = 0 if list.is_empty() else 1  # Player 1 against everyone else.
		list.append({"slot": slot, "level": settings.cpu_difficulty(slot),
				"character": settings.characters[slot], "outfit": settings.outfits[slot], "team": team,
				"manager": settings.managers[slot]})
	if match_type in ["rumble", "gauntlet", "chamber"]:
		var level: String = settings.rumble_cpu.trim_prefix("CPU ").to_lower()
		var total: int = settings.rumble_entrants
		if match_type == "chamber":
			total = mini(total, MatchRules.CHAMBER_PODS + 2)
		while list.size() < total:
			list.append({"slot": list.size(), "level": level, "character": Roster.ids().pick_random(),
					"team": 1 if match_type == "gauntlet" else list.size()})
	return list


## Managers at ringside, one with each wrestler who has one: the player's
## pick in Vs (their wrestler's own by default), the career's booking, or
## everyone's own in a tournament. Not in the Rumble, the Gauntlet or the
## Chamber (too many people), and not where there's no ring.
func _add_managers(settings: Node) -> void:
	if settings == null or not use_roster or _no_ring() or story or _training or not settings.managers_on \
			or match_type in ["rumble", "gauntlet", "chamber"]:
		return
	var used := {}
	var per_side := {}
	for w in wrestlers:
		var id := Managers.resolve(str(w.get_meta("manager", Managers.AUTO)), w.character)
		if id == "" or used.has(id):
			continue  # (Nobody can be in both corners.)
		used[id] = true
		var side := w.global_position.x < ring.global_position.x
		var m := Manager.new(self, id, w, int(per_side.get(side, 0)))
		m.against = bool(w.get_meta("manager_against", false))
		per_side[side] = int(per_side.get(side, 0)) + 1
		managers.append(m)
		add_child(m)


## The manager who came out with `w`, or null.
func manager_of(w: Wrestler) -> Manager:
	for m in managers:
		if m.client == w:
			return m
	return null


## Players 3 and up come from the same scene as Player 1 and 2.
func _new_wrestler(i: int) -> Wrestler:
	var w: Wrestler = WRESTLER_SCENE.instantiate()
	w.player_prefix = "p%d_" % (i + 1)  # A human's is set from their slot in _setup_wrestler.
	w.sprite_sheet = p1.sprite_sheet if i % 2 == 0 else p2.sprite_sheet
	w.position = Vector2(START_X[i % START_X.size()], _start_y())
	w.start_facing = 1 if w.position.x < 640.0 else -1
	gameplay.add_child(w)
	return w


func _setup_wrestler(w: Wrestler, info: Dictionary, i: int, settings: Node) -> void:
	wrestlers.append(w)
	w.blast_zone = blast_zone
	w.respawn_position = respawn_position
	w.ring = ring
	w.ringside = $Gameplay/Floor
	w.walls = walls
	if _no_ring():
		w.global_position.y = _start_y()
		w.respawn_position = Vector2(640.0, _start_y())
		w.wall_name = "WALL"
	w.team = info["team"]
	w.set_meta("entry", i + 1)
	w.set_meta("entrant", info.get("entrant", -1))  # Tournament: who they are in the bracket.
	w.set_meta("manager", info.get("manager", Managers.AUTO))  # Who comes out with them (_add_managers).
	w.set_meta("manager_against", info.get("manager_against", false))
	var slot: int = info.get("slot", i)
	w.body_color = TEAM_COLORS[w.team] if _teams() else PLAYER_COLORS[i % PLAYER_COLORS.size()]
	w.pins_allowed = match_type in ["standard", "tag", "backstage", "shed", "iron", "gauntlet", "triple", "fatal4", "tornado", "nhb", "chamber", "staple", "barbed", "fca", "hardcore"]
	w.pins_in_ring = not match_type in CountOut.PINS_ANYWHERE  # Out on the floor, roll them back in first.
	w.rope_breaks = match_type in ["standard", "tag", "iron", "tapout", "gauntlet", "triple", "fatal4", "tornado"]  # No DQ anywhere else: the ropes don't save you.
	if match_type == "shed":
		w.shed = shed
		w.shed_top = SHED_TOP
		w.shed_door_x = SHED_DOOR_X
		w.respawn_position = Vector2(640.0, 300.0)  # Under the roof.
		w.wall_name = "STEEL"
	w.cage = match_type == "cage"
	w.break_ups = match_type in ["triple", "fatal4", "tornado"]
	if match_type == "rumble":
		w.rope_break_speed = rumble_rope_break
	var level: String = info["level"]
	if level != "":
		w.brain = CpuBrain.new(level)
		w.brain.match_type = "cash" if match_type == "tlc" else match_type
		w.tag = "CPU%d" % (i + 1)
	elif settings and slot < settings.PLAYERS:
		# A human reads their own slot's controls, whichever wrestler they are
		# (in a tournament bout, Player 3 can be the first one out).
		w.player_prefix = "p%d_" % (slot + 1)
		w.tag = "P%d" % (slot + 1)
	if settings and not _training:
		w.stocks = 1 if match_type in ["rumble", "gauntlet", "chamber"] or career else settings.stocks
	w.infinite_stocks = match_type in ["cash", "cage", "tlc", "iron", "triple", "fatal4", "tornado", "casket"]
	_apply_look(w, info["character"], int(info.get("outfit", 0)))
	if _training and i == 1:
		# Player 2 becomes a punching bag: never moves, never runs out of stocks.
		w.brain = CpuBrain.new("bag")
		w.infinite_stocks = true
		w.tag = "BAG"
		if bag_sprite_sheet:
			w.sprite_sheet = bag_sprite_sheet
		p1.infinite_stocks = true
		w.got_hit.connect(_on_bag_hit)
	# Rumble a human player's controller when they get hit or slammed.
	if settings and level == "" and slot < settings.PLAYERS:
		w.got_hit.connect(func(damage: float):
			if w.brain == null: settings.rumble(slot, 0.4, minf(damage / 15.0, 1.0), 0.15))
		w.slammed.connect(func(strength: float):
			if w.brain == null: settings.rumble(slot, 0.2, minf(strength / 500.0, 1.0), 0.25))
		# A long pulse when the finisher's ready, a light buzz when you can
		# reverse something, a thump on each count of a pin you're in, and a
		# growing shake while you're stuck in a submission.
		w.finisher_ready_changed.connect(func(ready: bool):
			if ready and w.brain == null: settings.rumble(slot, 0.5, 0.5, 0.4))
		w.reversal_chance.connect(func():
			if w.brain == null: settings.rumble(slot, 0.45, 0.0, 0.1))
		w.being_counted.connect(func(count: int):
			if w.brain == null: settings.rumble(slot, 0.2, 0.3 + 0.2 * count, 0.18))
		w.pin_count.connect(func(count: int):
			if w.brain == null: settings.rumble(slot, 0.25, 0.0, 0.1))
		w.held_in_submission.connect(_rumble_submission.bind(w, slot))
	w.got_hit.connect(func(damage: float): arena.camera.add_shake(damage * 0.035))
	w.slammed.connect(func(strength: float):
		arena.camera.add_shake(strength / 1200.0)
		if strength >= 300.0:
			arena.camera.punch(strength / 1500.0))
	w.struck.connect(func(_at: Vector2, power: float, _dir: int, blocked: bool):
		if not blocked and power >= 9.0:
			arena.camera.punch(power / 50.0))
	w.high_flying.connect(func(_bonus: float):
		arena.cheer())
	w.table_broken.connect(func(): _through_a_table(0.75))
	w.prop_broken.connect(func(block: StageBlock):
		_through_a_table(1.0 if block.kind == "announce_table" else 0.8))
	w.missed_dive.connect(func(): _show_message("MISSED! THROUGH THE TABLE", 1.0))
	w.sprayed.connect(func(): arena.spray_cloud(w))
	w.tacks_spilled.connect(func(where: Vector2, z: float): spawn_item(Item.Kind.TACKS, where, z))
	w.tacked.connect(_on_tacked.bind(w))
	w.wall_crash.connect(func(hard: bool):
		arena.camera.add_shake(0.8 if hard else 0.4)
		if hard:
			arena.cheer())
	w.eliminated.connect(_check_winner)
	w.stock_lost.connect(_on_stock_lost.bind(w))
	w.went_over_top.connect(_on_over_top.bind(w))
	w.tagged_out.connect(_on_tag.bind(w))
	w.reaching_for_briefcase.connect(func():
		_show_message("%s REACHES FOR IT!" % _display_name(w), 0.8)
		briefcase_reach_started.emit(w))
	w.grabbed_briefcase.connect(_on_briefcase_grabbed.bind(w))
	_connect_pins(w)


## The wrestler they picked (or a random one), in the outfit they picked.
## Two wearing the same outfit: the second gets the next one nobody has on
## (mirror matches); once they're all taken, they get tinted too.
func _apply_look(w: Wrestler, id: String, outfit: int = 0) -> void:
	if not use_roster or not Roster.has(id):
		return
	var count := Roster.outfit_count(id)
	outfit = posmod(outfit, count)
	if _looks_used.get("%s:%d" % [id, outfit], 0) > 0:
		var fewest := outfit
		for k in count:
			var o := (outfit + 1 + k) % count
			if _looks_used.get("%s:%d" % [id, o], 0) < _looks_used.get("%s:%d" % [id, fewest], 0):
				fewest = o
		outfit = fewest
	var key := "%s:%d" % [id, outfit]
	var n: int = _looks_used.get(key, 0)
	_looks_used[key] = n + 1
	Roster.apply(w, id, outfit == 1)
	if outfit > 1:
		w.sprite_sheet = Roster.outfit_sheet(id, outfit)
	w.set_meta("outfit", outfit)
	if n > 0:
		w.tint = LOOK_TINTS[(n - 1) % LOOK_TINTS.size()]
	w.belt = Titles.belt_of(id, champions())
	if w.belt != "":
		w.belt_sheet = Roster.outfit_belt_sheet(id, outfit, w.belt)  # Worn on the way to the ring.


# --- Championships (scripts/titles.gd) ---

## Who holds the belts in this match's world: belt -> Roster ids. The career's
## champions in Career mode, the Vs champions in Vs and Tournament, nobody in
## the story (it has its own) or Training.
func champions() -> Dictionary:
	if career:
		return career.belts
	if story or _training or not use_roster:
		return {}
	return Titles.vs_belts()


func _title_on_the_line(settings: Node) -> String:
	if career:
		return String(career.card.get("title", ""))
	if settings == null or settings.mode != settings.Mode.VS or not use_roster:
		return ""
	var belt: String = settings.title_match
	return belt if belt != "" and Titles.allowed(belt, match_type) else ""


## A title match is over: "AND THE NEW ..." or "AND STILL ...", the Vs belts
## change hands, and the winners hold it up.
func _title_result(winner: Wrestler) -> String:
	if title_belt == "":
		return ""
	var ids: Array = []
	var holders: Array[Wrestler] = []
	for w in wrestlers:
		if w.team == winner.team and w.character != "":
			ids.append(w.character)
			holders.append(w)
	var kept := ids.any(func(id): return _title_holders.has(id))
	if not career:
		Titles.crown_vs(title_belt, ids.slice(0, 2 if title_belt == "tag" else 1))
	# (A career sorts its own belts out, in Career.report().)
	holders = holders.slice(0, 2 if title_belt == "tag" else 1)
	for i in wrestlers.size():  # The belt moves over on the HUD.
		var w := wrestlers[i]
		if w in holders:
			w.belt = title_belt
		elif w.belt == title_belt:
			w.belt = ""
		if i < _panels.size():
			_belt_icon(w, _panels[i]["name"])
	_hold_up_belts(holders)
	return ("AND STILL %s!" if kept else "AND THE NEW %s!") % _champ_title(title_belt)


## "WORLD HEAVYWEIGHT CHAMPION", "TAG TEAM CHAMPIONS"...
func _champ_title(belt: String) -> String:
	return "%s CHAMPION%s" % [String(Titles.NAMES[belt]).to_upper().trim_suffix(" CHAMPIONSHIP"), "S" if belt == "tag" else ""]


func _hold_up_belts(holders: Array) -> void:
	await get_tree().create_timer(1.2, false).timeout  # Let the bell ring first.
	if not is_inside_tree():
		return
	for w: Wrestler in holders:
		if not is_instance_valid(w) or w.state == Wrestler.State.OUT:
			continue
		w.can_act = false
		var prop := BeltProp.new(title_belt, self)
		arena.add_child(prop)
		prop.hold(w)
		_belt_props.append(prop)
	arena.cheer()
	if not holders.is_empty():
		var at := Arena.to_3d(holders[0].global_position, holders[0].depth)
		arena.spotlight_on(at, 2.0)
		arena.camera.shot = {"focus": at + Vector3(0, 0.8, 0), "distance": 5.5, "tilt": 0.25, "speed": 2.0}


# --- The arena around the ring ---

## Which venue (and the show's name, for the apron): see `venue`.
func _pick_venue(settings: Node) -> String:
	if _training:
		return "gym"
	if career:
		show_title = career.show_name()
		return Venue.for_career(career)
	if story:
		var v := story.venue()
		show_title = "The Massive Show" if v == "stadium" else ""
		return v
	var v := Venue.pick(settings.venue)
	show_title = "The Massive Show" if v == "stadium" else ""
	# Vs and Tournament: whose show each venue is (the gym's just a gym).
	side_title = {"tv": Career.BRANDS[0], "arena": Career.BRANDS[1]}.get(v, "")
	if RingDesign.apron_text() != "":
		show_title = RingDesign.apron_text()  # Your own ring: your writing on the front.
	return v


const FIRST_PROP_LAYER := 6  ## Physics layers 1-5 are taken (see Wrestler); each prop gets the next one.


## Barricades all the way round (nobody falls out any more) and two announce
## tables at ringside: one in front of the ring, one on the left.
func _build_venue() -> void:
	var floor_y: float = $Gameplay/Floor.global_position.y
	if story and story.build_venue(floor_y):
		return
	if match_type == "backstage":
		_build_backstage(floor_y)
		return
	if match_type == "shed":
		_build_shed_roof()
	if MatchRules.build_venue(self, floor_y):
		return
	_add_prop("announce_table", Vector2(640.0, floor_y - 80.0), Vector2(300.0, 80.0), 445.0, 80.0, true)
	_add_ring_steps(floor_y)


## Steel steps up to the apron in two opposite corners (front right, back
## left), like a real ring. Three treads, each a block of its own you can
## stand on, so you hop up them (the entrances walk up the back ones).
const STEP_WIDTH := 80.0
const STEP_TREAD := 30.0

func _add_ring_steps(floor_y: float) -> void:
	if _no_ring() or ring.width <= 0.0:
		return
	var rise := ring.thickness / 4.0
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, -1)]:  # x side, depth side.
		var x := ring.global_position.x + corner.x * (ring.width / 2.0 - STEP_WIDTH / 2.0 - 20.0)
		for i in 3:
			var h := rise * (3 - i)  # Tallest against the ring.
			var d := ring.depth / 2.0 + STEP_TREAD * (i + 0.5)
			_add_prop("steps", Vector2(x, floor_y - h), Vector2(STEP_WIDTH, h), corner.y * d, STEP_TREAD, false)


## Where wrestlers start: on the mat (backstage, on the floor).
func _start_y() -> float:
	return $Gameplay/Floor.global_position.y if _no_ring() else ring.global_position.y


## Backstage and the story's street have no ring.
func _no_ring() -> bool:
	return match_type == "backstage" or match_type == "street"


# --- Backstage Brawl ---

## Backstage there's no ring: it's moved far out of the way (and given no
## size), so nothing stands on it, bounces off its ropes or climbs in.
func _clear_out_ring() -> void:
	ring.has_ropes = false
	ring.width = 0.0
	ring.depth = 0.0
	ring.collision_layer = 0
	ring.global_position = Vector2(640.0, 5000.0)
	walls = Rect2(40.0, -420.0, 1200.0, 840.0)  # The corridor's walls.
	max_items = 6


## The corridor behind the arena: a stack of road cases to dive off, wooden
## crates to slam people through, a catering table, and weapons lying about.
func _build_backstage(floor_y: float) -> void:
	_add_prop("road_case", Vector2(190.0, floor_y - 150.0), Vector2(130.0, 150.0), -330.0, 90.0, false)
	_add_prop("road_case", Vector2(1090.0, floor_y - 70.0), Vector2(110.0, 70.0), 320.0, 70.0, false)
	_add_prop("crate", Vector2(1060.0, floor_y - 90.0), Vector2(90.0, 90.0), -320.0, 90.0, true)
	_add_prop("crate", Vector2(930.0, floor_y - 80.0), Vector2(80.0, 80.0), -340.0, 80.0, true)
	_add_prop("crate", Vector2(400.0, floor_y - 90.0), Vector2(90.0, 90.0), 300.0, 80.0, true)
	var start := {Item.Kind.TABLE: [700.0, -250.0], Item.Kind.PIPE: [560.0, 150.0], Item.Kind.KENDO: [860.0, 230.0],
			Item.Kind.EXTINGUISHER: [1120.0, 60.0], Item.Kind.TRASH_CAN: [320.0, -140.0], Item.Kind.CHAIR: [760.0, 90.0]}
	for kind in start:
		spawn_item(kind, Vector2(start[kind][0], floor_y - 5.0), start[kind][1])


## A solid block on the floor you can stand on (a table, a crate...), `size`
## is width x height. Each one gets its own physics layer.
func _add_prop(kind: String, top_middle: Vector2, size: Vector2, depth_center: float, depth: float, breakable: bool) -> StageBlock:
	var block := StageBlock.new()
	block.kind = kind
	block.width = size.x
	block.thickness = size.y
	block.depth = depth
	block.depth_center = depth_center
	block.breakable = breakable
	block.position = top_middle
	block.prop_layer = FIRST_PROP_LAYER + props.size()
	block.collision_layer = 1 << (block.prop_layer - 1)
	block.collision_mask = 0
	block.top_color = Color(0.3, 0.3, 0.35)
	block.side_color = Color(0.15, 0.15, 0.18)
	gameplay.add_child(block)
	props.append(block)
	return block


# --- Tag team ---

## The first wrestler on each team starts in the ring; their partner waits
## on the apron in the team's corner (red on the left, blue on the right).
func _setup_tag() -> void:
	var first := {}
	for w in wrestlers:
		w.corner = -1 if w.team == 0 else 1
		if first.has(w.team):
			var legal: Wrestler = first[w.team]
			legal.partner = w
			w.partner = legal
			w.go_to_apron()
		else:
			first[w.team] = w
			w.global_position = Vector2(460.0 if w.team == 0 else 820.0, ring.global_position.y)
			w.facing = -w.corner
	if tag_brawl == null:
		tag_brawl = TagBrawl.new(self)  # The partners come down when it spills outside.
		add_child(tag_brawl)
		for w in wrestlers:
			w.corner_grip_started.connect(func(_foe: Wrestler): arena.cheer())
			w.stormed_in.connect(tag_brawl.stormed_in.bind(w))
			w.storm_ins = story == null and not _training  # CPUs come in to save their partner.


func _on_tag(partner: Wrestler, from: Wrestler) -> void:
	arena.cheer()
	_show_message("TAG!", 0.6)
	tag_made.emit(from, partner)


## Two teams of two: a tag match, or a Tornado Tag (all four in at once).
func _teams() -> bool:
	return match_type == "tag" or match_type == "tornado"


## Real tag teams (scripts/tag_teams.gd): partners who are a team on the
## same side get the team's name and their double-team finisher.
func _setup_tag_teams() -> void:
	tag_team_of = {}
	for team in [0, 1]:
		var side: Array[Wrestler] = []
		for w in wrestlers:
			if w.team == team and not w.run_in:
				side.append(w)
		if side.size() != 2:
			continue
		var key := TagTeams.team_of(side[0].character, side[1].character)
		for i in 2:
			var fin := TagTeams.finisher_for(key, side[i].character, side[1 - i].character) if key != "" else ["", false]
			side[i].team_partner = side[1 - i] if fin[0] != "" else null
			side[i].team_finisher = fin[0]
			side[i].team_swap = fin[1]
		if key == "":
			key = TagTeams.stable_of(side[0].character, side[1].character)  # Stablemates: the stable's name.
		if key != "":
			tag_team_of[team] = key


func _team_name(team: int) -> String:
	if tag_team_of.has(team):
		return String(TagTeams.group(tag_team_of[team])["name"]).to_upper()
	var names: Array[String] = []
	for w in wrestlers:
		if w.team == team:
			names.append(_display_name(w))
	return " & ".join(names)


## Shake a human's controller while they're in a submission, harder the
## longer it goes on, until they're out of it.
func _rumble_submission(w: Wrestler, slot: int) -> void:
	var gs := get_node_or_null("/root/GameSettings")
	var held := 0.0
	while gs and is_instance_valid(w) and w.state == Wrestler.State.SUBMITTED and w.brain == null:
		gs.rumble(slot, minf(0.2 + held * 0.08, 0.6), minf(held * 0.1, 0.5), 0.3)
		await get_tree().create_timer(0.25, false).timeout
		held += 0.25


# --- Over the Top (entrants on a timer, over the top rope eliminates) ---

func _setup_rumble() -> void:
	_rumble_timer = rumble_interval
	_rumble_label = Label.new()
	_rumble_label.position = Vector2(0, 176)
	_rumble_label.size = Vector2(1280, 30)
	_rumble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rumble_label.add_theme_font_size_override("font_size", 20)
	_rumble_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_rumble_label.add_theme_constant_override("outline_size", 6)
	$HUD.add_child(_rumble_label)


func _update_rumble(delta: float) -> void:
	if _rumble_queue.is_empty():
		_rumble_label.text = "Everyone's in! Throw them over the top rope."
		return
	# Down to one wrestler in the ring? Don't keep them waiting.
	var in_play := wrestlers.filter(func(w: Wrestler): return w.state != Wrestler.State.OUT).size()
	if in_play < 2:
		_rumble_timer = minf(_rumble_timer, 2.0)
	_rumble_timer -= delta
	var number: int = wrestlers.size() + 1
	_rumble_label.text = "Entrant #%d in %d     (%d of %d)" % [number, ceili(_rumble_timer), wrestlers.size(), wrestlers.size() + _rumble_queue.size()]
	if _rumble_timer <= 0.0:
		_rumble_timer = rumble_interval
		_bring_out_entrant()


## The next entrant comes out on the ringside floor and climbs in (the
## Chamber says where: out of their pod, `at` and `at_depth`).
func _bring_out_entrant(at := Vector2.INF, at_depth := 0.0) -> void:
	var info: Dictionary = _rumble_queue.pop_front()
	var i := wrestlers.size()
	var w := _new_wrestler(i)
	var side := -1.0 if i % 2 == 0 else 1.0
	w.position = Vector2(640.0 + side * 500.0, $Gameplay/Floor.global_position.y)
	if at != Vector2.INF:
		w.position = at
		side = signf(at.x - 640.0)
	w.start_facing = -int(side)
	_setup_wrestler(w, info, i, get_node_or_null("/root/GameSettings"))
	w.depth = at_depth
	_connect_panel(w, i)
	arena.add_wrestler(w)
	w.can_act = true
	w._invincible_left = 1.5
	arena.cheer()
	_show_message("%s ENTERS!" % _display_name(w), 1.4)  # The name starts with their number.
	entrant_entered.emit(w, i + 1)


func _on_over_top(w: Wrestler) -> void:
	if match_type != "rumble" or w.state == Wrestler.State.OUT:
		return
	w._lose_stock()  # One stock in this match: they're out.


# --- Cash Grab (climb the ladder, pull down the briefcase) ---

func _setup_cash() -> void:
	briefcase = Node2D.new()
	briefcase.name = "Briefcase"
	# Hanging over the middle of the ring, right above someone standing on a ladder.
	briefcase.position = Vector2(ring.global_position.x, ring.global_position.y - Item.SIZES[Item.Kind.LADDER].y - 120.0)
	briefcase.set_meta("hanging", true)
	gameplay.add_child(briefcase)
	# A career title ladder match hangs the belt (or a storyline's prize: a contract, a mask).
	arena.add_briefcase(briefcase, String(career.card.get("title", "")) if career else "", String(career.card.get("prize", "")) if career else "")
	for w in wrestlers:
		w.briefcase = briefcase
		_panels[wrestlers.find(w)]["stocks"].hide()  # KOs just send you back in.
	_ladder_timer = 0.0


## Keep one ladder standing under the briefcase: when it gets knocked over,
## another drops in a few seconds later.
func _update_ladders(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("items"):
		var it := node as Item
		if it.kind == Item.Kind.LADDER and (it.mode == Item.Mode.RESTING or it.mode == Item.Mode.FALLING) \
				and absf(it.global_position.x - briefcase.global_position.x) < Wrestler.BRIEFCASE_REACH:  # (Wood & Steel has spares.)
			_ladder_timer = 3.0
			return
	_ladder_timer -= delta
	if _ladder_timer <= 0.0:
		_ladder_timer = 3.0
		spawn_item(Item.Kind.LADDER, Vector2(briefcase.global_position.x + randf_range(-30.0, 30.0), -260.0))


func _on_briefcase_grabbed(w: Wrestler) -> void:
	if _game_over:
		return
	_case_holder = w
	briefcase.set_meta("hanging", false)
	for other in wrestlers:
		other.can_act = false
	w.pose_override = "press_up"  # Hold it up high.
	arena.cheer()
	arena.camera.add_shake(0.4)
	briefcase_won.emit(w)
	_end_match(w, "BRIEFCASE")


# --- Steel Cage (escape to win) ---

func _setup_cage() -> void:
	arena.add_cage(ring)
	for w in wrestlers:
		_panels[wrestlers.find(w)]["stocks"].hide()  # No KOs in here: just get out.
		w.wall_name = "STEEL"
		w.escaped_cage.connect(_on_escaped.bind(w))
		w.dragged_off_cage.connect(func():
			arena.camera.add_shake(0.5)
			arena.cheer())


func _on_escaped(w: Wrestler) -> void:
	if _game_over:
		return
	arena.cheer()
	cage_escaped.emit(w)
	_end_match(w, "ESCAPE")


# --- Satan's Shed (a roofed cell over the ring and ringside) ---

## The shed's walls go where the barricades usually are, and the barricades
## move further out to make room for a walkway round the outside.
func _prepare_shed() -> void:
	shed = Rect2(80.0, -540.0, 1120.0, 1080.0)
	walls = Rect2(20.0, -640.0, 1240.0, 1280.0)
	max_items = 8


## The roof: a 4 x 3 grid of panels you can stand on, and break.
func _build_shed_roof() -> void:
	var cols := 4
	var rows := 3
	var w := shed.size.x / cols
	var d := shed.size.y / rows
	for c in cols:
		for r in rows:
			var panel := _add_prop("roof", Vector2(shed.position.x + w * (c + 0.5), SHED_TOP), Vector2(w, 16.0),
					shed.position.y + d * (r + 0.5), d, true)
			panel.top_color = Color(0.5, 0.5, 0.55)


func _setup_shed() -> void:
	for w in wrestlers:
		w.reached_shed_roof.connect(arena.cheer)
		w.fell_from_shed.connect(func(thrown: bool, _through_roof: bool):
			arena.camera.add_shake(1.0 if thrown else 0.5)
			if thrown:
				arena.cheer())
		w.dragged_off_cage.connect(arena.cheer)
	# Something to hit people with: in the ring, by the ring, and up on the roof.
	var floor_y: float = $Gameplay/Floor.global_position.y
	spawn_item(Item.Kind.CHAIR, Vector2(ring.rope_left() + 90.0, 465.0), -60.0)
	spawn_item(Item.Kind.KENDO, Vector2(ring.rope_right() - 90.0, 465.0), 60.0)
	spawn_item(Item.Kind.PIPE, Vector2(ring.global_position.x, 465.0), ring.rope_back() + 60.0)
	spawn_item(Item.Kind.CHAIR, Vector2(180.0, floor_y - 5.0), 360.0)
	spawn_item(Item.Kind.TABLE, Vector2(1110.0, floor_y - 5.0), -380.0)
	spawn_item(Item.Kind.TABLE, Vector2(440.0, SHED_TOP - 30.0), -120.0)
	spawn_item(Item.Kind.CHAIR, Vector2(860.0, SHED_TOP - 30.0), 160.0)


# --- HUD ---

## Spread the HUD panels across the top: two like before, up to eight for
## Over the Top. The scene has labels for Players 1 and 2; copy them for more.
func _layout_hud(count: int) -> void:
	var names: Array[Label] = [$HUD/P1Name, $HUD/P2Name]
	var percents: Array[Label] = [$HUD/P1Percent, $HUD/P2Percent]
	var stocks: Array[Label] = [$HUD/P1Stocks, $HUD/P2Stocks]
	var width := minf(240.0, 1280.0 / count - 8.0)
	for i in count:
		var panel := {}
		if i < 2:
			panel = {"name": names[i], "percent": percents[i], "stocks": stocks[i]}
		else:
			panel = {"name": names[0].duplicate(), "percent": percents[0].duplicate(), "stocks": stocks[0].duplicate()}
			for key in panel:
				$HUD.add_child(panel[key])
		var center := 1280.0 * (i + 0.5) / count
		for key in panel:
			var label: Label = panel[key]
			label.offset_left = center - width / 2.0
			label.offset_right = center + width / 2.0
		if count > 4:
			(panel["name"] as Label).add_theme_font_size_override("font_size", 16)
			(panel["percent"] as Label).add_theme_font_size_override("font_size", 32)
		panel["center"] = center
		panel["width"] = width
		_panels.append(panel)
	for i in wrestlers.size():
		_connect_panel(wrestlers[i], i)
	if _training:
		$HUD/P2Stocks.hide()
		$HUD/P1Stocks.hide()
		training_info.show()
		_update_training_info()


func _connect_panel(w: Wrestler, i: int) -> void:
	var panel := _panels[i]
	(panel["name"] as Label).text = _display_name(w)
	(panel["name"] as Label).modulate = Color.WHITE
	if i >= 2 or _teams():
		(panel["stocks"] as Label).modulate = w.body_color.lightened(0.2)
	if _teams():
		(panel["name"] as Label).add_theme_color_override("font_color", w.body_color.lightened(0.4))
	if match_type == "rumble" or w.stocks <= 1:
		(panel["stocks"] as Label).hide()  # (One fall and you're done: nothing to count.)
	_connect_hud(w, panel["percent"], panel["stocks"])
	_body_icon(w, panel)
	_connect_finisher(w, i)
	_belt_icon(w, panel["name"])
	_hud_face(w, panel, i)


## Their face beside the percent (scripts/hud_face.gd), four wrestlers or fewer.
func _hud_face(w: Wrestler, panel: Dictionary, i: int) -> void:
	if _panels.size() > 4:
		return
	var face: HudFace = panel.get("face")
	if face == null:
		face = HudFace.new()
		$HUD.add_child(face)
		$HUD.move_child(face, 0)  # Under the labels.
		panel["face"] = face
	var edge: Color = w.body_color.lightened(0.2) if i >= 2 or _teams() else PLAYER_COLORS[i]
	face.setup(w.sprite_sheet if w.character != "" or story else null, edge, panel["center"])
	face.show()


## The little head/body/legs figure left of the percent (see HudBody).
func _body_icon(w: Wrestler, panel: Dictionary) -> void:
	var old: Node = panel.get("body")
	if old and is_instance_valid(old):
		old.queue_free()
	var icon := HudBody.new(w)
	var label: Label = panel["percent"]
	$HUD.add_child(icon)
	var small := _panels.size() > 4
	# Four wrestlers or fewer: their face is left of the percent (_hud_face), so this goes right of it.
	var x: float = label.offset_left + 6.0 if small else float(panel["center"]) + 66.0
	icon.position = Vector2(x, label.offset_top + (4.0 if small else 8.0))
	if small:
		icon.scale = Vector2(0.75, 0.75)
	panel["body"] = icon


## A champion's belt over their name on the HUD.
func _belt_icon(w: Wrestler, name_label: Label) -> void:
	var old := name_label.get_node_or_null("Belt")
	if old:
		old.queue_free()
	if w.belt == "":
		return
	var icon := TextureRect.new()
	icon.name = "Belt"
	icon.texture = Titles.held_texture(w.belt)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(57, 22)
	icon.position = Vector2((name_label.size.x - icon.size.x) / 2.0, -22.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_child(icon)


## Over the Top: entrants who haven't come out yet.
func _placeholder_panel(i: int, _info: Dictionary) -> void:
	var panel := _panels[i]
	(panel["name"] as Label).text = "#%d" % (i + 1)
	(panel["name"] as Label).modulate = Color(1, 1, 1, 0.4)
	(panel["percent"] as Label).text = "-"
	(panel["percent"] as Label).modulate = Color(1, 1, 1, 0.25)
	(panel["stocks"] as Label).hide()
	if panel.has("face"):
		(panel["face"] as Control).hide()


## Dim whoever's on the apron or out of the match.
func _update_panels() -> void:
	for i in wrestlers.size():
		var w := wrestlers[i]
		var alpha := 1.0
		if w.state == Wrestler.State.APRON:
			alpha = 0.55
		elif w.state == Wrestler.State.OUT:
			alpha = 0.3
		(_panels[i]["name"] as Label).modulate.a = alpha
		(_panels[i]["percent"] as Label).modulate.a = alpha
		if _panels[i].has("face"):
			(_panels[i]["face"] as Control).modulate.a = alpha


## "HANK (CPU1)", or just "P1" without a roster pick (scene run on its own).
func _display_name(w: Wrestler) -> String:
	if w.character == "" or story:
		return w.tag
	var tag: String = Roster.info(w.character)["tag"]
	var name := tag if w.tag.begins_with("P") else "%s (%s)" % [tag, w.tag]
	if match_type == "rumble":
		name = "#%d %s" % [w.get_meta("entry", 0), name]
	return name


func _on_bag_hit(damage: float) -> void:
	if p2.last_hit_was_combo and _combo > 0:
		_combo += 1
		_combo_damage += damage
	else:
		_combo = 1
		_combo_damage = damage
	_best_combo = maxi(_best_combo, _combo)
	_update_training_info()


## Training spells out every move along the bottom, with the player's own
## buttons (controller ones if a pad is plugged in). Matches don't show
## controls (the pause menu's move list has them); a match with a special way
## to win gets one line saying how, which fades once the fight's going.
func _update_controls_label() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	var label: Label = $HUD/Controls
	if gs == null:
		return
	var pad := not Input.get_connected_joypads().is_empty()
	var b := func(control: String) -> String:
		return gs.pad_names(0, control) if pad else gs.key_names(0, control)
	label.add_theme_stylebox_override("normal", _strip_style())
	label.modulate = Color.WHITE
	if _training:
		label.offset_top = 616.0
		label.add_theme_font_size_override("font_size", 16)
		label.text = ("Strike [%s]: jab, side = big boot, up = headbutt, down = leg sweep      " +
				"Heavy [%s]: lariat, side = spear, up = uppercut, down = stomp\n" +
				"Up/Down walk around the ring      Jump [%s]      Shield [%s]      Grab [%s], then:  Strike suplex,  Heavy DDT,  Grab whip,  " +
				"Finisher [%s] press,  Shield hip toss,  Jump to leap with them,  hold a direction to aim it\n" +
				"In the air: Strike flying elbow, down = elbow drop      Heavy dropkick, up = rising knee, down = leg drop      " +
				"Holding a chair: Strike swings it, Heavy throws it") % [
				b.call("attack"), b.call("heavy"), b.call("jump"), b.call("shield"), b.call("grab"), b.call("finisher")]
		return
	var goal := ""
	if story:
		goal = story.controls_hint("").replace("Esc: pause, move list", "").strip_edges()
	elif match_type == "shed":
		goal = "SATAN'S SHED: walk into the door (front right) to get out. Outside, walk into the wall to climb it, " + \
				"keep pushing to get on the roof. Beat them up enough and slam them through it."
	elif match_type == "cage":
		goal = "STEEL CAGE: jump at a wall to climb it, keep pushing (or Up) to go over the top, " + \
				"or hold Right + Grab at the door. Grab someone climbing above you to drag them down."
	elif match_type == "backstage":
		goal = "BACKSTAGE: Grab picks up a weapon, Strike swings it, Heavy throws it (the extinguisher sprays). " + \
				"Slam them through the crates!"
	elif MatchRules.GOALS.has(match_type):
		goal = MatchRules.GOALS[match_type]
	label.text = goal
	label.visible = goal != ""
	if goal != "":
		label.offset_top = 664.0
		label.add_theme_font_size_override("font_size", 19)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_fade_goal(label)


## A dark band behind the controls / goal text, so it reads over the ring.
static func _strip_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.02, 0.08, 0.7)
	s.set_corner_radius_all(6)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


## The match's goal stays up for a few seconds after the bell, then goes.
func _fade_goal(label: Label) -> void:
	while not _started and is_inside_tree():
		await get_tree().create_timer(0.25, false).timeout
	await get_tree().create_timer(GOAL_SECONDS, false).timeout
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	await tween.finished
	label.hide()


# --- Meter, signatures and finishers ---

var _meters: Array[Control] = []
var _bars_top: ColorRect
var _bars_bottom: ColorRect
var _banner: Label
var _flash: ColorRect                 ## Full-screen white flash (finisher impacts).
var _finishing: Wrestler              ## Whoever's doing a finisher right now.
var _show_time: float = -1.0          ## How far into it the camera and crowd have got.
var _slow: Array = []                 ## Slow-motion requests: [speed, real seconds left].
var _flash_fade: float = 1.0          ## How fast the white flash fades (alpha per real second).
var _call: Label                      ## Finisher callouts ("UNO...", "TO THE TOP!").
var _call_left: float = 0.0
var _slowed: bool = false             ## We set Engine.time_scale, so we put it back.
var _cinematic_count: int = 0         ## Which cut-scene's bars are up (the latest one takes them down).


## A meter bar under each player's stocks, and a "FINISHER!" prompt when
## their finisher is ready.
func _connect_finisher(w: Wrestler, i: int) -> void:
	var slot := clampi(w.player_prefix.substr(1, 1).to_int() - 1, 0, 3)  # Whose buttons to show.
	var bar_width := minf(160.0, float(_panels[i]["width"]) - 20.0)
	var box := Control.new()
	box.position = Vector2(float(_panels[i]["center"]) - bar_width / 2.0, 154.0 if _panels.size() <= 4 else 140.0)
	$HUD.add_child(box)
	_meters.append(box)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.6)
	back.size = Vector2(bar_width, 12)
	box.add_child(back)
	var fill := ColorRect.new()
	fill.position = Vector2(2, 2)
	fill.size = Vector2(0, 8)
	fill.color = Color(1.0, 0.75, 0.2)
	box.add_child(fill)
	var prompt := Label.new()
	prompt.position = Vector2(bar_width / 2.0 - 120.0, 14)
	prompt.size = Vector2(240, 24)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 16)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 6)
	box.add_child(prompt)
	var finisher_button := func() -> String:
		var gs := get_node_or_null("/root/GameSettings")
		if gs == null or w.brain != null:
			return ""
		var touch := get_node_or_null("TouchControls")
		if touch and touch.visible and slot == 0:
			return ""  # The Finisher button lights up instead.
		var pad := not Input.get_connected_joypads().is_empty()
		return " [%s]" % (gs.pad_names(slot, "finisher") if pad else gs.key_names(slot, "finisher"))
	var refresh := func(_x = null) -> void:
		fill.size.x = (bar_width - 4.0) * w.meter / Wrestler.METER_MAX
		if w.finisher_ready():
			fill.color = Color(1.0, 0.3, 0.2)
			prompt.text = "FINISHER!" + finisher_button.call()
		elif w.meter >= Wrestler.METER_MAX:
			fill.color = Color(1.0, 0.95, 0.4)
			prompt.text = "SIGNATURE: Heavy"
		else:
			fill.color = Color(1.0, 0.75, 0.2)
			prompt.text = ""
	w.meter_changed.connect(refresh)
	w.finisher_ready_changed.connect(refresh)
	refresh.call()
	w.signature_landed.connect(func(_move_name: String):
		arena.cheer()
		if not w.in_signature():
			return
		# Its impact: like a finisher's, a size smaller.
		arena.camera.add_shake(0.6)
		arena.camera.punch(0.7)
		arena.crowd_pop(0.6)
		_screen_flash(0.45, 0.3)
		var victim := w.finisher_target()
		if victim:
			arena.fx.slam(Arena.to_3d(victim.global_position, victim.depth), 1.0)
		_shake_banner()
		var after: Array = w.cinematic().get("impact_slow", [0.4, 0.35])
		_slow_motion(0.04, 0.08)
		_slow_motion(after[0], after[1]))
	w.signature_started.connect(func(move_name: String):
		_finishing = w
		# A smaller version of the finisher's opening.
		_slow_motion(0.08, 0.2)
		_screen_flash(0.3, 0.2)
		arena.camera.punch(0.4)
		arena.camera.add_shake(0.15)
		_play_cinematic(move_name, float(w.cinematic()["duration"]), true))
	w.finisher_started.connect(func(move_name: String):
		_finishing = w
		# Freeze-frame on the setup, a flash, and the name slams in.
		_slow_motion(0.04, 0.4)
		_screen_flash(0.55, 0.3)
		arena.camera.punch(0.6)
		arena.camera.add_shake(0.3)
		arena.spotlight_on(Arena.to_3d(w.global_position, w.depth), 99.0)
		_play_cinematic(move_name, float(w.cinematic()["duration"])))
	w.finisher_call.connect(_callout)
	w.ladder_needed.connect(func(spot: Vector3): _bring_ladder(w, spot))
	w.finisher_missed.connect(func(): _show_message("MISSED!", 0.6))
	w.finisher_beat.connect(func(power: float):
		arena.camera.add_shake(power * 0.03)
		arena.camera.punch(0.35)
		_slow_motion(0.15, 0.1))
	w.finisher_impact.connect(func(_move_name: String):
		arena.camera.add_shake(1.0)
		arena.camera.punch(1.0)
		arena.crowd_pop(1.0)
		_screen_flash(0.85, 0.45)
		var victim := w.finisher_target()
		if victim:
			arena.fx.finisher(Arena.to_3d(victim.global_position, victim.depth))
		_shake_banner()
		# Freeze on the impact for a heartbeat, then slow motion.
		var after: Array = w.cinematic().get("impact_slow", [0.3, 0.6])
		_slow_motion(0.02, 0.14)
		_slow_motion(after[0], after[1]))


func _build_cinematic_overlay() -> void:
	_bars_top = ColorRect.new()
	_bars_bottom = ColorRect.new()
	for bar in [_bars_top, _bars_bottom]:
		bar.color = Color.BLACK
		bar.size = Vector2(1280, 0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$HUD.add_child(bar)
	_banner = Label.new()
	_banner.position = Vector2(0, 636)
	_banner.size = Vector2(1280, 80)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 46)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.hide()
	$HUD.add_child(_banner)
	_banner.pivot_offset = _banner.size / 2.0
	# The callouts go in the top letterbox bar, off the action.
	_call = Label.new()
	_call.position = Vector2(0, 8)
	_call.size = Vector2(1280, 74)
	_call.pivot_offset = _call.size / 2.0
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_call.add_theme_font_override("font", UiStyle.TITLE_FONT)
	_call.add_theme_font_size_override("font_size", 44)
	_call.add_theme_color_override("font_color", Color(1, 1, 1))
	_call.add_theme_color_override("font_outline_color", Color(0.6, 0.05, 0.1))
	_call.add_theme_constant_override("outline_size", 8)
	_call.hide()
	$HUD.add_child(_call)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(1280, 720)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(_flash)


## Somebody went through a table (`big` 0 to 1: an announce table is the
## biggest): the camera jolts, a beat of slow motion so you see the wood fly,
## and the building comes unglued.
func _through_a_table(big: float) -> void:
	arena.camera.add_shake(0.6 + big * 0.4)
	arena.camera.punch(0.4 + big * 0.4)
	arena.crowd_pop(0.6 + big * 0.4)
	if _finishing == null:  # (A finisher has its own slow motion.)
		_slow_motion(0.08, 0.06)
		_slow_motion(0.35, 0.3 + big * 0.2)


## Slammed onto the thumbtacks: a big pop, a glint of tacks flying, and
## (with the blood setting, scripts/blood.gd) maybe a cut.
func _on_tacked(w: Wrestler) -> void:
	_through_a_table(0.4)
	_show_message("ONTO THE THUMBTACKS!", 0.9)
	if arena.fx:
		arena.fx._sparks(Arena.to_3d(w.global_position + Vector2(0, -10), w.depth), 14, 0, Color(0.85, 0.88, 0.95), 1.6)
	var cuts: Object = get("blood")
	if cuts and cuts.has_method("_try_cut"):
		cuts.call("_try_cut", w, "staple")


## Slow the whole game to `speed` for `seconds` of real time. Several can
## overlap: they play one after another, slowest first.
func _slow_motion(speed: float, seconds: float) -> void:
	_slow.append([speed, seconds])


## Real-time slow motion, plus a finisher's own slow-mo windows (hang time).
func _update_time_scale(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001) if _slowed else delta
	_update_flash(real)
	_update_finisher_show()
	var speed := 1.0
	if not _slow.is_empty():
		_slow[0][1] -= real
		if _slow[0][1] <= 0.0:
			_slow.pop_front()
	if not _slow.is_empty():
		speed = _slow[0][0]
	elif _finishing and is_instance_valid(_finishing):
		var t := _finishing.finisher_time()
		if t < 0.0:
			_finishing = null
		else:
			for window in _finishing.cinematic().get("slow", []):
				if t >= window[0] and t < window[1]:
					speed = window[2]
	# Game Speed (GameSettings.game_speed) while the bell is live.
	if _started and not _game_over:
		var settings := get_node_or_null("/root/GameSettings")
		if settings:
			speed *= settings.game_speed
	# Only touch the clock while we're slowing it (so scripts can set their own).
	if speed < 1.0:
		Engine.time_scale = speed
		_slowed = true
	elif _slowed:
		Engine.time_scale = 1.0
		_slowed = false


## A top-rope finisher out on the floor: the ref fetches a ladder from under
## the ring to dive off (with no ref, whoever's doing it goes and gets it).
func _bring_ladder(w: Wrestler, spot: Vector3) -> void:
	var it := spawn_item(Item.Kind.LADDER, Vector2(spot.x, spot.y), spot.z)
	var run := LadderRun.new(it, spot, null if _no_ring() else ring, $Gameplay/Floor.global_position.y, walls)
	if referee:
		referee.bring_ladder(run)
	w.ladder_coming(run, referee == null)


## The finisher's camera angles ("shots") and the crowd popping on its big
## moments ("pops"), from the timeline.
func _update_finisher_show() -> void:
	var t := _finishing.finisher_time() if _finishing and is_instance_valid(_finishing) else -1.0
	if t < 0.0:
		if _show_time >= 0.0:
			arena.camera.cine_shot = ""
		_show_time = -1.0
		return
	var fin := _finishing.cinematic()
	arena.camera.cine_shot = Finishers.shot(fin, t)
	for pop in fin.get("pops", []):
		if _show_time < float(pop[0]) and t >= float(pop[0]):
			arena.crowd_pop(float(pop[1]))
			arena.camera.punch(0.3 * float(pop[1]))
	_show_time = t


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _screen_flash(strength: float, seconds: float) -> void:
	_flash.color.a = maxf(_flash.color.a, strength)
	_flash_fade = strength / maxf(seconds, 0.01)


## The move's name punches onto the screen.
func _slam_banner() -> void:
	_banner.scale = Vector2.ONE * 2.6
	_banner.modulate.a = 0.0


## Shout something mid-finisher. It punches in and fades on real time.
func _callout(text: String) -> void:
	_call.text = text
	_call.show()
	_call.scale = Vector2.ONE * 1.4
	_call.modulate.a = 1.0
	_call.rotation = randf_range(-0.06, 0.06)
	_call_left = 0.9


func _shake_banner() -> void:
	_banner.scale = Vector2.ONE * 1.35


## The flash and the banner run on real time, so slow motion doesn't drag them out.
func _update_flash(real: float) -> void:
	_flash.color.a = maxf(_flash.color.a - _flash_fade * real, 0.0)
	if _call.visible:
		_call_left -= real
		_call.scale = _call.scale.lerp(Vector2.ONE, 1.0 - exp(-16.0 * real))
		_call.modulate.a = clampf(_call_left / 0.3, 0.0, 1.0)
		_call.visible = _call_left > 0.0
	if _banner.visible:
		_banner.scale = _banner.scale.lerp(Vector2.ONE, 1.0 - exp(-14.0 * real))
		_banner.modulate.a = minf(_banner.modulate.a + real * 7.0, 1.0)


## Letterbox bars, the move's name and a close camera for the finisher
## (thinner bars and a smaller name for a signature).
func _play_cinematic(move_name: String, duration: float, signature := false) -> void:
	_cinematic_count += 1
	var mine := _cinematic_count
	arena.camera.cinematic = true
	_banner.text = move_name + "!"
	_banner.add_theme_font_size_override("font_size", 34 if signature else 46)
	_banner.position.y = 650.0 if signature else 636.0  # In the bottom bar.
	# The callouts fit in the top bar (thinner for a signature).
	_call.position.y = 0.0 if signature else 8.0
	_call.size.y = 60.0 if signature else 74.0
	_call.add_theme_font_size_override("font_size", 34 if signature else 44)
	_banner.show()
	_slam_banner()
	message.hide()
	var bars := 60.0 if signature else 90.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_bars_top, "size:y", bars, 0.25)
	tween.tween_property(_bars_bottom, "size:y", bars, 0.25)
	tween.tween_property(_bars_bottom, "position:y", 720.0 - bars, 0.25).from(720.0)
	for node in [$HUD/P1Percent, $HUD/P2Percent, $HUD/Controls]:
		node.modulate.a = 0.3
	await get_tree().create_timer(duration, false).timeout
	if mine != _cinematic_count:
		return  # Another one started (the finisher, straight after the signature): it closes up.
	arena.camera.cinematic = false
	arena.lights_up()
	_banner.hide()
	tween = create_tween().set_parallel()
	tween.tween_property(_bars_top, "size:y", 0.0, 0.3)
	tween.tween_property(_bars_bottom, "position:y", 720.0, 0.3)
	for node in [$HUD/P1Percent, $HUD/P2Percent]:
		node.modulate.a = 1.0
	$HUD/Controls.modulate.a = 0.6


func _update_training_info() -> void:
	training_info.text = "TRAINING     Combo: %d hits, %d%%     Best: %d     R: reset bag     Esc: pause, move list, weapons" \
			% [_combo, int(_combo_damage), _best_combo]


func _connect_hud(w: Wrestler, percent_label: Label, stocks_label: Label) -> void:
	w.percent_changed.connect(_on_percent_changed.bind(percent_label))
	w.stocks_changed.connect(_on_stocks_changed.bind(stocks_label))
	_on_percent_changed(w.percent, percent_label)
	_on_stocks_changed(w.stocks, stocks_label)
	# Fired up (a comeback): flames round their percent.
	var flame := HudFlame.new(w, percent_label)
	percent_label.add_child(flame)
	flame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The lower third's names: "HANK VS DUKE".
func _broadcast_matchup() -> String:
	if career:
		return career.matchup()
	var names: Array[String] = []
	for w in wrestlers:
		names.append(_display_name(w))
	return " vs ".join(names)


## ...and what it is: "Triple Threat  ·  for the TV title".
func _broadcast_details() -> String:
	var bits: Array[String] = [String(GameSettings.MATCH_NAMES.get(match_type, match_type))]
	var title: String = career.card.get("title", "") if career else ""
	if title != "":
		bits.append("for the %s title" % Career.BELT_SHORT.get(title, title))
	return "  ·  ".join(bits)


func _countdown() -> void:
	var entrances := _wants_entrances()
	if broadcast and not _entrance_preview() and (career or entrances):
		message.hide()
		if entrances:
			broadcast.intro()  # The show's title card over the start of the entrances...
		else:
			await broadcast.intro()  # ...or before the bell (not again on a rematch).
	if entrances:
		entrance = Entrance.new(self)
		add_child(entrance)
		var preview := _entrance_preview()
		if preview:  # Create a Wrestler's "Watch entrance": just theirs, then back.
			for w in wrestlers.slice(1):
				w.state = Wrestler.State.OUT
		var walking := wrestlers.slice(0, 1) if preview else wrestlers.duplicate()
		if ambush_node:
			walking = wrestlers.slice(1)  # You're waiting in the back.
		await entrance.run(walking)
		entrance = null
		if preview:
			get_node("/root/GameSettings").entrance_preview = false
			LoadingScreen.go(self, "res://scenes/creator.tscn")
			return
	for text in ["3", "2", "1"]:
		_show_message(text)
		await get_tree().create_timer(0.6, false).timeout
	for w in wrestlers:
		w.can_act = true
	_started = true
	_big_message("GO!", 0.6)
	if broadcast:
		broadcast.lower_third()
	if _training:
		$HUD/P2Name.text = "BAG"


## Entrances play once, when character select starts the match (not on a
## rematch), and only where there's a ring to walk out to.
func _wants_entrances() -> bool:
	var settings := get_node_or_null("/root/GameSettings")
	if settings == null or story or _training or _no_ring():
		return false
	if _entrance_preview():
		settings.entrance_pending = false
		return true
	var pending: bool = settings.entrance_pending
	settings.entrance_pending = false
	return pending and settings.entrances


func _entrance_preview() -> bool:
	var settings := get_node_or_null("/root/GameSettings")
	return settings != null and settings.entrance_preview and not wrestlers.is_empty() \
			and wrestlers[0].character == Roster.PREVIEW_ID


func _process(delta: float) -> void:
	_update_time_scale(delta)
	_update_item_spawns(delta)
	if _started and not _game_over:
		match_time += delta
		if match_type == "rumble":
			_update_rumble(delta)
		elif match_type == "cash" or match_type == "tlc":
			_update_ladders(delta)
	if briefcase:
		_update_briefcase()
	_update_panels()
	if _struggle:
		_update_struggle_bar()
	if _training and Input.is_action_just_pressed("restart"):
		_reset_bag()
	elif _game_over and not tournament and not career and Input.is_action_just_pressed("restart"):
		LoadingScreen.restart(self)
	# F1 swaps to the flat 2D view, handy for checking hitboxes.
	if Input.is_action_just_pressed("toggle_view"):
		gameplay.visible = not gameplay.visible
		arena.visible = not gameplay.visible


## Every so often, drop a chair, table or ladder in from above.
func _update_item_spawns(delta: float) -> void:
	if not items_enabled or _game_over or not _started:
		return
	_item_timer -= delta
	if _item_timer > 0.0:
		return
	_item_timer = randf_range(item_spawn_time.x, item_spawn_time.y)
	var items := get_tree().get_nodes_in_group("items")
	if items.size() >= max_items:
		return
	# Chairs are the most common. Only one table and one ladder at a time.
	var kinds := [Item.Kind.CHAIR, Item.Kind.CHAIR, Item.Kind.TABLE, Item.Kind.LADDER]
	if match_type == "backstage":
		kinds = [Item.Kind.CHAIR, Item.Kind.PIPE, Item.Kind.KENDO, Item.Kind.TRASH_CAN, Item.Kind.EXTINGUISHER, Item.Kind.TABLE,
				Item.Kind.THUMBTACKS]
	if match_type in ["shed", "nhb", "hardcore"]:
		kinds = [Item.Kind.CHAIR, Item.Kind.CHAIR, Item.Kind.PIPE, Item.Kind.KENDO, Item.Kind.TRASH_CAN, Item.Kind.TABLE,
				Item.Kind.THUMBTACKS]
	if match_type == "staple":
		kinds = [Item.Kind.STAPLE_GUN, Item.Kind.STAPLE_GUN, Item.Kind.CHAIR, Item.Kind.TABLE]
	if match_type == "barbed":
		kinds = [Item.Kind.BARBED_BAT, Item.Kind.BARBED_BOARD, Item.Kind.CHAIR, Item.Kind.TABLE]
	if match_type == "tlc":
		kinds = [Item.Kind.CHAIR, Item.Kind.CHAIR, Item.Kind.TABLE, Item.Kind.TABLE, Item.Kind.LADDER]
	if match_type == "cash":
		kinds.erase(Item.Kind.LADDER)  # The Cash Grab looks after its own ladder.
	for it in items:
		if not (it as Item).is_weapon():
			kinds.erase((it as Item).kind)
	if match_type == "backstage" or (rules and rules.backstage):
		# Somebody on the crew tosses one in.
		spawn_item(kinds.pick_random(), Vector2(randf_range(walls.position.x + 80.0, walls.end.x - 80.0), 300.0),
				randf_range(walls.position.y + 60.0, walls.end.y - 60.0), true)
		return
	if match_type == "shed":
		# Thrown in through a gap under the roof, onto the ring.
		spawn_item(kinds.pick_random(), Vector2(randf_range(ring.rope_left() + 60.0, ring.rope_right() - 60.0), SHED_TOP + 60.0),
				randf_range(ring.rope_back() + 50.0, ring.rope_front() - 50.0), true)
		return
	var x := randf_range(ring.global_position.x - ring.width / 2.0 + 60.0, ring.global_position.x + ring.width / 2.0 - 60.0)
	var z := randf_range(ring.rope_back() + 50.0, ring.rope_front() - 50.0)
	# Sometimes it lands out on the ringside floor instead. Where weapon shots
	# are a DQ (count_out), always: nothing gets thrown into the ring.
	if count_out != null or (randf() < 0.25 and match_type != "cage"):
		if randf() < 0.5:
			x = [randf_range(120.0, 260.0), randf_range(1020.0, 1160.0)].pick_random()
		else:
			z = randf_range(ring.depth / 2.0 + 60.0, ring.depth / 2.0 + 250.0)  # Out front.
	spawn_item(kinds.pick_random(), Vector2(x, -80.0), z, true)  # (Tables and ladders come in folded up.)


## Drop an item into the match at `where` (it falls until it lands).
## `folded`: a table or ladder comes in folded up, to be opened up (see Item).
func spawn_item(kind: Item.Kind, where: Vector2, depth: float = 0.0, folded: bool = false) -> Item:
	var it := Item.new()
	it.kind = kind
	it.depth = depth
	it.folded = folded and (kind == Item.Kind.TABLE or kind == Item.Kind.LADDER)
	it.stages = get_tree().get_nodes_in_group("stage_blocks")
	it.position = where
	gameplay.add_child(it)
	arena.add_item_view(it)
	it.toppled.connect(func():
		arena.camera.add_shake(0.5)
		arena.cheer())
	return it


func _reset_bag() -> void:
	p2.percent = 0.0
	p2.percent_changed.emit(0.0)
	p2.global_position = Vector2(820, 470)
	p2.velocity = Vector2.ZERO
	p2.depth = 0.0
	p2.depth_velocity = 0.0
	_combo = 0
	_combo_damage = 0.0
	_update_training_info()


func _on_percent_changed(percent: float, label: Label) -> void:
	label.text = "%d%%" % int(percent)
	# White at 0%, turning red as it climbs, like Smash.
	label.modulate = Color.WHITE.lerp(Color(1.0, 0.15, 0.1), clampf(percent / 225.0, 0.0, 1.0))


func _on_stocks_changed(stocks: int, label: Label) -> void:
	label.text = "● ".repeat(maxi(stocks, 0)).strip_edges()


func _on_stock_lost(w: Wrestler) -> void:
	arena.camera.add_shake(0.8)
	arena.cheer()
	if _game_over:
		return
	if match_type == "rumble" or match_type == "chamber":
		_big_message("%s IS ELIMINATED!" % _display_name(w), 1.0)
		wrestler_eliminated.emit(w)
	elif w.stocks > 0 and not w.infinite_stocks and not story:
		_show_message("%s LOSES A STOCK!" % _display_name(w), 1.0)


## Someone's out of stocks (pinned or made to tap one time too many, or
## thrown out of Over the Top). If only one team is left, they win.
func _check_winner() -> void:
	if _game_over or story:
		return  # (The story decides for itself when the fight's over.)
	if career and _career_player_out():
		return
	if not _rumble_queue.is_empty() and not (match_type == "gauntlet" and wrestlers[0].state == Wrestler.State.OUT):
		return  # More to come (unless the Gauntlet's runner is beaten).
	var teams := {}
	var last: Wrestler = null
	for w in wrestlers:
		if w.state != Wrestler.State.OUT:
			teams[w.team] = true
			last = w
	if teams.size() == 1:
		_end_match(last, "OVER THE TOP" if match_type == "rumble" else _last_fall)


## `how` is how the last stock went ("PINFALL" / "SUBMISSION"), or
## "OVER THE TOP" / "BRIEFCASE".
func _end_match(winner: Wrestler, how: String) -> void:
	if _game_over:
		return
	_game_over = true
	if story:
		match_ended.emit(winner, how)  # The story takes it from here (no "play again").
		return
	if tournament:
		_end_bout(winner, how)
		return
	if career:
		_end_career_match(winner, how)
		return
	var who := _display_name(winner)
	if _teams():
		who = _team_name(winner.team)
	var title := _title_result(winner)
	match_ended.emit(winner, how)
	_show_results(winner, who, _win_words(how), title, "", true)


## "WINS BY PINFALL", "ESCAPES THE CAGE"... (`team`: "WIN" for a tag team).
func _win_words(how: String, team := true) -> String:
	match how:
		"OVER THE TOP": return "WINS OVER THE TOP"
		"BRIEFCASE":
			if career and String(career.card.get("title", "")) != "":
				return "GRABS THE TITLE"
			if career and String(career.card.get("prize", "")) != "":
				return "GRABS THE %s" % String(Career.PRIZE_NAMES.get(career.card["prize"], "PRIZE")).to_upper()
			return "GRABS THE BRIEFCASE"
		"ESCAPE": return "ESCAPES THE CAGE"
		"CASKET": return "SHUTS THE CASKET"
		"AMBUSH": return "LAYS OUT %s" % Career.tag_of(String(career.card.get("ambush", ""))).to_upper() if career else "LAYS THEM OUT"
		"FOUGHT OFF": return "FIGHTS OFF THE AMBUSH"
		"SCREWJOB": return "WINS: %s CALLED FOR THE BELL" % Career.name_of(Career.BOSS).to_upper()
	return ("WIN" if team and _teams() else "WINS") + ("" if how == "" else " BY " + how)


## Tournament: the winner goes through, then it's back to the bracket.
func _end_bout(winner: Wrestler, how: String) -> void:
	var wins := _win_words(how, false)
	var final := tournament.is_final()
	match_ended.emit(winner, how)
	_show_results(winner, _display_name(winner), wins, "AND IS YOUR TOURNAMENT CHAMPION!" if final else "",
			"" if final else "On to the next round...")
	await get_tree().create_timer(4.0 + CELEBRATION_TIME, false).timeout
	if not is_inside_tree():
		return  # Left for the menu (or restarted the bout) from the pause menu.
	tournament.report(int(winner.get_meta("entrant", -1)))
	if tournament_scene != "":  # Empty in tests.
		LoadingScreen.go(self, tournament_scene)


## Career: once you (and your tag partner) are out, the show's over for
## you, so don't make you watch the computer finish an Over the Top.
func _career_player_out() -> bool:
	var others: Wrestler = null
	for w in wrestlers:
		if w.team == 0 and w.state != Wrestler.State.OUT:
			return false
		if w.team != 0 and w.state != Wrestler.State.OUT and others == null:
			others = w
	if others == null:
		return false  # Everyone's out at once: let the usual check sort it.
	_end_match(others, "ELIMINATED" if match_type in ["rumble", "chamber"] else _last_fall)
	return true


## Career: a match on the show you watched (scripts/career_show.gd). Its
## result counts, then it's back to the calendar.
func _end_watched_match(winner: Wrestler, how: String) -> void:
	var who := _team_name(winner.team) if _teams() else _display_name(winner)
	var title := _title_result(winner)
	match_ended.emit(winner, how)
	_show_results(winner, who, _win_words(how), title, "")
	await get_tree().create_timer(4.0, false).timeout
	if not is_inside_tree():
		return
	CareerShow.watched(career, winner.team == 0, rating.final_stars() if rating else 0.0)
	if career_scene != "":  # Empty in tests.
		LoadingScreen.go(self, career_scene)


## Career: write the result down, then it's back to the calendar.
func _end_career_match(winner: Wrestler, how: String) -> void:
	if career.card.has("watch"):
		_end_watched_match(winner, how)
		return
	var won := winner.team == 0
	var wins := _win_words(how)
	var who := _team_name(winner.team) if _teams() else _display_name(winner)
	if how == "ELIMINATED":  # You went out, with others still in it.
		who = _display_name(wrestlers[0])
		wins = "IS ELIMINATED"
	var record := "Record: %d-%d" % [career.wins + (1 if won else 0), career.losses + (0 if won else 1)]
	if career.is_ambush():
		record = "(Not on your record)"

	var title := _title_result(winner) if how != "ELIMINATED" else ""
	match_ended.emit(winner, how)
	_show_results(wrestlers[0] if how == "ELIMINATED" else winner, who, wins, title, record)
	var wait := 4.0 + (CELEBRATION_TIME if won else 0.0)
	if won and career.card.get("crowd", "") == "chairs":
		_crowd_throws_chairs()
		wait += CROWD_CHAIRS_TIME
	await get_tree().create_timer(wait, false).timeout
	if not is_inside_tree():
		return  # Left for the career screen (or restarted) from the pause menu.
	career.card["winner"] = "" if won else winner.character  # (Who got the fall, in a Triple Threat.)
	if booker:
		career.card["stats"] = booker.stats()
	career.report(won, how, rating.final_stars() if rating and not career.is_ambush() else 0.0)
	if career_scene != "":  # Empty in tests.
		LoadingScreen.go(self, career_scene)


## Career, Bram Steele's storyline: you've got him in a hold, and the
## boss at ringside calls for the bell before he can tap (or not).
func _on_screwjob_hold() -> void:
	await get_tree().create_timer(SCREWJOB_DELAY, false).timeout
	if not is_inside_tree() or _game_over or wrestlers.size() < 2:
		return
	var you: Wrestler = wrestlers[0]
	if you.state != Wrestler.State.SUBMITTING or you._hold_target != wrestlers[1]:
		return
	_last_fall = "SUBMISSION"
	_end_match(you, "SCREWJOB")


## Career, The Mangler's storyline: you beat him, and the crowd throws
## their chairs into the ring.
func _crowd_throws_chairs() -> void:
	arena.cheer()
	arena.camera.add_shake(0.3)
	for i in CROWD_CHAIRS:
		var side: float = [-1.0, 1.0].pick_random()
		var x := ring.global_position.x + side * (ring.width / 2.0 + randf_range(120.0, 260.0))
		var z := randf_range(ring.rope_back() + 40.0, ring.rope_front() - 40.0)
		var chair := spawn_item(Item.Kind.CHAIR, Vector2(x, -60.0), z)
		chair.velocity = Vector2(-side * randf_range(200.0, 380.0), -randf_range(250.0, 420.0))  # Over the ropes.
		await get_tree().create_timer(CROWD_CHAIRS_TIME / CROWD_CHAIRS, false).timeout
		if not is_inside_tree():
			return


## The briefcase hangs over the ring until someone pulls it down; then it's
## held up over their head. The camera keeps it in shot while anyone climbs.
func _update_briefcase() -> void:
	if _case_holder:
		briefcase.global_position = _case_holder.global_position + Vector2(0, -128)
	var climbing := wrestlers.any(func(w: Wrestler): return w.state == Wrestler.State.CLIMBING and w.ladder and w.ladder.kind == Item.Kind.LADDER)
	arena.camera.extra_points = [Arena.to_3d(briefcase.global_position)] if climbing or _case_holder else []


# --- Pins and submissions ---

var _struggle: Control
var _struggle_label: Label
var _struggle_escape: ColorRect
var _struggle_hold: ColorRect


func _connect_pins(w: Wrestler) -> void:
	w.pin_started.connect(func(): _show_message("COVER!", 0.6, "pin"))
	w.pin_count.connect(func(count: int):
		arena.camera.add_shake(0.15)
		ticker.forget("pin")
		_big_message("%d!" % count, 0.7 if count < 3 else 0.0))
	w.being_counted.connect(func(count: int): w.set_meta("pin_count", count))
	w.pin_started.connect(func():
		var t := w._hold_target
		if t: t.set_meta("pin_count", 0))
	w.kicked_out.connect(func():
		# The building comes unglued: bigger the nearer it was to 3.
		var near: int = w.get_meta("pin_count", 0)
		_escape_pop(0.55 + 0.2 * near)
		if near >= 2:
			ticker.forget("pin")
			_big_message("KICK OUT!", 0.8)  # A near fall: the big moment.
		else:
			_show_message("KICK OUT!", 0.8, "pin"))
	w.submission_started.connect(func(): _show_message(w.hold_name().to_upper() + "!", 0.8, "hold"))
	w.locked_up.connect(func():
		arena.camera.add_shake(0.15)
		_show_message("LOCK-UP!", 0.6, "lockup"))
	w.lockup_won.connect(func(): arena.cheer())
	w.rolled_up.connect(func():
		arena.camera.add_shake(0.2)
		_show_message("ROLL-UP!", 0.7, "pin"))
	w.ground_strike.connect(func(): arena.camera.add_shake(0.08))
	w.rope_break.connect(func(): _show_message("ROPE BREAK!", 0.8, "hold"))
	w.pin_refused.connect(func(): _show_message("PINS ONLY COUNT IN THE RING", 0.9))
	w.corner_crash.connect(func():
		arena.camera.add_shake(0.25))
	w.corner_splash.connect(func():
		arena.cheer()
		arena.camera.add_shake(0.35))
	w.comeback.connect(func():
		arena.cheer()
		arena.camera.add_shake(0.4))
	w.no_sold.connect(func():
		arena.cheer()
		arena.camera.add_shake(0.25))
	w.parried.connect(func():
		arena.camera.add_shake(0.2))
	w.reversal.connect(func():
		arena.cheer()
		arena.camera.add_shake(0.4))
	w.escaped_submission.connect(_escape_pop.bind(0.8))
	w.pin_won.connect(_on_hold_won.bind(w, "PINFALL"))
	w.submission_won.connect(_on_hold_won.bind(w, "SUBMISSION"))


## Escaped a pin (or a hold) at the last moment: the crowd pops, the camera jolts.
func _escape_pop(strength: float) -> void:
	arena.crowd_pop(minf(strength, 1.0))
	arena.camera.punch(0.35 * strength)
	arena.camera.add_shake(0.25 + 0.3 * strength)


func _on_hold_won(w: Wrestler, how: String) -> void:
	arena.cheer()
	if _training:
		_big_message("3! PINFALL!" if how == "PINFALL" else "TAP OUT!", 1.2)
		await get_tree().create_timer(1.2, false).timeout
		_reset_bag()
		return
	# Pinned or tapped: that's a stock gone (the only way to lose one). Leave
	# them lying there a moment first.
	_big_message("3! PINFALL!" if how == "PINFALL" else "TAP OUT!", 1.0)
	var loser := w.last_victim
	_last_fall = how
	await get_tree().create_timer(1.0, false).timeout
	if loser and is_instance_valid(loser) and loser.is_in_play() and not _game_over:
		loser._lose_stock()


## "MASH TO KICK OUT!": how close the one on the bottom is to escaping, and
## how close the count (or the hold) is to finishing them.
func _build_struggle_bar() -> void:
	_struggle = Control.new()
	_struggle.position = Vector2(440, 470)
	_struggle.hide()
	$HUD.add_child(_struggle)
	_struggle_label = Label.new()
	_struggle_label.size = Vector2(400, 30)
	_struggle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_struggle_label.add_theme_font_size_override("font_size", 22)
	_struggle_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_struggle_label.add_theme_constant_override("outline_size", 8)
	_struggle.add_child(_struggle_label)
	for i in 2:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.6)
		back.position = Vector2(40, 34 + i * 18)
		back.size = Vector2(320, 14)
		_struggle.add_child(back)
		var fill := ColorRect.new()
		fill.position = back.position + Vector2(2, 2)
		fill.size = Vector2(0, 10)
		fill.color = Color(0.4, 0.9, 0.4) if i == 0 else Color(1.0, 0.35, 0.3)
		_struggle.add_child(fill)
		if i == 0:
			_struggle_escape = fill
		else:
			_struggle_hold = fill


func _update_struggle_bar() -> void:
	var line: Dictionary = rules.struggle() if rules and not _game_over else {}
	if not line.is_empty():
		_struggle.show()
		_struggle_label.text = line["text"]
		_struggle_escape.size.x = 0.0
		_struggle_hold.size.x = 316.0 * float(line["hold"])
		return
	for top in wrestlers:
		if top.in_shed() and (top.shed_over > 0.0 or top.door_time > 0.0) and not _game_over:
			_struggle.show()
			_struggle_label.text = "%s IS %s!" % [_display_name(top), "GETTING ON THE ROOF" if top.shed_over > 0.0 else "GOING THROUGH THE DOOR"]
			_struggle_escape.size.x = 0.0
			_struggle_hold.size.x = 316.0 * top.shed_progress()
			return
		if top.is_escaping_cage() and not _game_over:
			_struggle.show()
			var how := "CLIMBING OVER" if top.cage_wall != Vector2.ZERO else "CRAWLING OUT THE DOOR"
			_struggle_label.text = "%s IS %s!" % [_display_name(top), how]
			_struggle_escape.size.x = 0.0
			_struggle_hold.size.x = 316.0 * top.cage_escape_progress()
			return
		if top.can_reach_briefcase() and top.briefcase_pull > 0.0 and not _game_over:
			_struggle.show()
			_struggle_label.text = "%s IS PULLING DOWN THE BRIEFCASE!" % _display_name(top)
			_struggle_escape.size.x = 0.0
			_struggle_hold.size.x = 316.0 * top.briefcase_pull / Wrestler.BRIEFCASE_PULL_TIME
			return
		var bottom: Wrestler = top._hold_target
		if bottom and top.state in [Wrestler.State.PINNING, Wrestler.State.SUBMITTING]:
			_struggle.show()
			var pin := top.state == Wrestler.State.PINNING
			_struggle_label.text = "%s: MASH TO %s!" % [_display_name(bottom), "KICK OUT" if pin else "ESCAPE"]
			if top.state == Wrestler.State.SUBMITTING and top.rope_breaks:
				_struggle_label.text = "%s: MASH TO ESCAPE, OR CRAWL TO THE ROPES!" % _display_name(bottom)
			_struggle_escape.size.x = 316.0 * bottom.escape_ratio()
			_struggle_hold.size.x = 316.0 * top.hold_progress()
			return
	_struggle.hide()


## Hitbox outlines on or off (the pause menu's toggle).
func apply_hitbox_setting() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	if gs:
		for w in [p1, p2]:
			w.show_hitboxes = gs.show_hitboxes


## The match is over: the results card (scripts/results_card.gd). The old
## centre message keeps the same words (hidden), for anything listening.
func _show_results(winner: Wrestler, who: String, wins: String, title: String, footer: String, buttons := false) -> void:
	_message_id += 1
	message.text = "%s %s!%s%s" % [who, wins, "" if title == "" else "\n" + title, "" if footer == "" else "\n" + footer]
	message.hide()
	last_message = message.text
	if ticker:
		ticker.clear()
	message_shown.emit(message.text)
	results = ResultsCard.new()
	results.main = self
	results.winners = wrestlers.filter(func(w: Wrestler): return w.team == winner.team and (_teams() or w == winner))
	results.who = who
	results.how = wins
	results.title_line = title
	results.footer = footer
	results.with_buttons = buttons
	$HUD.add_child(results)




## A callout. With a duration it's a small one, on the ticker (bottom left):
## lines with the same `key` replace each other, and `shown` is what the
## ticker says instead of `text` ("REF'S COUNT: 3" for "3!"). Without one
## it stays big in the middle of the screen (the countdown, the result).
func _show_message(text: String, duration: float = 0.0, key := "", shown := "", tone := "") -> void:
	if duration <= 0.0 or ticker == null:
		_big_message(text, duration)
		return
	last_message = text
	message_shown.emit(text)
	ticker.push(shown if shown != "" else text, duration + 0.6, key, tone)


## Big in the middle of the screen, for the moments that matter: the count,
## a near fall, the finish. With a duration, it hides itself.
func _big_message(text: String, duration: float = 0.0) -> void:
	last_message = text
	if duration <= 0.0 and ticker:
		ticker.clear()  # The result (or the countdown) gets the screen to itself.
	_message_id += 1
	var my_id := _message_id
	message.text = text
	message_shown.emit(text)
	message.show()
	if duration > 0.0:
		await get_tree().create_timer(duration, false).timeout
		if my_id == _message_id:
			message.hide()
