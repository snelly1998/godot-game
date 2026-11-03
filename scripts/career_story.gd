class_name CareerStory
extends RefCounted
## Career mode's storylines: arcs that run over a few months, one beat per
## match. Each arc has a cast (picked when it starts, to fit your alignment,
## brand and stable), and each beat books that match (who, what kind, who
## runs in) with a short scene before it, and maybe one after.
##
## Any week you're not in one, somebody makes you an offer
## (scripts/career_offers.gd), and either answer starts a storyline: team
## up and it's your tag story, say no and they're your rival. Wrestlers with
## a storyline from their own career (scripts/career_legends.gd) get that
## one instead of the usual rivalry.
##
## A beat waits for a match of its kind ("tv", "ppv" or "any"), and the
## last beat of a storyline is always at the month's big show. If that big
## show is Over the Top, the Cash Grab or the Gauntlet, the show goes ahead
## as usual and the beat comes at the next one.
##
## In the text, {you} is you, {role} is that member of the cast, {brand} and
## {other} are your brand and the other one, {stable} your stable, {belt}
## the belt the storyline is about, {group} the stable it's about, and
## {shed} the Shed's name, and {next} the next big show. A role that's a Roster id (or a manager's id)
## is always that wrestler.

## Big shows a story beat never replaces.
const FIXED_SHOWS := ["rumble", "cash", "gauntlet"]
const STORY_POP := 1           ## Popularity for every storyline match, win or lose (finales add more).

