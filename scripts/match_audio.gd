class_name MatchAudio
extends Node
## Listens to a match and turns it into sound: hits, slams, ropes, chairs,
## the crowd and the announcer. main.gd adds one of these; the wrestlers
## don't know it exists.
##
## Most things come from the wrestlers' signals (got_hit, slammed, ...). The
## rest (jumps, landings, whooshes, shields) are spotted by watching each
## wrestler's state change from one physics frame to the next, so the
## fighting code doesn't need any sound calls in it.
##
## The crowd's excitement ("heat") follows the action: big hits and slams
## get them going, quiet stretches calm them down. Once wrestlers have a
## meter (`meter`, 0..100, from the meter update), the fuller
## meter sets how loud the crowd is at least, so a full meter = a crowd on
## its feet, clapping and stomping.

## Moves by how big their whoosh is.
const LIGHT_MOVES := ["jab", "hook", "headbutt", "flying_elbow", "leg_sweep", "grab"]
const HEAVY_MOVES := ["lariat", "running_lariat", "spear", "uppercut", "dropkick", "leg_drop", "chair_shot"]
## Things the main script shows on screen, and what the announcer says.
const MESSAGE_LINES := {"3": "three", "2": "two", "1": "one", "GO!": "go", "HIGH FLYER!": "high_flyer",
		"THROUGH THE TABLE!": "table", "TIMBER!": "timber"}
const STEP_TIME := 0.15          ## Footsteps while running off the ropes.
const LINE_COOLDOWN := 5.0       ## Seconds before the announcer reacts to another slam/chair shot.
const HEAT_DECAY := 0.035        ## Heat lost per second when nothing's happening.

var wrestlers: Array = []
var ring: StageBlock
var training := false

var _audio: Node
var _was := {}                   ## Wrestler -> what it was doing last frame.
var _items := {}                 ## Item -> its mode last frame.
var _action_heat := 0.0
var _last_line := -100.0
var _rope_shake := 0.0
var _meter_full := {}            ## Wrestler -> had a full meter last frame.
var _game_over := false


var crowd_volume: float = 1.0


## `crowd_level`: how loud the venue's crowd is (a gym's is smaller, see Venue).
func setup(the_wrestlers: Array, the_ring: StageBlock, is_training: bool, crowd_level: float = 1.0) -> void:
	wrestlers = the_wrestlers
	ring = the_ring
	training = is_training
	crowd_volume = crowd_level


func _ready() -> void:
	_audio = get_node_or_null("/root/Audio")
	if _audio == null:
		set_physics_process(false)
		return
	for w: Wrestler in wrestlers:
		_listen_to(w)
	var main := get_parent()
	if main.has_signal("message_shown"):
		main.message_shown.connect(_on_message)
	if main.has_signal("match_ended"):
		main.match_ended.connect(func(winner: Wrestler, _how: String): _on_match_won(winner))
	if main.has_signal("entrant_entered"):
		main.entrant_entered.connect(_on_entrant)
	_audio.stop_music()
	# An empty-ish gym for training; a full house for a real match.
	_audio.crowd_start(0.45 if training else crowd_volume)


## Hook up one wrestler's signals (everyone at the start, Over the Top
## entrants as they come out).
func _listen_to(w: Wrestler) -> void:
	w.got_hit.connect(_on_got_hit.bind(w))
	w.slammed.connect(_on_slammed.bind(w))
	w.table_broken.connect(func(): _play("table_break", w))
	w.tacks_spilled.connect(func(_at: Vector2, _z: float): _play("chair_drop", w, -4.0, 1.9))  # A tinkle of tacks.
	w.tacked.connect(func():
		_play("chair_drop", w, 0.0, 1.7)
		_play("ko", w, -3.0))
	w.stock_lost.connect(_on_stock_lost.bind(w))
	w.signature_landed.connect(_on_signature.bind(w))
	w.finisher_started.connect(_on_finisher_started.bind(w))
	w.finisher_impact.connect(_on_finisher_impact.bind(w))
	# Pins and submissions: the attacker's signals...
	w.pin_started.connect(_on_pin_started.bind(w))
	w.pin_count.connect(_on_pin_count.bind(w))
	w.pin_won.connect(_on_hold_won.bind(w, true))
	w.submission_started.connect(_on_submission_started.bind(w))
	w.submission_won.connect(_on_hold_won.bind(w, false))
	# ...and the one underneath.
	w.kicked_out.connect(_on_kicked_out.bind(w))
	w.tapped_out.connect(_on_tapped_out.bind(w))
	w.reversal.connect(_on_reversal.bind(w))
	w.no_sold.connect(func():
		_audio.crowd("pop")
		_add_heat(0.2))
	w.parried.connect(func():
		_play("block", w, 3.0, 1.3)
		_audio.crowd("pop")
		_add_heat(0.15))
	w.taunted.connect(func():
		if _audio:
			_audio.crowd("cheer")
		_add_heat(0.1))
	w.mat_tapped.connect(func(power: float):  # Stomping or slapping the mat, tuning up.
		_play("tune_up", w, linear_to_db(clampf(power / 6.0, 0.6, 1.0))))
	w.springboarded.connect(func():
		_play("rope", w, -2.0, 1.15)
		_play("whoosh_medium", w))
	_was[w] = _snapshot(w)


