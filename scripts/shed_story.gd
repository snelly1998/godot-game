class_name ShedStory
## Satan's Shed: the "previously on..." before the bell, and the commentary
## team's lines during the match. Gord does play-by-play and tries to keep it
## professional. Dennis does colour and has never once kept it professional.
## %s is a wrestler's name. Add lines freely: one gets picked at random.

## Why they're fighting. A is the first wrestler, B the second.
const STORIES := [
	[
		"GORD: Three weeks ago, {A} borrowed {B}'s lawnmower.",
		"GORD: It came back covered in blood, glitter and what forensics described as \"a frightening amount of mayonnaise\".",
		"DENNIS: {B} wants an apology. {A} wants the mayonnaise back. Nobody knows whose blood it is.",
		"GORD: So tonight they settle it the only sane way: inside a twenty-foot steel shed with a roof.",
		"DENNIS: Sane? Gord, the fire marshal took one look at it and said \"fuck this\" and moved to Portugal.",
	],
	[
		"GORD: {A} and {B} were best friends. Tag partners. Roommates.",
		"GORD: Until {A} ate {B}'s birthday cake. The whole thing. Candles too.",
		"DENNIS: While making eye contact, Gord. EYE CONTACT. The candles were still lit.",
		"GORD: {B} has vowed to make {A} pay, inside the most dangerous structure in sports entertainment...",
		"DENNIS: ...that we built in a parking lot last Tuesday out of fence panels and spite.",
	],
	[
		"GORD: The trouble started when {A} slept with {B}'s...",
		"DENNIS: Wife?",
		"GORD: Accountant.",
		"DENNIS: Oh, that's so much worse. {B}'s taxes have been a fucking disaster ever since.",
		"GORD: Tonight it ends in Satan's Shed. No ropes. No escape. One very questionable roof.",
		"DENNIS: And {A} still hasn't filed for 2019. Somebody's getting audited, Gord. With a chair.",
	],
	[
		"GORD: In 1998, {A}'s mom said {B} couldn't come to {A}'s birthday party.",
		"GORD: {B} has trained every single day since. For twenty-eight years.",
		"DENNIS: And {A} doesn't even remember it! Look at that dumb, happy face!",
		"GORD: That's the most dangerous kind of grudge, Dennis.",
		"DENNIS: Holy shit, {B}, it was a Chuck E. Cheese. Get a therapist. Or get in the shed. Same price.",
	],
	[
		"GORD: Last month {B} won the Employee of the Month parking spot.",
		"GORD: {A} parked in it. Every day. In a golf cart. Painted like a shark.",
		"DENNIS: Honestly? Iconic.",
		"GORD: {B} keyed the shark. {A} set {B}'s mailbox on fire. {B} set {A}'s mailbox on fire. The mailman is in hospital.",
		"DENNIS: Get well soon, Kevin. Tonight's for you, buddy. Nobody's ever sending you a letter again.",
	],
]

## What they say when something happens. %s is who it happened to.
const LINES := {
	"climb": [
		"GORD: %s is climbing the side of the shed! Somebody stop them!",
		"DENNIS: Nobody stop them. I've got forty bucks on %s falling off.",
		"DENNIS: Look at %s go up there like a raccoon with a death wish.",
		"GORD: %s is heading for the roof! This is how legends are made, Dennis!",
		"DENNIS: It's also how insurance premiums are made, Gord.",
	],
	"roof": [
		"GORD: %s is on top of Satan's Shed! Twenty feet in the air!",
		"DENNIS: On a roof held together with zip ties and prayer. I love this business.",
		"DENNIS: %s is up top! Gord, if that roof goes, I'm claiming the lawn chair.",
		"GORD: My God, %s is standing on the roof of the shed! What are they thinking?",
		"DENNIS: Nothing, Gord. There's nothing in there. It's beautiful.",
	],
	"door": [
		"DENNIS: %s used the door. Like a coward. Like a tax-paying coward.",
		"GORD: %s takes the sensible route through the door.",
		"DENNIS: Boooo! Climb something, you boring son of a bitch!",
		"DENNIS: %s used the door. My grandma uses the door. She's dead, Gord.",
	],
	"thrown_off": [
		"GORD: GOOD LORD! %s just got thrown off the top of the shed!",
		"DENNIS: HOLY SHIT! That's it, %s is dead. ...No, wait, they're moving. Cancel the funeral. I'm keeping the flowers.",
		"GORD: SOMEBODY GET A STRETCHER! %s has been thrown twenty feet to the floor!",
		"DENNIS: Get two stretchers, Gord. I think I just shit myself.",
		"GORD: OFF THE TOP! %s may never walk again!",
		"DENNIS: Pfft, %s never walked that well in the first place.",
	],
	"through": [
		"GORD: THROUGH THE ROOF! %s just went straight through the damn roof!",
		"DENNIS: That roof was NOT rated for that much stupid, Gord!",
		"GORD: The roof gave way! %s is in the ring, in a pile of steel!",
		"DENNIS: Somebody call the contractor! Actually don't. It was me. I was the contractor.",
		"GORD: %s fell through the roof of Satan's Shed! As God is my witness, that's a hole!",
	],
	"jumped": [
		"DENNIS: %s just jumped off on purpose. That's not a strategy, that's a cry for help.",
		"GORD: %s takes the express elevator down!",
		"DENNIS: Did %s just jump? Off the shed? On purpose? What a fucking moron. I love them.",
	],
	"dragged": [
		"DENNIS: Pulled off by the ankle! Get back down here, you son of a bitch!",
		"GORD: %s gets yanked off the side of the shed!",
		"DENNIS: Not today, %s! Ground floor! Everybody out! Gift shop's on the left!",
	],
	"steel": [
		"DENNIS: Face first into the steel! That's gonna leave a waffle print on %s.",
		"GORD: Right into the side of the shed! %s bounced off it!",
		"DENNIS: Hear that noise, Gord? That's the sound of %s's dental plan getting cancelled.",
	],
	"stock": [
		"GORD: And that's a fall! %s is down to their last few lives!",
		"DENNIS: %s just got pinned in a shed. Put that on your Tinder profile.",
		"GORD: %s loses a stock! Can they come back from this?",
		"DENNIS: Probably not, Gord. Look at them. That's the face of somebody who just lost the custody hearing.",
	],
	"winner": [
		"GORD: It's over! %s survives Satan's Shed!",
		"DENNIS: And the real winner tonight? Every orthopedic surgeon in a fifty-mile radius.",
		"GORD: %s wins! What a war!",
		"DENNIS: I'm gonna need a drink. And so is %s. Through a straw.",
		"GORD: %s has done it! The shed is theirs!",
		"DENNIS: Congrats on the shed, %s. It has no plumbing and Satan wants it back on Thursday.",
	],
}


## The "previously on..." lines, with the wrestlers' names in.
static func story(a: String, b: String) -> Array[String]:
	var out: Array[String] = []
	for line in STORIES.pick_random():
		out.append((line as String).replace("{A}", a).replace("{B}", b))
	return out


## One commentary line for `event` (a key in LINES) about `who`.
static func line(event: String, who: String) -> String:
	var options: Array = LINES.get(event, [])
	if options.is_empty():
		return ""
	var l: String = options.pick_random()
	return l % who if l.contains("%s") else l
