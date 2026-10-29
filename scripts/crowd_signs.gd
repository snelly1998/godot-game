class_name CrowdSigns
extends Node3D
## Fans in the stands holding up signs: the names and catchphrases of the
## wrestlers in this match, plus a few plain cheers. Arena.gd builds them on
## top of its crowd sprites (so they bob with the fans) and sets `excite` on
## big moments: then every sign goes up and waves.

## Catchphrases the wrestlers already say in the game.
const CATCHPHRASES := {
	"hank": ["WHATCHA GONNA DO?", "BROTHER!"],
	"duke": ["OHHH YEAHHH!"],
	"boulder": ["IT DOESN'T MATTER!"],
	"clover": ["LUCK OF THE IRISH"],
	"clint": ["'CAUSE ICE COLD SAID SO!"],
	"digger": ["REST IN PIECES", "LIGHTS OUT"],
	"rex": ["WOOOO!", "TO BE THE MAN..."],
	"mangler": ["HAVE A NICE DAY!"],
	"santos": ["HEY, YO!"],
	"hustle": ["YOU CAN'T SEE ME", "NEVER GIVE UP"],
	"ronan": ["ACKNOWLEDGE ME"],
	"hayden": ["SHOWSTOPPER"],
	"mcmann": ["YOU'RE FIRED!"],
	"shay": ["COAST TO COAST!"],
	"brent": ["EXCELLENCE OF EXECUTION"],
	"spike": ["BEST IN THE WORLD", "GO TO SLEEP"],
	"bjorn": ["SUPLEX CITY", "HERE COMES THE PAIN"],
	"creeper": ["COMING TO GET YA!"],
	"sarge": ["DROP AND GIVE ME 20!"],
	"vance": ["RKO!", "OUTTA NOWHERE!"],
	"hunter": ["TIME TO PLAY THE GAME", "KING OF KINGS"],
	"glitter": ["THE BIZARRE ONE"],
	"inferno": ["THE BIG RED MONSTER"],
	"bastion": ["THUMBS DOWN!", "THE ANIMAL"],
	"kirk": ["IT'S TRUE!", "YOU SUCK!"],
	"jace": ["SWANTON!", "HARDING BOYZ"],
	"mack": ["DELETE!", "HARDING BOYZ"],
	"goldbrick": ["WHO'S NEXT?", "GOLDBRICK!"],
	"stingray": ["IT'S SHOWTIME!", "STINGRAY!"],
	"shin": ["COME ON!", "STRONG STYLE"],
	"rusty": ["THE AMERICAN DREAM"],
	"ricky": ["THE DRAGON"],
	"billion": ["EVERYBODY'S GOT A PRICE"],
	"flawless": ["ABSOLUTELY FLAWLESS"],
	"yokohama": ["BANZAI!"],
	"marty": ["THE ROCKERS"],
	"anvil": ["HART FOUNDATION"],
	"owen": ["KING OF HARTS"],
	"bulldog": ["HART FOUNDATION"],
	"kojo": ["NEW DAY ROCKS!", "BOOM!"],
	"bigeli": ["NEW DAY ROCKS!", "FEEL THE POWER"],
	"xander": ["NEW DAY ROCKS!", "UP UP DOWN DOWN"],
	"sheik": ["HUMBLE!"],
}
const CHEERS := ["THIS IS AWESOME!", "LET'S GO!", "1... 2... 3!", "HI MOM!"]
## Board color, text color.
const COLORS := [
	[Color(0.96, 0.95, 0.9), Color(0.75, 0.08, 0.1)],
	[Color(0.96, 0.95, 0.9), Color(0.08, 0.1, 0.3)],
	[Color(1.0, 0.86, 0.2), Color(0.1, 0.08, 0.08)],
	[Color(0.95, 0.5, 0.75), Color(1, 1, 1)],
	[Color(0.3, 0.6, 0.95), Color(1, 1, 1)],
	[Color(0.12, 0.12, 0.14), Color(1.0, 0.85, 0.2)],
]
const PIXEL := 0.005   ## Label3D pixel size, in meters.
const FONT_SIZE := 40

var excite: float = 0.0   ## 0 = calm, 1 = everybody's sign is up and waving. Set by arena.gd.
var _signs: Array[Node3D] = []


