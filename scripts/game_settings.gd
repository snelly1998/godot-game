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
## Which controller each player uses: pads[0] is Player 1's. Godot numbers
## controllers 0, 1, ... in the order they were plugged in.
var pads: Array[int] = [0, 1]


func swap_pads() -> void:
	pads.reverse()


## Point every p1_/p2_ controller binding in the Input Map at the right pad.
## (project.godot binds Player 1 to pad 0 and Player 2 to pad 1; this
## rewrites those so "Swap controllers" in the menu works.)
func apply_pad_mapping() -> void:
	for slot in 2:
		var prefix := "p%d_" % (slot + 1)
		for action in InputMap.get_actions():
			if not String(action).begins_with(prefix):
				continue
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadButton or event is InputEventJoypadMotion:
					event.device = pads[slot]


## Short rumble on a player's controller (does nothing without one).
func rumble(slot: int, weak: float, strong: float, seconds: float) -> void:
	Input.start_joy_vibration(pads[slot], weak, strong, seconds)


## "CPU Hard" -> "hard", "Human" -> "" (not a CPU).
func cpu_difficulty(slot: int) -> String:
	var t := slots[slot]
	return t.trim_prefix("CPU ").to_lower() if t.begins_with("CPU") else ""
