extends Node
## Choices made in the menu, kept while scenes change. This script is an
## "autoload" (Project Settings > Globals), so every scene can read
## GameSettings.mode and friends.

enum Mode { VS, TRAINING }

## What sits in each player slot. HUMAN reads that player's keys/gamepad.
const SLOT_TYPES := ["Human", "CPU Easy", "CPU Normal", "CPU Hard"]

var mode: Mode = Mode.VS
var slots: Array[String] = ["Human", "Human"]   ## Player 1, Player 2.
var stocks: int = 3
var items: bool = true  ## Chairs, tables and ladders drop into the match.
## Which controller each player uses: pads[0] is Player 1's. 0 means the
## first controller Godot sees, 1 the second, in the order they connected.
var pads: Array[int] = [0, 1]


func _ready() -> void:
	# Plugging a controller in (or out) changes the device numbers, so re-map.
	Input.joy_connection_changed.connect(func(_id, _connected): apply_pad_mapping())
	apply_pad_mapping()


func swap_pads() -> void:
	pads.reverse()


## How many people are playing (Training is always one).
func human_count() -> int:
	if mode == Mode.TRAINING:
		return 1
	return slots.count("Human")


## The Godot device number a player's controller has right now, or -1 for
## "any controller". With only one person playing, any controller works for
## them, so it doesn't matter which number the system gave it (some
## systems and tools like Steam or DS4Windows don't start at 0).
func pad_device(slot: int) -> int:
	if human_count() <= 1:
		return -1
	var joys := Input.get_connected_joypads()
	return joys[pads[slot]] if pads[slot] < joys.size() else pads[slot]


## Point every p1_/p2_ controller binding in the Input Map at the right pad,
## so "Swap controllers" in the menu works.
func apply_pad_mapping() -> void:
	for slot in 2:
		var prefix := "p%d_" % (slot + 1)
		var device := pad_device(slot)
		for action in InputMap.get_actions():
			if not String(action).begins_with(prefix):
				continue
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadButton or event is InputEventJoypadMotion:
					event.device = device


## Short rumble on a player's controller (does nothing without one).
func rumble(slot: int, weak: float, strong: float, seconds: float) -> void:
	var device := pad_device(slot)
	for id in Input.get_connected_joypads():
		if device == -1 or id == device:
			Input.start_joy_vibration(id, weak, strong, seconds)


## "CPU Hard" -> "hard", "Human" -> "" (not a CPU).
func cpu_difficulty(slot: int) -> String:
	var t := slots[slot]
	return t.trim_prefix("CPU ").to_lower() if t.begins_with("CPU") else ""