func _exit_tree() -> void:
	if _audio:
		_audio.crowd_stop()


func _physics_process(delta: float) -> void:
	for w: Wrestler in wrestlers:
		_watch(w, delta)
	_watch_items()
	_watch_ropes()
	_update_heat(delta)


# --------------------------------------------------------- watching moves

func _snapshot(w: Wrestler) -> Dictionary:
	return {
		"state": w.state, "floor": w.is_on_floor(), "vy": w.velocity.y, "move": w.current_move,
		"move_time": w.move_time(), "jumps": w.get("_jumps_left"), "item": w.item,
		"hitlag": w.is_hitlagged(), "step": 0.0,
	}


func _watch(w: Wrestler, delta: float) -> void:
	if not _was.has(w):
		_was[w] = _snapshot(w)
		return
	var was: Dictionary = _was[w]
	var now := _snapshot(w)
	now["step"] = float(was["step"]) - delta
	var pos := w.global_position

	# Starting a move (or the next jab of a string): the swing.
	if w.state == Wrestler.State.ATTACK and (was["state"] != Wrestler.State.ATTACK or w.move_time() < float(was["move_time"])):
		var m := Wrestler.base_move(w.current_move)  # An archetype's own version swings like the move it replaces.
		var size := "medium"
		if m in LIGHT_MOVES:
			size = "light"
		elif m in HEAVY_MOVES:
			size = "heavy"
		_play("whoosh_" + size, w, -2.0 if size == "light" else 0.0)
	# Grabbed someone.
	if w.state == Wrestler.State.HOLDING and was["state"] != Wrestler.State.HOLDING:
		_play("grab", w)
	# Started a throw: hoist them up (or fling them at the ropes).
	if w.state == Wrestler.State.THROWING and was["state"] != Wrestler.State.THROWING:
		_play("throw" if w.current_throw == "irish_whip" else "lift", w)
	# A strike bounced off our shield.
	if w.state == Wrestler.State.SHIELD and w.is_hitlagged() and not was["hitlag"]:
		_play("block", w)
	if was["state"] == Wrestler.State.SHIELD and w.state == Wrestler.State.DIZZY:
		_play("shield_break", w)
		_audio.crowd("gasp")
		_line("shield_break", 0.6)
	# Jumps: one used up. Off the ground = jump, in the air = double jump.
	var jumps = now["jumps"]
	if jumps != null and was["jumps"] != null and int(jumps) < int(was["jumps"]):
		_play("jump" if was["floor"] else "double_jump", w)
	# Landing on our feet (slams and knockdowns have their own sounds).
	if now["floor"] and not was["floor"] and w.state in [Wrestler.State.NORMAL, Wrestler.State.ATTACK, Wrestler.State.RUNNING, Wrestler.State.SHIELD]:
		var fall := clampf(float(was["vy"]) / 900.0, 0.2, 1.0)
		_play("land", w, linear_to_db(fall))
	# Footsteps running off the ropes.
	if w.state == Wrestler.State.RUNNING and now["floor"] and float(now["step"]) <= 0.0:
		_play("step", w, -2.0)
		now["step"] = STEP_TIME
	# Chairs.
	if w.item != null and was["item"] == null:
		_play("chair_pickup", w)
	elif w.item == null and was["item"] != null and is_instance_valid(was["item"]):
		var it: Item = was["item"]
		if it.mode == Item.Mode.THROWN:
			_play("whoosh_heavy", w)
	# Back from a KO.
	if was["state"] == Wrestler.State.RESPAWNING and w.state == Wrestler.State.NORMAL:
		_play("respawn", w)
	_was[w] = now


func _watch_items() -> void:
	var seen := {}
	for it: Item in get_tree().get_nodes_in_group("items"):
		seen[it] = true
		if not _items.has(it):
			it.toppled.connect(func():
				_play("ladder_crash", it)
				_add_heat(0.15))
			_items[it] = it.mode
		var was: int = _items[it]
		# Dropped in from above, or a thrown chair hitting the deck.
		if it.mode == Item.Mode.RESTING and (was == Item.Mode.FALLING or was == Item.Mode.THROWN):
			match it.kind:
				Item.Kind.CHAIR: _play("chair_drop", it)
				Item.Kind.TABLE: _play("land", it, 2.0, 0.6)
				Item.Kind.LADDER: _play("chair_drop", it, 0.0, 0.75)
		if it.mode == Item.Mode.BROKEN and was != Item.Mode.BROKEN and it.kind == Item.Kind.CHAIR:
			_play("chair_drop", it, 2.0, 0.85)  # A wrecked chair clattering away.
		_items[it] = it.mode
	for it in _items.keys():
		if not seen.has(it):
			_items.erase(it)


