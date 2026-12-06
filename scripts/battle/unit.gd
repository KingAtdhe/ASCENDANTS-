class_name Unit
extends RefCounted
## One combatant: stats, current state and the form it is in.

const AV_BASE := 10000.0
const SURGE_STAT_MULT := 1.2
const SURGE_TURNS := 2

var id: String
var uid: int
var side: int  # 0 = player, 1 = enemy
var data: Dictionary
var name: String
var element: String
var role: String
var max_hp: int
var hp: int
var base_atk: float
var base_def: float
var spd: float
var av: float
var energy: int = 0
var shield: int = 0
var burn_turns: int = 0
var burn_power: float = 0.0
var taunt_turns: int = 0
var atk_up_turns: int = 0
var turns_taken: int = 0
var is_boss := false

# Evolution / Surge
var branch: String = ""          # chosen stage-2 branch ("A"/"B"), "" = not chosen yet
var surge_used := false
var surge_turns_left := 0

func _init(p_id: String, p_data: Dictionary, p_side: int, p_uid: int) -> void:
	id = p_id
	data = p_data
	side = p_side
	uid = p_uid
	name = data["name"]
	element = data["element"]
	role = data["role"]
	max_hp = int(data["hp"])
	hp = max_hp
	base_atk = float(data["atk"])
	base_def = float(data["def"])
	spd = float(data["spd"])
	is_boss = data.get("boss", false)
	reset_av()

func alive() -> bool:
	return hp > 0

func surged() -> bool:
	return surge_turns_left > 0

func atk() -> float:
	var a := base_atk
	if surged():
		a *= SURGE_STAT_MULT
	if atk_up_turns > 0:
		a *= 1.25
	return a

func def() -> float:
	return base_def * (SURGE_STAT_MULT if surged() else 1.0)

func full_av() -> float:
	return AV_BASE / spd

func reset_av() -> void:
	av = full_av()

func form_name() -> String:
	if surged() and branch != "":
		return data["branches"][branch]["name"]
	return name

func current_skill() -> Dictionary:
	if surged() and branch != "":
		return data["branches"][branch]["skill"]
	return data["skill"]

func current_ult() -> Dictionary:
	if surged() and branch != "":
		return data["branches"][branch]["ult"]
	return data.get("ult", {})

func can_surge() -> bool:
	return side == 0 and not surge_used and data.has("branches")

func hp_ratio() -> float:
	return float(hp) / float(max_hp)
