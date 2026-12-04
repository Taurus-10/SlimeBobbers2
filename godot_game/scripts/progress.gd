extends Node

const SAVE_PATH := "user://save.cfg"
const BULLET_COUNT := 5
const MAGE_INDEX := 4

const XP_PER_LEVEL := 30

var username := ""
var xp := 0
var balls := 0
var walls := 0
var unlocked := [true, false, false, false, false]
var seen_tutorial := false
var completed: Array = []
var coins := 0
var coins_level := 1
var owned_skins: Array = [0]
var selected_skin := 0
var pending_boxes := 0
var owned_weapons: Array = [0]
var selected_weapon := 0


func level() -> int:
	return 1 + int(xp / XP_PER_LEVEL)


func _ready() -> void:
	load_game()


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	username = String(cfg.get_value("p", "username", ""))
	xp = int(cfg.get_value("p", "xp", 0))
	balls = int(cfg.get_value("p", "balls", 0))
	walls = int(cfg.get_value("p", "walls", 0))
	seen_tutorial = bool(cfg.get_value("p", "seen_tutorial", false))
	var u = cfg.get_value("p", "unlocked", null)
	if u is Array:
		for i in range(mini(u.size(), unlocked.size())):
			unlocked[i] = bool(u[i])
	completed.clear()
	var done = cfg.get_value("p", "completed", [])
	if done is Array:
		for v in done:
			completed.append(String(v))
	coins = int(cfg.get_value("p", "coins", 0))
	coins_level = int(cfg.get_value("p", "coins_level", level()))
	selected_skin = int(cfg.get_value("p", "selected_skin", 0))
	owned_skins = [0]
	var os = cfg.get_value("p", "owned_skins", [0])
	if os is Array:
		owned_skins.clear()
		for v in os:
			owned_skins.append(int(v))
		if not owned_skins.has(0):
			owned_skins.append(0)
	pending_boxes = int(cfg.get_value("p", "pending_boxes", 0))
	selected_weapon = int(cfg.get_value("p", "selected_weapon", 0))
	owned_weapons = [0]
	var ow = cfg.get_value("p", "owned_weapons", [0])
	if ow is Array:
		owned_weapons.clear()
		for v in ow:
			owned_weapons.append(int(v))
		if not owned_weapons.has(0):
			owned_weapons.append(0)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("p", "username", username)
	cfg.set_value("p", "xp", xp)
	cfg.set_value("p", "balls", balls)
	cfg.set_value("p", "walls", walls)
	cfg.set_value("p", "seen_tutorial", seen_tutorial)
	cfg.set_value("p", "unlocked", unlocked)
	cfg.set_value("p", "completed", completed)
	cfg.set_value("p", "coins", coins)
	cfg.set_value("p", "coins_level", coins_level)
	cfg.set_value("p", "owned_skins", owned_skins)
	cfg.set_value("p", "selected_skin", selected_skin)
	cfg.set_value("p", "pending_boxes", pending_boxes)
	cfg.set_value("p", "owned_weapons", owned_weapons)
	cfg.set_value("p", "selected_weapon", selected_weapon)
	cfg.save(SAVE_PATH)


func add_xp(n: int) -> void:
	xp += n
	_grant_level_coins()
	save_game()


func _grant_level_coins() -> void:
	var lvl := level()
	while coins_level < lvl:
		coins_level += 1
		coins += 10


func add_balls(n: int) -> void:
	balls += n


func spend_balls(n: int) -> bool:
	if balls >= n:
		balls -= n
		save_game()
		return true
	return false


func is_unlocked(i: int) -> bool:
	return i >= 0 and i < unlocked.size() and bool(unlocked[i])


func locked_indices() -> Array:
	var r: Array = []
	for i in unlocked.size():
		if not unlocked[i]:
			r.append(i)
	return r


func unlock_random() -> int:
	var locked: Array = []
	for i in unlocked.size():
		if not unlocked[i] and i != MAGE_INDEX:
			locked.append(i)
	if locked.is_empty():
		return -1
	var pick: int = locked[randi() % locked.size()]
	unlocked[pick] = true
	save_game()
	return pick


func unlock_bullet(i: int) -> void:
	if i >= 0 and i < unlocked.size():
		unlocked[i] = true
		save_game()


func grant_box() -> int:
	xp += 100
	var got := -1
	if randf() < 0.4:
		got = unlock_random()
	_grant_level_coins()
	save_game()
	return got


func is_challenge_done(cname: String) -> bool:
	return completed.has(cname)


func mark_challenge_done(cname: String) -> void:
	if cname == "" or completed.has(cname):
		return
	completed.append(cname)
	save_game()


func spend_coins(n: int) -> bool:
	if coins >= n:
		coins -= n
		save_game()
		return true
	return false


func is_skin_owned(i: int) -> bool:
	return owned_skins.has(i)


func buy_skin(i: int, cost: int) -> bool:
	if is_skin_owned(i):
		return true
	if spend_coins(cost):
		owned_skins.append(i)
		selected_skin = i
		save_game()
		return true
	return false


func select_skin(i: int) -> void:
	if is_skin_owned(i):
		selected_skin = i
		save_game()


func is_weapon_owned(i: int) -> bool:
	return owned_weapons.has(i)


func buy_weapon(i: int, cost: int) -> bool:
	if is_weapon_owned(i):
		return true
	if spend_balls(cost):
		owned_weapons.append(i)
		selected_weapon = i
		save_game()
		return true
	return false


func select_weapon(i: int) -> void:
	if is_weapon_owned(i):
		selected_weapon = i
		save_game()


func mark_tutorial_seen() -> void:
	seen_tutorial = true
	save_game()


func reset_account() -> void:
	username = ""
	xp = 0
	balls = 0
	walls = 0
	for i in unlocked.size():
		unlocked[i] = (i == 0)
	seen_tutorial = false
	completed.clear()
	coins = 0
	coins_level = 1
	owned_skins = [0]
	selected_skin = 0
	owned_weapons = [0]
	selected_weapon = 0
	pending_boxes = 0
	save_game()


func unlock_all() -> void:
	for i in unlocked.size():
		unlocked[i] = true
	owned_skins = []
	for i in Guns.SKINS.size():
		owned_skins.append(i)
	owned_weapons = []
	for i in Game.DUEL_WEAPONS.size():
		owned_weapons.append(i)
	save_game()