func _watch_ropes() -> void:
	if ring == null:
		return
	# The ring sets rope_shake back to 1 whenever someone hits the ropes.
	if ring.rope_shake > _rope_shake + 0.05:
		var nearest: Wrestler = null
		var best := INF
		for w: Wrestler in wrestlers:
			var d := minf(absf(w.global_position.x - ring.rope_left()), absf(w.global_position.x - ring.rope_right()))
			if d < best:
				best = d
				nearest = w
		_play("rope", nearest)
	_rope_shake = ring.rope_shake


# ---------------------------------------------------------------- signals

func _on_got_hit(damage: float, w: Wrestler) -> void:
	var attacker := _attacker_of(w)
	if attacker and attacker.state == Wrestler.State.THROWING:
		return  # The slam makes the noise.
	if attacker and attacker.state == Wrestler.State.ATTACK and attacker.current_move == "chair_shot":
		_play("chair_hit", w)
		_play("hit_medium", w, -4.0)
		_add_heat(0.12)
		_audio.crowd("cheer", -3.0)
		_line("chair", 0.5)
		return
	if attacker == null or attacker.state != Wrestler.State.ATTACK:
		# Not a strike: a thrown chair, or a ladder coming down on them.
		var chair := _flying_chair_near(w)
		_play("chair_hit" if chair else "hit_heavy", w)
		_add_heat(0.1)
		if chair:
			_audio.crowd("cheer", -3.0)
		return
	if damage < 6.0:
		_play("hit_light", w)
	elif damage < 10.5:
		_play("hit_medium", w)
	else:
		_play("hit_heavy", w)
		if randf() < 0.3:
			_audio.crowd("cheer", -6.0)
	_add_heat(damage * 0.008)


func _flying_chair_near(w: Wrestler) -> bool:
	for it: Item in get_tree().get_nodes_in_group("items"):
		if it.kind == Item.Kind.CHAIR and it.global_position.distance_to(w.global_position) < 140.0:
			return true
	return false


func _on_slammed(strength: float, w: Wrestler) -> void:
	if strength >= 330.0:
		_play("slam", w)
		_audio.crowd("ooh" if randf() < 0.6 else "cheer", -2.0)
		_add_heat(0.1)
		_line("slam", 0.45)
	elif strength >= 140.0:
		_play("slam_small", w, -6.0)  # A smaller bump: the same mat, softer.
		_add_heat(0.03)
	else:
		_play("land", w, 0.0, 0.8)


func _on_stock_lost(w: Wrestler) -> void:
	_play("ko", w)
	_audio.crowd("pop")
	_add_heat(0.3)
	# The last stock gets its own line ("K.O.!" goes up at the same time).
	if not _game_over and not training:
		if w.stocks == 1:
			_audio.announce("last_stock", 2)
		elif w.stocks > 1:
			_audio.announce("ko", 2)
	elif training:
		_audio.announce("ko", 1)


## Over the Top: the next wrestler comes out to a pop and their name.
func _on_entrant(w: Wrestler, _number: int) -> void:
	_listen_to(w)
	_audio.crowd("pop", -2.0)
	_add_heat(0.2)
	if w.character != "":
		_audio.announce(Roster.voice(w.character), 2)


## The match is over (main.gd's match_ended: stocks, a 3-count, a tap out...).
func _on_match_won(winner: Wrestler) -> void:
	if _game_over:
		return
	_game_over = true
	var lines := ["game", "winner"]
	if winner and winner.character != "" and Roster.voice(winner.character) != "":
		lines.append(Roster.voice(winner.character))
	_audio.play("bell_end")
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	_audio.announce_sequence(lines, 0.35)
	_audio.crowd("pop")
	# Their entrance music plays them out, like on TV.
	if winner and winner.character != "":
		await get_tree().create_timer(2.6).timeout
		if is_inside_tree():
			_audio.play_music(Roster.theme(winner.character))


# ------------------------------------------------- pins and submissions

func _on_pin_started(w: Wrestler) -> void:
	_play("grab", w)
	_play("land", w, 0.0, 0.8)
	_audio.announce("cover", 2)
	_add_heat(0.15)


## The referee's hand hits the mat. The crowd counts along, louder each time.
func _on_pin_count(count: int, w: Wrestler) -> void:
	_play("mat_slap", w, -3.0 + count * 1.5)
	_audio.announce(["one", "two", "three"][clampi(count, 1, 3) - 1], 4)
	_add_heat(0.12 * count)
	if count == 2:
		_audio.crowd("gasp", -2.0)