## Each beat: kind ("tv"/"ppv"), match (a match type, "show" for the big
## show's own match if it's one-on-one, "gimmick" for one of
## Career.GIMMICKS), foes and partner (cast roles), run_in ({role, side}),
## manager ({role, side}: a manager at ringside in your corner or theirs),
## title, note, scene (lines before it: [role, text]), after_win /
## after_loss (lines after), win / loss (what it does: pop, points, favor,
## betray: the role stops being your partner, drop_manager: your manager
## leaves you, leave: the role jumps to the other brand, retire: that's
## your last match, the career ends after it), end_on_loss,
## crowd ("chairs": the crowd throws chairs in after you win), screwjob (the
## boss calls for the bell as soon as you get them in a hold), prize (what
## hangs over the ring in a ladder match: "mask", "contract"), and news in
## win / loss (a line for the news). Matches "triple" and "fatal4" are
## everyone for themselves, with two or three foes. ambush (true): it's the
## two foes' match, and you run in on the first one (scripts/career_ambush.gd).
##
## title: a belt, "held" (a defense of the one you hold), "chase" (the
## storyline's belt) or "world_story" (a World title defense if you hold it,
## or a shot at it). match "title" is the storyline's belt's own match
## (backstage for the Hardcore title, tag for the Tag Team titles).
##
## An arc's start: manager, rival, partner (roles), favor, crown (that role
## gets the World title, unless you hold it).
##
## The managers' own arcs (scripts/managers.gd) have "manager": their id.
## In those, a role that's a manager's id is that manager, and "client" is
## one of theirs (from "clients", the first one free on the roster).
const ARCS := {
	# The farewell tour (Career.start_farewell): the people you've faced the
	# most, one last time, then you retire.
	"farewell": {
		"name": "The Farewell Tour",
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["old_foe"], "note": "The farewell tour begins: {you} vs {old_foe}",
				"scene": [["boss", "{you}. I hear this is your last run."], ["you", "One more run. Then I'm done."],
						["boss", "Then let's give them something to remember."]]},
			{"kind": "ppv", "match": "show", "foes": ["old_foe2"], "note": "One last time: {you} vs {old_foe2}",
				"scene": [["old_foe2", "You and me one more time, {you}."]]},
			{"kind": "tv", "match": "tag", "partner": "old_friend", "foes": ["villain", "goon"],
				"note": "Teaming with {old_friend} one last time",
				"scene": [["old_friend", "You're not leaving without one more match with me."]]},
			{"kind": "ppv", "match": "show", "foes": ["nemesis"], "note": "{you}'s last match: vs {nemesis}",
				"scene": [["nemesis", "It was always going to be me, {you}."], ["you", "Last time, {nemesis}."]],
				"after_win": [["you", "Thank you. That's it for me."]],
				"after_loss": [["nemesis", "Hell of a career, {you}."]],
				"win": {"pop": 3, "retire": true}, "loss": {"retire": true}},
		],
	},
	"betrayal": {
		"name": "The Betrayal",
		"beats": [
			{"kind": "tv", "match": "tag", "partner": "friend", "foes": ["villain", "goon"], "note": "Teaming with {friend}",
				"scene": [["friend", "{you}, you and me. Let's show {brand} what a real team looks like."],
						["you", "Let's go."]]},
			{"kind": "ppv", "match": "tag", "partner": "friend", "foes": ["villain", "goon"], "note": "{you} & {friend} vs {villain} & {goon}",
				"after_win": [["friend", "Good win. Enjoy it."], ["friend", "Because I'm done carrying you."]],
				"after_loss": [["friend", "That's the last time you cost me."]],
				"win": {"betray": "friend"}, "loss": {"betray": "friend"}},
			{"kind": "tv", "match": "standard", "foes": ["goon"], "run_in": {"role": "friend", "side": "them"},
				"note": "{friend} is lurking",
				"scene": [["friend", "Every night they cheer for {you}. Nobody remembers who stood next to them."],
						["friend", "I'll make sure they remember me."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["friend"], "note": "{you} vs {friend}: it ends tonight",
				"scene": [["you", "You made this personal, {friend}. Tonight it ends."]],
				"after_win": [["you", "It's over, {friend}."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"boss": {
		"name": "The Boss's Problem",
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon", "goon2"], "note": "Handicap match, booked by Mr. Bigsby",
				"scene": [["boss", "{you}. The people like you. I don't."],
						["boss", "Tonight you're in a handicap match. Good luck."]]},
			{"kind": "ppv", "match": "show", "foes": ["goon"], "run_in": {"role": "boss", "side": "them"},
				"note": "Mr. Bigsby is at ringside",
				"scene": [["boss", "Let's see you win with me watching."]],
				"loss": {"favor": 5}},
			{"kind": "tv", "match": "standard", "foes": ["goon2"],
				"scene": [["you", "Bigsby, you want me gone? Get in the ring yourself."],
						["boss", "You want me? You've got me. {next}."]]},
			{"kind": "ppv", "match": "cage", "foes": ["boss"], "note": "{you} vs Mr. Bigsby",
				"scene": [["boss", "Tonight I show everybody who's still in charge here."]],
				"after_win": [["boss", "This isn't over, {you}."]],
				"win": {"pop": 3, "favor": 30, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"boss_man": {
		"name": "The Boss's Man",
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["hero"], "run_in": {"role": "boss", "side": "you"},
				"scene": [["boss", "{you}, you've got a mean streak. I like that."],
						["boss", "Stick with me and you'll go a long way."]]},
			{"kind": "ppv", "match": "show", "foes": ["hero"], "run_in": {"role": "boss", "side": "you"},
				"note": "Mr. Bigsby is in your corner",
				"after_win": [["boss", "That's my guy."]],
				"win": {"favor": 20}},
			{"kind": "tv", "ambush": true, "foes": ["shay", "goon"], "note": "Run in on {shay}'s match",
				"scene": [["shay", "My father's picked his favourite."], ["shay", "I'm going to fix that."],
						["boss", "{shay} has a match tonight, {you}. Go out there and remind him who I picked."]]},
			{"kind": "ppv", "match": "backstage", "foes": ["shay"], "note": "{you} vs Chip Bigsby",
				"scene": [["boss", "Take care of my son, {you}. Nothing personal."]],
				"after_loss": [["shay", "Tell my father I said hello."]],
				"win": {"pop": 3, "favor": 20, "points": 2}, "loss": {"favor": -10}},
		],
	},
	"invasion": {
		"name": "Invasion",
		"beats": [
			{"kind": "tv", "match": "triple", "foes": ["invader", "goon"],
				"note": "Triple Threat: {other} is in the building",
				"scene": [["invader", "{brand} thinks it's the top show. We're here to take it."]]},
			{"kind": "ppv", "match": "show", "foes": ["invader"], "note": "{brand} vs {other}: {you} vs {invader}",
				"scene": [["you", "You want {brand}? You go through me."]]},
			{"kind": "tv", "match": "tag", "partner": "ally", "foes": ["invader", "invader2"],
				"note": "{brand} vs {other}",
				"scene": [["ally", "They came to our show. Let's send them home."]]},
			{"kind": "ppv", "match": "tag", "partner": "ally", "foes": ["invader", "invader2"],
				"note": "{brand} vs {other}: winner takes the night",
				"scene": [["invader", "After tonight, {brand} belongs to {other}."]],
				"after_win": [["ally", "That's {brand}!"]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"mentor": {
		"name": "The Mentor",
		"beats": [
			{"kind": "tv", "match": "tag", "partner": "mentor", "foes": ["villain", "goon"],
				"note": "Teaming with {mentor}",
				"scene": [["mentor", "Kid, you've got something."], ["mentor", "Let me show you how this business works."]]},
			{"kind": "ppv", "match": "show", "foes": ["villain"], "run_in": {"role": "mentor", "side": "you"},
				"note": "{mentor} is in your corner"},
			{"kind": "tv", "match": "triple", "foes": ["goon", "villain"], "note": "Triple Threat: {you} vs {villain} vs {goon}",
				"scene": [["mentor", "You don't need me in your corner any more."],
						["mentor", "Prove it. Face me at {next}."]]},
			{"kind": "ppv", "match": "show", "foes": ["mentor"], "note": "{you} vs {mentor}",
				"after_win": [["mentor", "You're ready. Go and take it."]],
				"after_loss": [["mentor", "Not yet. But you're close."]],
				"win": {"pop": 3, "points": 3}, "loss": {"pop": 1, "points": 1}},
		],
	},
	"gold": {
		"name": "Road to the Gold",
		"beats": [
			{"kind": "tv", "match": "fatal4", "foes": ["goon", "goon2", "goon3"], "note": "Four Corners for the number one spot",
				"scene": [["champ", "{you} wants my title? Win something first."]],
				"end_on_loss": true},
			{"kind": "ppv", "match": "show", "foes": ["goon2"], "run_in": {"role": "champ", "side": "them"},
				"note": "The champion is watching", "end_on_loss": true},
			{"kind": "tv", "ambush": true, "foes": ["champ", "goon"], "note": "Run in on {champ}'s match",
				"scene": [["you", "{champ}, I've beaten everyone you've put in front of me."],
						["you", "{next}. You and me. For the title."]]},
			{"kind": "ppv", "match": "show", "foes": ["champ"], "title": "world", "note": "World title match",
				"scene": [["champ", "Take a good look at it, {you}. It's as close as you'll get."]],
				"win": {"pop": 3}},
		],
	},
	# The champion arcs (they come first when you hold a singles belt):
	# a face champion gets Bigsby's offer to turn, a heel champion gets him
	# as a manager, and turning him down starts a feud with him.
	"boss_offer": {
		"name": "Mr. Bigsby's Offer",
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "note": "Mr. Bigsby wants a word",
				"scene": [["boss", "Champion. You and I should talk."],
						["boss", "Turn your back on these people, and I'll make you bigger than you've ever been."],
						["boss", "Think about it."]],
				"choice": {"id": "arc_turn_offer", "who": "boss",
						"text": "Mr. Bigsby wants you to turn heel, with him as your manager.",
						"choices": ["Turn heel", "Refuse"]}},
		],
	},
	"boss_corner": {
		"name": "The Boss's Champion",
		"start": {"manager": "boss"},
		"beats": [
			{"kind": "any", "match": "show", "title": "held", "foes": ["hero"], "run_in": {"role": "boss", "side": "you"},
				"note": "Mr. Bigsby is your manager",
				"scene": [["boss", "A champion needs somebody in his corner. From now on, that's me."],
						["boss", "Nobody takes that belt from my champion."]]},
			{"kind": "any", "match": "standard", "foes": ["goon"], "run_in": {"role": "boss", "side": "you"},
				"scene": [["hero", "Bigsby can't hide you forever, {you}."]]},
			{"kind": "any", "match": "gimmick", "title": "held", "foes": ["hero"], "run_in": {"role": "boss", "side": "you"},
				"note": "{you} vs {hero}",
				"scene": [["hero", "No more help. Just you and me."]],
				"after_win": [["boss", "That's my champion."]],
				"win": {"pop": 3, "favor": 20}, "loss": {"pop": 1}},
		],
	},
	"boss_feud": {
		"name": "You Said No",
		"start": {"rival": "boss", "favor": -60},
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon", "goon2"], "note": "Handicap match, booked by Mr. Bigsby",
				"scene": [["boss", "You said no to me. Nobody says no to me."]]},
			{"kind": "any", "match": "show", "title": "held", "foes": ["goon"], "run_in": {"role": "boss", "side": "them"},
				"note": "Mr. Bigsby is at ringside",
				"scene": [["boss", "Let's see you keep that belt with me at ringside."]]},
			{"kind": "any", "match": "standard", "foes": ["goon2"],
				"scene": [["you", "You want this belt, Bigsby? Come and take it."],
						["boss", "You and me. And I'm taking it."]]},
			{"kind": "any", "match": "cage", "title": "held", "foes": ["boss"], "note": "{you} vs Mr. Bigsby",
				"after_win": [["you", "Still champion."]],
				"after_loss": [["boss", "Told you. Nobody says no to me."]],
				"win": {"pop": 3, "favor": 20}, "loss": {"pop": 1}},
		],
	},
	# The managers' storylines: one each.
	"advocate": {
		"name": "The Advocate", "manager": "heyman", "clients": ["bjorn", "spike"],
		"start": {"manager": "heyman"},
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon"], "note": "Nate Sterling is in your corner",
				"scene": [["heyman", "Ladies and gentlemen, my name is Nate Sterling."],
						["heyman", "And I am the advocate for {you}."]]},
			{"kind": "ppv", "match": "show", "foes": ["villain"], "note": "Nate Sterling is in your corner",
				"scene": [["heyman", "{villain}, my client is going to beat you. Then I'm going to tell everybody about it."]],
				"after_win": [["heyman", "I told you. Didn't I tell you?"]]},
			{"kind": "tv", "match": "standard", "foes": ["goon2"], "run_in": {"role": "client", "side": "them"},
				"scene": [["client", "Sterling. We used to do business, you and me."],
						["heyman", "{you}, I've known {client} a long time. Don't worry about it."]]},
			{"kind": "ppv", "match": "show", "foes": ["client"], "manager": {"role": "heyman", "side": "them"},
				"note": "{you} vs {client}, with Nate Sterling in his corner",
				"scene": [["heyman", "Nothing personal, {you}. {client} is my client now."]],
				"win": {"pop": 3, "points": 2, "drop_manager": true}, "loss": {"pop": 1, "drop_manager": true}},
		],
	},
	"urn": {
		"name": "The Urn", "manager": "bearer", "clients": ["digger", "inferno"],
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon"], "run_in": {"role": "client", "side": "them"},
				"note": "Mortimer Gloom is watching",
				"scene": [["bearer", "{you}. The urn has chosen you."], ["bearer", "{client} is coming for you."]]},
			{"kind": "ppv", "match": "show", "foes": ["client"], "manager": {"role": "bearer", "side": "them"},
				"note": "{you} vs {client}, with Mortimer Gloom at ringside",
				"scene": [["bearer", "Tonight, {client} puts you to rest."]]},
			{"kind": "tv", "ambush": true, "foes": ["client", "goon2"], "note": "Run in on {client}'s match",
				"scene": [["you", "{client} has a match tonight. I'll be there too."]]},
			{"kind": "ppv", "match": "casket", "foes": ["client"], "manager": {"role": "bearer", "side": "them"},
				"note": "Casket match: {you} vs {client}",
				"scene": [["bearer", "Bring the casket."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"authority": {
		"name": "Best for Business", "manager": "steph", "clients": ["hunter"],
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon", "goon2"], "note": "Handicap match, booked by Bunny Bigsby",
				"scene": [["steph", "{you}, I run this show now."], ["steph", "Tonight it's two on one. It's best for business."]]},
			{"kind": "ppv", "match": "show", "foes": ["client"], "manager": {"role": "steph", "side": "them"},
				"note": "{you} vs {client}, with Bunny Bigsby at ringside",
				"scene": [["steph", "My husband is going to make an example of you."]]},
			{"kind": "tv", "match": "tag", "partner": "ally", "foes": ["client", "goon"], "manager": {"role": "steph", "side": "them"},
				"note": "Teaming with {ally}",
				"scene": [["ally", "Two of them and Bunny at ringside. You need a partner. I'm in."]]},
			{"kind": "ppv", "match": "nhb", "foes": ["client"], "manager": {"role": "steph", "side": "them"},
				"note": "No Holds Barred: {you} vs {client}",
				"scene": [["steph", "No holds barred. Anything goes, {you}."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"first_lady": {
		"name": "The First Lady", "manager": "liz", "clients": ["duke"],
		"start": {"manager": "liz"},
		"beats": [
			{"kind": "tv", "match": "tag", "partner": "client", "foes": ["villain", "goon"], "note": "Teaming with {client}",
				"scene": [["liz", "{you}, I'll be in your corner. Yours and {client}'s."],
						["client", "Grace says you're good. Let's see it."]]},
			{"kind": "ppv", "match": "tag", "partner": "client", "foes": ["villain", "goon"], "note": "{you} & {client}",
				"after_win": [["client", "We won. Now stay away from Grace."]],
				"after_loss": [["client", "We lost because you were watching her, not me."]]},
			{"kind": "tv", "match": "standard", "foes": ["goon"], "run_in": {"role": "client", "side": "them"},
				"scene": [["client", "You think I don't see how she looks at you?"], ["liz", "Please. Both of you. Stop this."]]},
			{"kind": "ppv", "match": "show", "foes": ["client"], "note": "{you} vs {client}",
				"scene": [["liz", "I'll be in {you}'s corner tonight."]],
				"after_win": [["liz", "I'm proud of you."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1, "drop_manager": true}},
		],
	},
	"banzai": {
		"name": "Banzai", "manager": "fuji", "clients": ["yokohama", "jacques", "colossus"],
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon"], "run_in": {"role": "client", "side": "them"},
				"note": "Mr. Asama is watching",
				"scene": [["fuji", "{client} is the biggest man in this company. You are next."]]},
			{"kind": "ppv", "match": "show", "foes": ["client"], "manager": {"role": "fuji", "side": "them"},
				"note": "{you} vs {client}, with Mr. Asama at ringside"},
			{"kind": "tv", "ambush": true, "foes": ["client", "goon2"], "note": "Run in on {client}'s match",
				"scene": [["you", "{client} came after me in my match. Tonight I go after him in his."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["client"], "manager": {"role": "fuji", "side": "them"},
				"note": "{you} vs {client}: the rematch",
				"scene": [["fuji", "Banzai."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"mouth": {
		"name": "The Loudmouth", "manager": "jimmy", "clients": ["johnny", "brent"],
		"start": {"manager": "jimmy"},
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["hero"], "note": "Lenny Loud is in your corner",
				"scene": [["jimmy", "Baby, with me in your corner, you're going all the way to the top."]]},
			{"kind": "ppv", "match": "show", "foes": ["hero"], "note": "Lenny Loud is in your corner",
				"after_win": [["jimmy", "What did I tell you!"]]},
			{"kind": "tv", "match": "tag", "partner": "client", "foes": ["hero", "hero2"], "note": "Teaming with {client}",
				"scene": [["client", "Lenny says we're on the same team now."]]},
			{"kind": "ppv", "match": "show", "foes": ["hero2"], "note": "{you} vs {hero2}",
				"scene": [["hero2", "Heart can yell all he wants. Tonight it's you and me."]],
				"after_win": [["jimmy", "That's my guy!"]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"family": {
		"name": "The Family", "manager": "heenan", "clients": ["rex", "jacques", "flawless"],
		"start": {"manager": "heenan"},
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["hero"], "note": "Bobby Beckett is in your corner",
				"scene": [["heenan", "Welcome to the family, {you}."]]},
			{"kind": "ppv", "match": "tag", "partner": "client", "foes": ["hero", "hero2"], "note": "The Beckett family: {you} & {client}",
				"scene": [["client", "The Schemer says you're one of us now."]]},
			{"kind": "tv", "match": "standard", "foes": ["hero2"], "run_in": {"role": "client", "side": "you"},
				"scene": [["hero2", "Beckett can't hide you forever."]]},
			{"kind": "ppv", "match": "show", "foes": ["hero"], "note": "{you} vs {hero}",
				"after_win": [["heenan", "That's my family."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	# An old rival comes back a year or more after your feud ended
	# (Career.returning_rival(): only through tick()).
	"rival_return": {
		"name": "{rival} Is Back",
		"start": {"rival": "rival"},
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["goon"], "run_in": {"role": "rival", "side": "them"},
				"note": "{rival} is back",
				"scene": [["rival", "Remember me, {you}? It's been a while."],
						["rival", "You're {h2h} against me. I'm here to change that."]]},
			{"kind": "tv", "ambush": true, "foes": ["rival", "goon2"], "note": "Run in on {rival}'s match",
				"scene": [["you", "{rival} wants one more go. Fine by me."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["rival"], "note": "{you} vs {rival}: one more time",
				"after_win": [["you", "Stay gone this time, {rival}."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"stable_war": {
		"name": "Stable War",
		"beats": [
			{"kind": "tv", "match": "standard", "foes": ["villain"], "run_in": {"role": "goon", "side": "them"},
				"scene": [["villain", "{stable} doesn't run anything here."],
						["villain", "We're taking you apart, one at a time."]]},
			{"kind": "ppv", "match": "tag", "partner": "mate", "foes": ["villain", "goon"],
				"note": "{stable} vs {villain} & {goon}"},
			{"kind": "tv", "ambush": true, "foes": ["villain", "goon2"], "note": "Run in on {villain}'s match",
				"scene": [["mate", "They want a war? They've got one."]]},
			{"kind": "ppv", "match": "tag", "partner": "mate", "foes": ["villain", "goon"],
				"note": "Stable war: the last battle",
				"after_win": [["mate", "{stable} runs this place."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
}


## Arcs that fit where you are now.
static func fitting(c: Career) -> Array[String]:
	var out: Array[String] = []
	for id in ARCS:
		var ok := true
		match id:
			"boss": ok = c.alignment == "face" and c.popularity >= 35
			"boss_man": ok = c.alignment == "heel"
			"mentor": ok = c.popularity < 50
			"gold": ok = c.popularity >= 55 and not c.holds("world")
			"stable_war": ok = not c.stable.is_empty()
			"boss_offer", "boss_corner", "boss_feud": ok = false  # Only through champion_arc().
			"farewell": ok = false  # Only through Career.start_farewell().
			"rival_return": ok = false  # Only through tick(), when there's an old rival.
			"advocate": ok = c.popularity >= 25 and not Managers.has(c.manager)
			"urn": ok = c.popularity >= 20
			"authority": ok = c.alignment == "face" and c.popularity >= 35
			"first_lady": ok = c.alignment == "face" and not Managers.has(c.manager)
			"banzai": ok = c.alignment == "face"
			"mouth", "family": ok = c.alignment == "heel" and not Managers.has(c.manager)
		if ok and ARCS[id].has("manager") and c.manager == ARCS[id]["manager"] and not ARCS[id].has("start"):
			ok = false  # (They're your manager: they won't book a feud with you.)
		if ok:
			out.append(id)
	return out


## Every arc: these, the offers' own and the legends'.
static func exists(id: String) -> bool:
	return ARCS.has(id) or CareerOffers.ARCS.has(id) or CareerLegends.ARCS.has(id)


static func info(id: String) -> Dictionary:
	if ARCS.has(id):
		return ARCS[id]
	if CareerOffers.ARCS.has(id):
		return CareerOffers.ARCS[id]
	return CareerLegends.ARCS.get(id, {})


## The singles belt you hold ("world" first), or "".
static func held_belt(c: Career) -> String:
	for belt in ["world"] + Career.UNDERCARD:
		if c.holds(belt):
			return belt
	return ""


## The champion arc for you now ("" if you're not a champion, or had it).
static func champion_arc(c: Career) -> String:
	if held_belt(c) == "" or "boss_offer" in c.arcs_done or "boss_corner" in c.arcs_done or "boss_feud" in c.arcs_done:
		return ""
	return "boss_corner" if c.alignment == "heel" else "boss_offer"


## Pick the cast for arc `id`: the roles its beats use. `fixed` is who's
## already cast (the one who made you the offer, say).
static func cast_for(c: Career, id: String, fixed: Dictionary = {}) -> Dictionary:
	var arc := info(id)
	var cast := {"boss": Career.BOSS, "shay": "shay"}
	cast.merge(fixed, true)
	var taken := ["shay"] + fixed.values()
	var belt: String = c.arc.get("belt", "")
	if belt != "":
		taken.append_array(c.champion_of(belt))  # (They're cast as the champions.)
	var other: String = Career.BRANDS[1 - Career.BRANDS.find(c.brand)]
	var opposite := "heel" if c.alignment == "face" else "face"
	var mates: Array = c.stable.get("members", [])
	for role in _roles(id):
		if cast.has(role):
			continue
		if Managers.has(role) or Roster.has(role):
			cast[role] = role
			taken.append(role)
			continue
		var pick := ""
		match role:
			"client":
				for client in arc.get("clients", []):
					if Roster.has(client) and client in c._free(taken):
						pick = client
						break
				if pick == "":
					pick = _find(c, taken, "heel" if Managers.alignment(arc.get("manager", "")) == "heel" else c.alignment, "")
			"friend":
				pick = c.partner if c.partner != "" else _find(c, taken, c.alignment, c.brand)
			"mate":
				pick = mates[0] if not mates.is_empty() else _find(c, taken, c.alignment, "")
			"ally", "mentor", "old_friend":
				pick = _find(c, taken, c.alignment, c.brand)
			"invader", "invader2":
				pick = _find(c, taken, "", other)
			"hero", "hero2":
				pick = _find(c, taken, "face", "")
			"champ", "champ2":
				pick = role  # Whoever holds the belt at the time.
			_:
				pick = _find(c, taken, opposite, c.brand)
		cast[role] = pick
		taken.append(pick)
	return cast


## Every role an arc's beats use.
static func _roles(id: String) -> Array:
	var roles := []
	for beat in info(id)["beats"]:
		for r in beat.get("foes", []) + [beat.get("partner", ""), beat.get("run_in", {}).get("role", ""),
				beat.get("manager", {}).get("role", "")]:
			if r != "" and not r in roles:
				roles.append(r)
		for line in beat.get("scene", []) + beat.get("after_win", []) + beat.get("after_loss", []):
			if line[0] != "you" and not line[0] in roles:
				roles.append(line[0])
	return roles


## Someone free to cast, of that alignment and brand if possible ("" for any).
static func _find(c: Career, taken: Array, align: String, on_brand: String) -> String:
	var pool := c._free(taken)
	for strict in [true, false]:
		for id in pool:
			if align != "" and Roster.alignment(id) != align:
				continue
			if strict and on_brand != "" and c.brand_of(id) != on_brand:
				continue
			return id
	return pool[0] if not pool.is_empty() else Roster.ids()[0]


## A cast member's Roster id now ("champ" and "champ2" hold the
## storyline's belt, the World title if it hasn't got one).
static func who(c: Career, role: String) -> String:
	if role == "you":
		return c.wrestler
	var id: String = c.arc.get("cast", {}).get(role, "")
	if id == "champ" or id == "champ2":
		var champs := c.champion_of(story_belt(c))
		var i := 0 if id == "champ" else 1
		return champs[i] if i < champs.size() else ""
	return id


## The belt the storyline's about ("world" if none).
static func story_belt(c: Career) -> String:
	var belt: String = c.arc.get("belt", "")
	return belt if belt != "" else "world"


static func beats(c: Career) -> Array:
	return info(c.arc["id"]).get("beats", []) if not c.arc.is_empty() else []


static func current_beat(c: Career) -> Dictionary:
	var list := beats(c)
	var i := int(c.arc.get("beat", 0))
	return list[i] if i < list.size() else {}


## A beat's kind: the last one is always at the big show (unless it only
## asks you something).
static func kind_of(c: Career) -> String:
	var beat := current_beat(c)
	if beat.is_empty():
		return ""
	if int(c.arc.get("beat", 0)) == beats(c).size() - 1 and not beat.has("choice"):
		return "ppv"
	return beat["kind"]


## Is the next match a story beat?
static func due(c: Career) -> bool:
	var kind := kind_of(c)
	if kind == "" or (kind != "any" and kind != ("ppv" if c.is_ppv() else "tv")):
		return false
	return not (c.is_ppv() and c.show()["match"] in FIXED_SHOWS)


## Book the beat into card `card`.
static func book(c: Career, card: Dictionary) -> void:
	var beat := current_beat(c)
	var type: String = beat.get("match", "standard")
	if type == "title":
		type = {"hardcore": Career.HARDCORE_MATCH, "tag": "tag"}.get(story_belt(c), "show")
	if type == "show":
		type = c.show()["match"] if c.is_ppv() and c.show()["match"] in Career.SINGLES else "standard"
	elif type == "gimmick":
		type = Career.GIMMICKS[(int(c.year) + int(c.month)) % Career.GIMMICKS.size()]
	card["match"] = type
	var foes := []
	var cast: Dictionary = c.arc.get("cast", {})
	for role in beat.get("foes", []):
		# A stand-in you faced last week makes way for someone new (the
		# storyline's real people are the point, so they stay).
		if String(role).begins_with("goon") and cast.get(role, "") in c.last_foes():
			var swap: Array = c._pick_foes(1, cast.values() + [card.get("partner", "")])
			if not swap.is_empty():
				cast[role] = swap[0]
		var id := who(c, role)
		if id == c.wrestler or id == "" or id in foes:
			id = who(c, "goon")  # (You're the champion already: face the next in line.)
		if id == "" or id == c.wrestler or id in foes:
			id = c._pick_foes(1, foes + [card.get("partner", "")])[0]
		foes.append(id)
	card["foes"] = foes
	if beat.get("ambush", false) and foes.size() >= 2:
		card["match"] = "standard"  # Their match. You run in on the first foe (scripts/career_ambush.gd).
		type = "standard"
		card["ambush"] = foes[0]
	card["partner"] = who(c, beat["partner"]) if beat.get("partner", "") != "" else ""
	var r: Dictionary = beat.get("run_in", {})
	card["run_in"] = {"id": who(c, r["role"]), "side": r["side"]} if not r.is_empty() and type in Career.RUN_IN_TYPES else {}
	var m: Dictionary = beat.get("manager", {})
	if not m.is_empty():
		card["your_manager" if m["side"] == "you" else "foe_manager"] = who(c, m["role"])
	var title: String = beat.get("title", "")
	if title == "chase":
		title = story_belt(c)
	if title == "world_story":
		title = "held" if c.holds("world") else "world"
	if title == "held":
		card["title"] = held_belt(c)  # A defense (none if you've lost it since).
	else:
		card["title"] = title if title != "" and not c.holds(title) and foes == c.champion_of(title) else ""
	card["note"] = fill(c, "%s: %s" % [info(c.arc["id"])["name"], beat.get("note", "part %d" % (int(c.arc["beat"]) + 1))])
	# A feud's last match: if your rival holds a belt, it's on the line (and
	# if you hold one, so is yours).
	var last := int(c.arc["beat"]) == beats(c).size() - 1
	if last and card["title"] == "" and foes.size() == 1 and foes[0] == c.rival and type != "tag":
		for belt in Career.RANKED:
			if c.champion_of(belt) == foes and not c.holds(belt) and (belt == "world" or not c.holds("world")):
				card["title"] = belt
		if card["title"] == "":
			card["title"] = held_belt(c)
		if card["title"] != "":
			card["note"] += ", for the %s title" % Career.BELT_SHORT[card["title"]]
	card["arc"] = c.arc["id"]
	card["scene"] = lines(c, beat.get("scene", []))
	card["scene_seen"] = false
	# The go-home match: a promo in the ring first, face to face with whoever
	# you meet at the big show.
	var list := beats(c)
	if list.size() >= 2 and int(c.arc["beat"]) == list.size() - 2:
		var promo := promo_lines(c, list[-1])
		if not promo.is_empty():
			card["promo"] = true
			card["scene"] = lines(c, promo) + card["scene"]
	if beat.has("crowd"):
		card["crowd"] = beat["crowd"]
	if beat.has("prize"):
		card["prize"] = beat["prize"]  # What hangs over the ring in a ladder match.
	if beat.get("screwjob", false):
		card["screwjob"] = true


## A promo before a storyline's last match (`finale`): you call out whoever
## you meet there and they come down to the ring. Empty if there's nobody.
static func promo_lines(c: Career, finale: Dictionary) -> Array:
	var foes: Array = finale.get("foes", [])
	if foes.is_empty():
		return []
	var x: String = foes[0]
	var them := who(c, x)
	if them == "" or them == c.wrestler or not (Roster.has(them) or Managers.has(them)):
		return []
	var type: String = finale.get("match", "show")
	var partner: String = finale.get("partner", "")
	if type == "tag" and partner != "" and foes.size() >= 2:
		return [["you", "{%s} and {%s}. Come out here." % [foes[0], foes[1]]],
				[x, "You want us? You've got us."],
				[partner, "{next}. The two of us against the two of you."],
				[x, "See you at {next}."]]
	var stakes := ""
	if type == "title" or finale.get("title", "") == "chase":
		stakes = " For the {belt} title."
	elif type in GameSettings.MATCH_NAMES and not type in ["standard", "tag"]:
		stakes = " %s." % GameSettings.MATCH_NAMES[type]
	return [["you", "{%s}! Get out here." % x],
			[x, "You've got something to say to me, {you}? Say it to my face."],
			["you", "{next}. You and me.%s" % stakes],
			[x, "See you at {next}."]]


## Scene lines with the names filled in: [speaker id, text].
static func lines(c: Career, raw: Array) -> Array:
	var out := []
	for line in raw:
		out.append([who(c, line[0]), fill(c, line[1])])
	return out


static func fill(c: Career, text: String) -> String:
	var other: String = Career.BRANDS[1 - Career.BRANDS.find(c.brand)]
	var next_show: String = Career.SHOWS[c.month % 12]["name"] if c.is_ppv() else c.show()["name"]
	text = text.replace("{you}", Career.tag_of(c.wrestler)).replace("{brand}", c.brand).replace("{other}", other)
	text = text.replace("{stable}", c.stable.get("name", "your stable")).replace("{next}", next_show)
	text = text.replace("{belt}", Career.BELT_SHORT.get(story_belt(c), "World")).replace("{group}", c.arc.get("group", "them"))
	text = text.replace("{shed}", GameSettings.MATCH_NAMES["shed"])
	if "{h2h}" in text:
		var r: Array = c.record_against(who(c, "rival"))
		text = text.replace("{h2h}", "%d-%d" % [r[0], r[1]])
	for role in c.arc.get("cast", {}):
		text = text.replace("{%s}" % role, Career.tag_of(who(c, role)))
	return text


## The beat's match is over: what it does, the scene after it, and on to the
## next beat (or the end of the arc).
static func result(c: Career, won: bool) -> void:
	if c.card.get("arc", "") == "" or c.card["arc"] != c.arc.get("id", ""):
		return
	var beat := current_beat(c)
	var effect: Dictionary = beat.get("win" if won else "loss", {})
	c._gain(STORY_POP + int(effect.get("pop", 0)))  # Being in a storyline gets you noticed.
	c.points += int(effect.get("points", 0))
	c.boss_favor = clampi(c.boss_favor + int(effect.get("favor", 0)), -100, 100)
	if effect.has("betray") and c.partner == who(c, effect["betray"]):
		c.partner = ""
		c.shots.erase("tag")
	if effect.get("drop_manager", false) and c.manager != "":
		c.news.append("%s isn't your manager any more." % Career.name_of(c.manager))
		c.manager = ""
	if effect.has("leave"):
		var gone := who(c, effect["leave"])
		var other: String = Career.BRANDS[1 - Career.BRANDS.find(c.brand)]
		if Roster.has(gone) and c.brand_of(gone) != other:
			c.brands[gone] = other
			c.news.append("%s has left for %s." % [Career.name_of(gone), other])
	if effect.has("news"):
		c.news.append(fill(c, effect["news"]))
	if effect.get("retire", false):
		c.retiring = true
	if won and c.card.get("crowd", "") == "chairs":
		c.news.append("The crowd threw their chairs into the ring.")
	c.scene.append_array(lines(c, beat.get("after_win" if won else "after_loss", [])))
	c.arc["beat"] = int(c.arc["beat"]) + 1
	if beat.has("choice"):
		var e: Dictionary = beat["choice"].duplicate()
		e["who"] = who(c, e["who"])
		c.event = e  # The answer picks the next arc (Career.answer).
		c.arcs_done.append(c.arc["id"])
		c.arc = {}
		return
	if c.arc["beat"] >= beats(c).size() or (not won and beat.get("end_on_loss", false)):
		finish(c)


static func finish(c: Career) -> void:
	var arc := info(c.arc["id"])
	c.news.append("That's the end of the storyline: %s." % arc["name"])
	if arc.get("start", {}).get("rival", "") != "" and c.rival == who(c, arc["start"]["rival"]):
		c.end_feud(c.rival)
		c.rival = ""
	c.arcs_done.append(c.arc["id"])
	c.arc = {}


## Between matches, with no storyline going: a champion gets the boss's
## attention first; otherwise somebody makes you an offer, and your answer
## starts the next one. (`arc_break` holds them off: tests use it.)
static func tick(c: Career) -> void:
	if not c.arc.is_empty() or c.arc_break > 0 or not c.event.is_empty():
		return
	if c.age >= Career.FAREWELL_AGE and c.farewell_asked != c.year:
		c.farewell_asked = c.year  # Once a year, the boss asks about the end.
		c.event = {"id": "farewell", "who": Career.BOSS, "text": "Mr. Bigsby wants to talk about a farewell tour.",
				"choices": ["Start the farewell tour", "Not yet"]}
		c.scene.append([Career.BOSS, fill(c, "{you}, you've been at this a long time. When you're ready, we'll give you a farewell tour.")])
		return
	var champ := champion_arc(c)
	if champ != "":
		start(c, champ)
		return
	var back := c.returning_rival()
	if back != "" and randf() < Career.RIVAL_RETURN:
		c.old_rivals = c.old_rivals.filter(func(r): return r["id"] != back)
		start(c, "rival_return", {"rival": back})
		return
	CareerOffers.offer(c)


## The arcs that start by themselves, the way they used to (CareerOffers
## falls back on these when nobody has an offer to make).
static func random_arc(c: Career) -> String:
	var options := fitting(c)
	var fresh := options.filter(func(id): return not id in c.arcs_done)
	if fresh.is_empty():
		fresh = options
	return fresh.pick_random() if not fresh.is_empty() else ""


## Start arc `id`. `fixed`: roles already cast. `extra`: more for the arc
## itself (belt, group).
static func start(c: Career, id: String, fixed: Dictionary = {}, extra: Dictionary = {}) -> void:
	var arc := info(id)
	c.arc = {"id": id, "beat": 0, "cast": {}}
	c.arc.merge(extra, true)
	c.arc["cast"] = cast_for(c, id, fixed)
	c.arc_break = 0
	c.news.append("A new storyline begins: %s." % fill(c, arc["name"]))
	var opening: Dictionary = arc.get("start", {})
	if opening.has("manager"):
		c.manager = who(c, opening["manager"])
		c.manager_trust = 5
		c.news.append("%s is your manager now." % Career.name_of(c.manager))
	if opening.has("rival"):
		c.rival = who(c, opening["rival"])
		c.heat = 0  # (The storyline books it, not the usual rivalry.)
		c.news.append("%s is your rival now." % Career.name_of(c.rival))
	if opening.has("partner"):
		c.partner = who(c, opening["partner"])
		c.partner_trust = 3
		c.news.append("You're teaming with %s now." % Career.name_of(c.partner))
	if opening.has("favor"):
		c.boss_favor = int(opening["favor"])
	if opening.has("crown") and not c.holds("world"):
		var champ := who(c, opening["crown"])
		if Roster.has(champ) and not c.champion_of("world").has(champ):
			var held := []
			for b in Career.BELTS:
				if b != "world" and c.champion_of(b).has(champ):
					held.append(b)
			c.belts["world"] = [champ]
			for b in held:
				c._crown(b)  # (Someone else gets the belt they had.)
			c.news.append("%s is the World champion." % Career.name_of(champ))


## "The Betrayal, part 2 of 4" (or "").
static func progress(c: Career) -> String:
	if c.arc.is_empty():
		return ""
	return "%s, part %d of %d" % [fill(c, info(c.arc["id"])["name"]), int(c.arc["beat"]) + 1, beats(c).size()]