## The sign texts for a match between `wrestlers`.
static func texts_for(wrestlers: Array) -> Array:
	var out: Array = []
	for w in wrestlers:
		var id: String = w.character
		var info: Dictionary = Roster.info(id) if id != "" and Roster.has(id) else {}
		var tag: String = str(info.get("tag", "")).to_upper()
		if tag == "":
			tag = w.tag.to_upper()
		var full: String = str(info.get("name", tag)).to_upper()
		out.append_array(["LET'S GO %s!" % tag, "%s!" % tag, full, "#1 %s FAN" % tag])
		if w.signature_name != "":
			out.append(w.signature_name.to_upper())
		if id != "" and Roster.alignment(id) == "heel":
			out.append("%s SUCKS" % tag)
		out.append_array(CATCHPHRASES.get(id, []))
		# Made-up wrestlers: their catchphrase, if it fits on a sign.
		if id.begins_with(Roster.CUSTOM_PREFIX):
			var bio := str(info.get("bio", "")).to_upper()
			if bio.length() > 0 and bio.length() <= 24:
				out.append(bio)
	return out


## Put `count` signs on random fans in `fans` (the arena's crowd sprites).
## `rows` says which row each one is in (0 = front), to darken the back ones.
func build(fans: Array, rows: Array, wrestlers: Array, count: int) -> void:
	var texts := texts_for(wrestlers)
	if fans.is_empty():
		return
	var picks := range(fans.size())
	picks.shuffle()
	for i in mini(count, picks.size()):
		var holder: Sprite3D = fans[picks[i]]
		var text: String = CHEERS.pick_random() if texts.is_empty() or randf() < 0.15 else texts.pick_random()
		var card := _make_sign(text, COLORS.pick_random(), rows[picks[i]])
		# Somewhere along the strip, held up around head height.
		var half: float = holder.get_item_rect().size.x * holder.pixel_size * 0.4 if not holder.region_enabled else 0.3
		card.position = Vector3(randf_range(-half, half), 0.25, 0.05 + randf() * 0.02)
		card.set_meta("base", card.position)
		card.set_meta("phase", randf() * TAU)
		card.set_meta("up", randf() < 0.5)
		card.set_meta("next", randf_range(1.0, 4.0))
		holder.add_child(card)
		_signs.append(card)


func signs() -> Array[Node3D]:
	return _signs


func _make_sign(text: String, colors: Array, row: int) -> Node3D:
	var lines := _wrap(text)
	var longest := 0
	for l in lines:
		longest = maxi(longest, l.length())
	var char_w := FONT_SIZE * PIXEL * 0.62
	var size := Vector2(longest * char_w + 0.14, lines.size() * FONT_SIZE * PIXEL * 1.15 + 0.1)
	var shade := 0.1 + row * 0.12  # Same as the fans holding it.
	var card := Node3D.new()
	card.name = "Sign"
	var board := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = (colors[0] as Color).darkened(shade)
	quad.material = m
	board.mesh = quad
	card.add_child(board)
	var stick := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.035, 0.3, 0.01)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.45, 0.3, 0.18).darkened(shade)
	box.material = sm
	stick.mesh = box
	stick.position = Vector3(0, -size.y / 2.0 - 0.12, -0.01)
	card.add_child(stick)
	var label := Label3D.new()
	label.text = "\n".join(lines)
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL
	label.outline_size = 0
	label.modulate = (colors[1] as Color).darkened(shade)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.position = Vector3(0, 0, 0.005)
	card.add_child(label)
	card.set_meta("text", text)
	return card


## Long signs go on two lines.
func _wrap(text: String) -> Array:
	if text.length() <= 13 or not " " in text:
		return [text]
	var mid := text.length() / 2
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(i - mid) < absi(best - mid)):
			best = i
	return [text.substr(0, best), text.substr(best + 1)]


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for card in _signs:
		var base: Vector3 = card.get_meta("base")
		var phase: float = card.get_meta("phase")
		# Calm: fans put their signs up and down now and then.
		var next: float = card.get_meta("next") - delta
		if next <= 0.0:
			card.set_meta("up", not card.get_meta("up"))
			next = randf_range(2.0, 6.0)
		card.set_meta("next", next)
		var up := 1.0 if card.get_meta("up") else 0.0
		var lift := maxf(up * 0.6, excite)
		var target_y := base.y - 0.22 + lift * 0.32 + excite * absf(sin(t * 7.0 + phase)) * 0.12
		card.position.y = lerpf(card.position.y, target_y, 1.0 - exp(-8.0 * delta))
		card.position.x = base.x
		# Big moments: wave them about.
		card.rotation.z = sin(t * (1.5 + excite * 7.0) + phase) * (0.04 + excite * 0.3)
