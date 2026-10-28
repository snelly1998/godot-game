class_name Tournament
extends RefCounted
## Tournament mode: a single-elimination bracket of 4 or 8 wrestlers.
## Players 1 to 4 (humans or CPUs, from the menu) enter, and the computer
## fills the rest of the bracket. Each bout is a one-on-one match; the
## winner goes through to the next round, and whoever wins the final is
## the champion. scripts/bracket.gd shows it, main.gd plays the bouts.

## Match types that need more than two wrestlers can't be a bout.
const NOT_ONE_ON_ONE := ["tag", "rumble", "gauntlet", "triple", "fatal4", "tornado", "chamber"]

## Everyone in the bracket: {character, slot (0-3 for Players 1-4, -1 for
## the computer's own entrants), level ("" for a human, else "easy"...)}.
var entrants: Array[Dictionary] = []
## rounds[r][b] = [entrant, entrant] for bout b of round r (-1 = not decided yet).
var rounds: Array = []
## winners[r][b] = who won that bout (-1 = not played yet).
var winners: Array = []
var stage: int = 0             ## The round being played (0 = the first round).
var bout: int = 0              ## The bout in it that's up next.
var champion: int = -1         ## Whoever won the final.
var match_type: String = "standard"  ## Every bout's match type, or "mixed".
var round_types: Array[String] = []  ## The match type for each round.


## A new bracket from the menu's choices (GameSettings).
static func create(settings: Node) -> Tournament:
	var t := Tournament.new()
	var size: int = 4 if int(settings.tournament_size) <= 4 else 8
	t.match_type = settings.tournament_match
	var cpu_level: String = String(settings.tournament_cpu).trim_prefix("CPU ").to_lower()
	# Players 1 to 4 first, then the computer's entrants.
	var players: Array[Dictionary] = []
	var taken: Array[String] = []
	for slot in settings.active_slots():
		if players.size() >= size:
			break
		players.append({"character": settings.characters[slot], "outfit": settings.outfits[slot],
				"slot": slot, "level": settings.cpu_difficulty(slot)})
		taken.append(settings.characters[slot])
	var others: Array[Dictionary] = []
	var pool: Array = Roster.ids().filter(func(id): return not id in taken)
	pool.shuffle()
	while players.size() + others.size() < size:
		var id: String = pool.pop_back() if not pool.is_empty() else Roster.ids().pick_random()
		others.append({"character": id, "slot": -1, "level": cpu_level})
	t.entrants = _seed(players, others, size)
	t._build_rounds()
	var types := one_on_one_types()
	for r in t.rounds.size():
		t.round_types.append(types.pick_random() if t.match_type == "mixed" else t.match_type)
	return t


## The match types a bout can be (everything one-on-one).
static func one_on_one_types() -> Array[String]:
	var list: Array[String] = []
	for type in GameSettings.MATCH_TYPES:
		if not type in NOT_ONE_ON_ONE:
			list.append(type)
	return list


## Spread Players 1 to 4 across the bracket so they can't meet until late
## (with two, not before the final), and shuffle the computer's in around them.
static func _seed(players: Array[Dictionary], others: Array[Dictionary], size: int) -> Array[Dictionary]:
	var spots := [0, size / 2, size / 4, size * 3 / 4]
	var order: Array[Dictionary] = []
	order.resize(size)
	var filled: Array[bool] = []
	filled.resize(size)
	for p in players.size():
		order[spots[p]] = players[p]
		filled[spots[p]] = true
	var n := 0
	for i in size:
		if not filled[i]:
			order[i] = others[n]
			n += 1
	return order


func _build_rounds() -> void:
	var first := []
	for b in entrants.size() / 2:
		first.append([b * 2, b * 2 + 1])
	rounds = [first]
	var bouts := first.size()
	while bouts > 1:
		bouts /= 2
		var next := []
		for b in bouts:
			next.append([-1, -1])
		rounds.append(next)
	for r in rounds:
		var w := []
		w.resize(r.size())
		w.fill(-1)
		winners.append(w)


func is_over() -> bool:
	return champion >= 0


## The two entrants in the bout that's up next.
func current() -> Array:
	return rounds[stage][bout] if not is_over() else [-1, -1]


func is_final() -> bool:
	return stage == rounds.size() - 1


func bout_match_type() -> String:
	return round_types[mini(stage, round_types.size() - 1)]


## Does a human play in the next bout? (If not, it can be skipped.)
func has_human() -> bool:
	for e in current():
		if e >= 0 and is_human(e):
			return true
	return false


func is_human(e: int) -> bool:
	return entrants[e]["level"] == ""


## The next bout's wrestlers, the way main.gd's _lineup() wants them.
func bout_lineup() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var pair := current()
	for k in 2:
		var e: int = pair[k]
		var info := entrants[e]
		var slot: int = info["slot"]
		list.append({"slot": slot if slot >= 0 else 4 + e, "level": info["level"],
				"character": info["character"], "outfit": info.get("outfit", 0), "team": k, "entrant": e})
	return list


## The bout's over: `winner` (an entrant) goes through to the next round.
func report(winner: int) -> void:
	if is_over():
		return
	var pair := current()
	if not winner in pair:
		winner = pair[0]  # Shouldn't happen, but don't let the bracket get stuck.
	winners[stage][bout] = winner
	if is_final():
		champion = winner
		return
	rounds[stage + 1][bout / 2][bout % 2] = winner
	bout += 1
	if bout >= rounds[stage].size():
		stage += 1
		bout = 0


## Skip a computer-only bout: a coin toss, a little in favour of the
## tougher CPU.
func simulate() -> int:
	var pair := current()
	var odds := 0.5 + 0.15 * (_level_rank(pair[0]) - _level_rank(pair[1]))
	var winner: int = pair[0] if randf() < odds else pair[1]
	report(winner)
	return winner


func _level_rank(e: int) -> int:
	return ["easy", "normal", "hard"].find(entrants[e]["level"])


## "HANK", from the roster.
func entrant_name(e: int) -> String:
	if e < 0:
		return "?"
	var id: String = entrants[e]["character"]
	return Roster.info(id)["tag"] if Roster.has(id) else id.to_upper()


## "P1", or "CPU".
func controller(e: int) -> String:
	if e < 0:
		return ""
	var slot: int = entrants[e]["slot"]
	return "P%d" % (slot + 1) if is_human(e) else "CPU"


func round_name(r: int) -> String:
	var left := rounds.size() - r
	if left == 1:
		return "Final"
	if left == 2:
		return "Semi-finals"
	return "Quarter-finals"


## Is `e` still in it?
func alive(e: int) -> bool:
	for r in winners.size():
		for b in rounds[r].size():
			if e in rounds[r][b] and winners[r][b] >= 0 and winners[r][b] != e:
				return false
	return true