func _on_kicked_out(w: Wrestler) -> void:
	_play("whoosh_heavy", w)
	_audio.crowd("pop")
	_audio.announce("kick_out", 5)
	_add_heat(0.25)


func _on_submission_started(w: Wrestler) -> void:
	_play("grab", w)
	_play("lift", w, -4.0, 0.7)
	_audio.crowd("ooh", -2.0)
	_audio.announce("submission", 2)
	_add_heat(0.15)


func _on_tapped_out(w: Wrestler) -> void:
	for i in 3:  # Tap, tap, tap.
		_play("mat_slap", w, -6.0, 1.2)
		await get_tree().create_timer(0.16).timeout
		if not is_inside_tree():
			return
	_audio.announce("tapped", 5)


func _on_reversal(w: Wrestler) -> void:
	_play("hit_heavy", w)
	_audio.crowd("pop")
	_audio.announce("reversal", 5)
	_add_heat(0.25)


func _on_hold_won(_w: Wrestler, _pinfall: bool) -> void:
	_audio.crowd("pop", 2.0)
	if training:
		_audio.play("bell_end")
		return
	# Otherwise main.gd ends the match, and match_ended does the rest.


func _on_signature(_move_name: String, w: Wrestler) -> void:
	_play("hit_heavy", w, 0.0, 0.9)
	_audio.crowd("pop")
	_add_heat(0.3)
	_audio.announce("signature", 2)


func _on_finisher_started(_move_name: String, w: Wrestler) -> void:
	_play("ui_lock", w)
	_audio.announce("finisher", 3)
	_action_heat = 1.0  # Everyone on their feet.


func _on_finisher_impact(_move_name: String, w: Wrestler) -> void:
	_play("slam", w, 3.0, 0.85)
	_play("ko", w, -4.0)
	_audio.crowd("pop", 2.0)
	_audio.announce("finisher_hit", 3)


func _on_message(text: String) -> void:
	if text in ["3", "2", "1"]:
		_audio.play("tick")
	elif text == "GO!":
		_audio.play("bell_start")
		_audio.crowd("cheer", -4.0)
	if MESSAGE_LINES.has(text):
		_audio.announce(MESSAGE_LINES[text], 3 if text in ["3", "2", "1", "GO!"] else 1)
	if text in ["HIGH FLYER!", "THROUGH THE TABLE!", "TIMBER!"]:
		_audio.crowd("pop", -2.0)
		_add_heat(0.2)


# ------------------------------------------------------------------ heat

func _add_heat(amount: float) -> void:
	_action_heat = minf(_action_heat + amount, 1.0)


func _update_heat(delta: float) -> void:
	_action_heat = maxf(_action_heat - HEAT_DECAY * delta, 0.0)
	# The fuller meter keeps the crowd at least that loud.
	var meter := 0.0
	for w: Wrestler in wrestlers:
		var r := _meter_ratio(w)
		if r < 0.0:
			continue
		meter = maxf(meter, r)
		var full := r >= 0.999
		if full and not _meter_full.get(w, false):
			_audio.announce("meter_full", 1)
			_audio.crowd("pop", -3.0)
		_meter_full[w] = full
	var target := maxf(_action_heat * 0.85, meter)
	if training:
		target *= 0.5
	_audio.heat = target


# ---------------------------------------------------------------- helpers

## Who just hit `w`: the closest wrestler mid-strike or mid-throw (several
## can be in the ring at once), else whoever `w` is facing off with.
func _attacker_of(w: Wrestler) -> Wrestler:
	var best: Wrestler = null
	var best_d := INF
	for other: Wrestler in wrestlers:
		if other == w or not (other.state in [Wrestler.State.ATTACK, Wrestler.State.THROWING]):
			continue
		var d := other.global_position.distance_to(w.global_position)
		if d < best_d:
			best_d = d
			best = other
	return best if best else w.opponent


## How full a wrestler's meter is, 0..1, or -1 if wrestlers don't have one.
func _meter_ratio(w: Wrestler) -> float:
	if w.has_method("meter_ratio"):
		return w.meter_ratio()
	var m = w.get("meter")
	if m == null:
		return -1.0
	var top = w.get("METER_MAX")
	return clampf(float(m) / (float(top) if top else 100.0), 0.0, 1.0)


func _play(sound: String, at: Node2D, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	_audio.play(sound, at.global_position if at else null, volume_db, pitch)


## An announcer reaction, now and then (not on every single slam).
func _line(line: String, chance: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_line < LINE_COOLDOWN or randf() > chance or _audio.is_announcing():
		return
	_last_line = now
	_audio.announce(line)
