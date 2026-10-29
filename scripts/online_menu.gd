extends Control
## The Online screen: host a match or join a friend's (scripts/online.gd),
## with a lobby code or directly by address.
## The host sets up the match here, then both pick wrestlers on character
## select. The friend just waits here between matches.

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"

## One-on-one matches only, for now.
const MATCH_TYPES := ["standard", "cage", "backstage", "shed", "tencount", "iron", "tapout", "cash",
		"tlc", "nhb", "casket", "staple", "barbed"]
const SAVE_FILE := "user://online.cfg"  ## The last code or address you joined (and the lobby server).

var _start_page: VBoxContainer
var _host_page: VBoxContainer
var _join_page: VBoxContainer
var _status: Label
var _address: LineEdit
var _server: LineEdit
var _code_row: HBoxContainer
var _code_label: Label
var _where: Label
var _match_button: Button
var _venue_button: Button
var _items_button: Button
var _entrances_button: Button
var _interference_button: Button
var _pick_button: Button


func _ready() -> void:
	var title := _label("ONLINE", 64)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 34)
	title.size = Vector2(1280, 90)
	add_child(title)
	var sub := _label("FIGHT A FRIEND ON ANOTHER COMPUTER", 22)
	sub.add_theme_color_override("font_color", UiStyle.GOLD)
	sub.position = Vector2(0, 124)
	sub.size = Vector2(1280, 40)
	add_child(sub)

	_start_page = _page()
	_start_page.position.y = 176
	_button(_start_page, "Host with a Lobby Code", _on_host_lobby)
	_button(_start_page, "Host Direct (IP / Wi-Fi)", _on_host)
	_address = LineEdit.new()
	_address.placeholder_text = "Lobby code, or the host's address"
	_address.custom_minimum_size = Vector2(400, 50)
	_address.add_theme_font_size_override("font_size", 22)
	_address.text = _saved_address()
	_address.text_submitted.connect(func(_t): _on_join())
	_start_page.add_child(_address)
	_button(_start_page, "Join", _on_join)
	_button(_start_page, "Back", _back)
	var server_label := _label("Lobby server", 18)
	_start_page.add_child(server_label)
	_server = LineEdit.new()
	_server.placeholder_text = Online.LOBBY_SERVER if Online.LOBBY_SERVER != "" else "e.g. lobby.example.com"
	_server.text = Online.lobby_server if Online.lobby_server != Online.LOBBY_SERVER else ""
	_server.custom_minimum_size = Vector2(400, 40)
	_server.add_theme_font_size_override("font_size", 18)
	_server.text_changed.connect(func(t: String): Online.set_lobby_server(t))
	_start_page.add_child(_server)

	_host_page = _page()
	_code_row = HBoxContainer.new()
	_code_row.add_theme_constant_override("separation", 10)
	_code_label = _label("", 22)
	_code_label.custom_minimum_size = Vector2(290, 50)
	_code_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_code_label.clip_text = true
	_code_row.add_child(_code_label)
	var copy := Button.new()
	copy.text = "Copy"
	copy.custom_minimum_size = Vector2(100, 50)
	copy.add_theme_font_size_override("font_size", 22)
	copy.pressed.connect(func(): DisplayServer.clipboard_set(Online.lobby_code))
	_code_row.add_child(copy)
	_host_page.add_child(_code_row)
	_where = _label("", 20)
	_where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_where.custom_minimum_size = Vector2(400, 0)
	_host_page.add_child(_where)
	_match_button = _button(_host_page, "", _cycle_match)
	_venue_button = _button(_host_page, "", _cycle_venue)
	_items_button = _button(_host_page, "", func():
		GameSettings.items = not GameSettings.items
		_refresh())
	_entrances_button = _button(_host_page, "", func():
		GameSettings.entrances = not GameSettings.entrances
		_refresh())
	_interference_button = _button(_host_page, "", _cycle_interference)
	_pick_button = _button(_host_page, "Pick Wrestlers", _on_pick)
	_button(_host_page, "Stop Hosting", _on_leave)
	_host_page.position.y = 172
	_host_page.add_theme_constant_override("separation", 6)
	for b in _host_page.get_children():
		if b is Button:
			b.custom_minimum_size.y = 42

	_join_page = _page()
	_button(_join_page, "Leave", _on_leave)

	_status = _label("", 22)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.position = Vector2(140, 640)
	_status.size = Vector2(1000, 70)
	add_child(_status)

	if not (GameSettings.match_type in MATCH_TYPES):
		GameSettings.match_type = "standard"
	Online.changed.connect(_refresh)
	_refresh()
	_focus_page()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music("theme_menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not Online.is_online():
		_back()


func _back() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _on_host() -> void:
	Online.host_game()
	_focus_page()


func _on_host_lobby() -> void:
	await Online.host_lobby()
	if is_inside_tree():
		_focus_page()


## A lobby code has no dots in it; an address (192.168.1.20, my.house.net) does.
func _on_join() -> void:
	var text := _address.text.strip_edges()
	var cfg := ConfigFile.new()
	cfg.load(SAVE_FILE)
	cfg.set_value("online", "address", text)
	cfg.save(SAVE_FILE)
	if text.contains(".") or text == "localhost":
		Online.join_game(text)
	else:
		await Online.join_lobby(text)
	if is_inside_tree():
		_focus_page()


func _on_leave() -> void:
	Online.leave()
	_focus_page()


## Both humans, Player 2 over the network, then character select.
func _on_pick() -> void:
	if not Online.friend_here:
		return
	GameSettings.mode = GameSettings.Mode.VS
	GameSettings.slots.assign(["Human", "Human", "Off", "Off"])
	get_tree().change_scene_to_file(select_scene)


func _cycle_match() -> void:
	var i := MATCH_TYPES.find(GameSettings.match_type)
	GameSettings.match_type = MATCH_TYPES[(i + 1) % MATCH_TYPES.size()]
	_refresh()


func _cycle_venue() -> void:
	var ids: Array = Venue.IDS + ["random"]
	GameSettings.venue = ids[(ids.find(GameSettings.venue) + 1) % ids.size()]
	_refresh()


func _cycle_interference() -> void:
	var steps: Array = GameSettings.INTERFERENCE_STEPS
	GameSettings.interference = steps[(steps.find(GameSettings.interference) + 1) % steps.size()]
	_refresh()


func _refresh() -> void:
	var role: int = Online.role
	_start_page.visible = role == Online.Role.NONE
	for c in _start_page.get_children():
		if c is Button:
			c.disabled = Online.busy and c.text != "Back"
		elif c is LineEdit:
			c.editable = not Online.busy
	_host_page.visible = role == Online.Role.HOST
	_join_page.visible = role == Online.Role.CLIENT
	_status.text = Online.status
	if role == Online.Role.HOST:
		var lan := Online.local_addresses()
		_code_row.visible = Online.lobby_code != ""
		_code_label.text = "Code: " + Online.lobby_code
		_code_label.tooltip_text = Online.lobby_code
		if Online.lobby_code != "":
			_where.text = "Send your friend this code (Copy, then paste it in a message). They type it in and press Join."
		else:
			_where.text = "Your address: %s (port %d)\nOver the internet, forward UDP port %d on your router and give your friend your public IP." \
					% [", ".join(lan) if not lan.is_empty() else "unknown", Online.PORT, Online.PORT]
		var type := GameSettings.match_type
		_match_button.text = "Match:  %s" % GameSettings.MATCH_NAMES.get(type, type)
		_venue_button.text = "Venue:  %s" % Venue.display_name(GameSettings.venue)
		_venue_button.visible = type != "backstage"
		_items_button.text = "Items:  %s" % ("On" if GameSettings.items else "Off")
		_entrances_button.text = "Entrances:  %s" % ("On" if GameSettings.entrances else "Off")
		_entrances_button.visible = type != "backstage"
		_interference_button.text = "Interference:  " + ("Off" if GameSettings.interference == 0 else "%d%%" % GameSettings.interference)
		_interference_button.visible = Interference.ALLOWED.has(type)
		_pick_button.disabled = not Online.friend_here
		_pick_button.text = "Pick Wrestlers" if Online.friend_here else "Pick Wrestlers (waiting for your friend)"


func _focus_page() -> void:
	match Online.role:
		Online.Role.NONE: (_start_page.get_child(0) as Control).grab_focus()
		Online.Role.HOST: _match_button.grab_focus()
		Online.Role.CLIENT: (_join_page.get_child(0) as Control).grab_focus()


func _saved_address() -> String:
	var cfg := ConfigFile.new()
	return str(cfg.get_value("online", "address", "")) if cfg.load(SAVE_FILE) == OK else ""


func _page() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(440, 186)
	box.size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	return box


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 50)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l
