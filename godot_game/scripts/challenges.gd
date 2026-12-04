extends Node

const LIST := [
	{"name": "Warm Up", "desc": "Kill 10 slimes in 60s.", "type": "kills_time", "target": 10, "time": 60.0, "boxes": 1},
	{"name": "Getting Going", "desc": "Kill 25 slimes in 60s.", "type": "kills_time", "target": 25, "time": 60.0, "boxes": 1},
	{"name": "Slime Rush", "desc": "Kill 50 slimes in 60s.", "type": "kills_time", "target": 50, "time": 60.0, "boxes": 2},
	{"name": "Slime Storm", "desc": "Kill 80 slimes in 60s.", "type": "kills_time", "target": 80, "time": 60.0, "boxes": 3},
	{"name": "Blitz", "desc": "Kill 30 slimes in 30s.", "type": "kills_time", "target": 30, "time": 30.0, "boxes": 2},
	{"name": "Survivor", "desc": "Stay alive for 60s.", "type": "survive", "target": 0, "time": 60.0, "boxes": 1},
	{"name": "Endurance", "desc": "Stay alive for 120s.", "type": "survive", "target": 0, "time": 120.0, "boxes": 2},
	{"name": "Chain Artist", "desc": "Reach a x5 combo.", "type": "combo", "target": 5, "time": 90.0, "boxes": 1},
	{"name": "Chain Master", "desc": "Reach a x12 combo.", "type": "combo", "target": 12, "time": 120.0, "boxes": 3},
	{"name": "Untouchable", "desc": "Kill 20 slimes, take no damage.", "type": "kills_nohit", "target": 20, "time": 90.0, "boxes": 2},
	{"name": "Flawless Rush", "desc": "Kill 40 slimes, take no damage.", "type": "kills_nohit", "target": 40, "time": 120.0, "boxes": 3},
	{"name": "Ascension", "desc": "Reach a x40 combo — unlocks the Mage.", "type": "combo", "target": 40, "time": 240.0, "boxes": 0, "unlock": 4},
]

var current := -1
var active := false

var run_kills := 0
var run_elapsed := 0.0
var run_combo := 0
var resuming := false


func select(index: int) -> void:
	current = index
	active = index >= 0
	_reset_run()


func clear() -> void:
	current = -1
	active = false
	_reset_run()


func _reset_run() -> void:
	run_kills = 0
	run_elapsed = 0.0
	run_combo = 0
	resuming = false


func def() -> Dictionary:
	if current >= 0 and current < LIST.size():
		return LIST[current]
	return {}
