extends SceneTree
# Your own names (CustomNames, Settings > Names): exporting every name to a
# CSV file, changing some, importing it back, and the game using them (the
# select screen data, finishers, tag teams, managers), then resetting.
# Run with:
#   godot --headless -s tests/custom_names_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func _initialize() -> void:
	_run()

func _run() -> void:
	CustomNames.use_save_file("user://test_names.json")
	CustomNames.reset()
	Roster.use_save_file("user://test_names_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	check(CustomNames.count() == 0, "starts with the game's own names")

	# Export: a header, then everyone.
	var path := "user://test_wrestler_names.csv"
	check(CustomNames.export_file(path), "the file is written")
	var rows := CustomNames._parse_csv(CustomNames.export_text())
	check(rows[0] == CustomNames.HEADER, "it starts with the header row")
	var wrestlers := rows.filter(func(r): return r[0] == "Wrestler")
	check(wrestlers.size() == Roster.ORDER.size(), "one row per wrestler (%d)" % wrestlers.size())
	check(rows.any(func(r): return r[0] == "Tag Team" and r[1] == "mega_powers" and r[2] == "The Superstars"), "tag teams are in it")
	check(rows.any(func(r): return r[0] == "Stable" and r[1] == "evolution"), "stables are in it")
	check(rows.any(func(r): return r[0] == "Manager" and r[1] == "bearer" and r[2] == "Mortimer Gloom"), "managers are in it")
	var hank: Array = wrestlers.filter(func(r): return r[1] == "hank")[0]
	check(hank == ["Wrestler", "hank", "Hurricane Hank", "HANK", "HURRICANE BOOT", "HURRICANE LEG DROP"], "Hank's row has his names (%s)" % [hank])

	# Importing the file as it is changes nothing.
	var r := CustomNames.import_file(path)
	check(r["ok"] and CustomNames.count() == 0, "importing it unchanged keeps every name (%s)" % r["message"])

	# Change some names (like a spreadsheet would save it: CRLF, quotes, BOM).
	var text := CustomNames.export_text()
	text = text.replace("Wrestler,hank,Hurricane Hank,HANK,HURRICANE BOOT,HURRICANE LEG DROP",
			"Wrestler,hank,\"Hollywood, Hank\",hh,Big Boot of Doom,The Big Drop")
	text = text.replace("Wrestler,duke,Dazzlin' Duke,DUKE,", "Wrestler,duke,,,")  # Blank = keep.
	text = text.replace("Tag Team,mega_powers,The Superstars,SUPERSTARS,", "Tag Team,mega_powers,The Mega Guys,MEGA GUYS,")
	text = text.replace("Manager,bearer,Mortimer Gloom,GLOOM", "Manager,bearer,Paul Urnman,URNMAN")
	text += "Wrestler,nobody,Who,WHO,,\n"
	var bytes := PackedByteArray([0xEF, 0xBB, 0xBF])
	bytes.append_array(text.replace("\n", "\r\n").to_utf8_buffer())
	r = CustomNames.import_bytes(bytes)
	check(r["ok"] and int(r["skipped"]) == 1, "the changed file imports, skipping the made-up row (%s)" % r["message"])
	var d := Roster.info("hank")
	check(d["name"] == "Hollywood, Hank" and d["tag"] == "HH", "Hank is renamed (%s / %s)" % [d["name"], d["tag"]])
	check(d["signature_name"] == "BIG BOOT OF DOOM", "his signature too")
	check(Finishers.name_of("hurricane_leg_drop") == "THE BIG DROP", "and his finisher")
	check(CustomNames.finisher_text("HURRICANE LEG DROP") == "THE BIG DROP", "the finisher's show says the new name")
	check(Roster.info("duke")["name"] == "Dazzlin' Duke", "a blank cell keeps the game's name")
	check(TagTeams.group("mega_powers")["name"] == "The Mega Guys" and TagTeams.group("mega_powers")["short"] == "MEGA GUYS", "the tag team is renamed")
	check(Managers.name_of("bearer") == "Paul Urnman" and Managers.tag_of("bearer") == "URNMAN", "the manager is renamed")
	check(Roster.original("hank")["name"] == "Hurricane Hank", "the game's own data is untouched")

	# A wrestler in the arena gets the names.
	var w := Wrestler.new()
	Roster.apply(w, "hank", false)
	check(w.signature_name == "BIG BOOT OF DOOM", "a wrestler in a match uses the new signature name")
	w.free()

	# Kept after a restart.
	CustomNames.use_save_file(CustomNames.save_path)
	check(Roster.info("hank")["name"] == "Hollywood, Hank", "the names are saved")

	# Exporting again gives back your names, and Excel's semicolon CSVs work.
	var again := CustomNames.export_text()
	check(again.contains("\"Hollywood, Hank\",HH,BIG BOOT OF DOOM,THE BIG DROP"), "exporting again has your names")
	var semi := "Type;ID;Name;Short Name;Signature;Finisher\nWrestler;rayo;El Rayo Dos;;;\n"
	r = CustomNames.import_text(semi)
	check(r["ok"] and Roster.info("rayo")["name"] == "El Rayo Dos", "a semicolon file imports")
	check(Roster.info("hank")["name"] == "Hurricane Hank", "and names not in the file go back to the game's own")

	# A name changed in Create a Wrestler beats the file.
	var edit: Dictionary = Roster.info("rayo").duplicate(true)
	edit["name"] = "Rayo Made Here"
	Roster.save_edit("rayo", edit)
	check(Roster.info("rayo")["name"] == "Rayo Made Here", "a Create a Wrestler rename wins")
	Roster.remove("rayo")

	check(not CustomNames.import_text("hello there\njust some text")["ok"], "a file with no names in it is turned down")
	CustomNames.reset()
	check(CustomNames.count() == 0 and Roster.info("rayo")["name"] == "El Rayo", "reset goes back to the game's own names")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
