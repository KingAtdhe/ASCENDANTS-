class_name Battle
extends RefCounted
## Pure battle logic: no nodes, no drawing. Deterministic for a given seed,
## so the same seed always plays out the same (Daily Rift, replays, tests).
## Every change is reported as an event dictionary the UI can animate.

const MAX_SP := 5
const START_SP := 3
const SURGE_COST := 4
const SKILL_COST := 1
const ENERGY_MAX := 100
const ENERGY_PER_ACTION := 20
const ENERGY_PER_HIT := 10
const CRIT_CHANCE := 0.15
const CRIT_MULT := 1.5
const ADV_MOD := 0.3
const DISADV_MOD := -0.2

var rng := RandomNumberGenerator.new()
var heroes: Array[Unit] = []
var enemies: Array[Unit] = []
var sp: int = START_SP
var wave_index := 0
var result := ""  # "", "win", "lose"
var events: Array = []
var _uid := 0

func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value

func setup(party: Array = GameData.PARTY) -> void:
	for id in party:
		heroes.append(_make(id, GameData.HEROES[id], 0))
	_spawn_wave(0)

func _make(id: String, d: Dictionary, side: int) -> Unit:
	_uid += 1
	return Unit.new(id, d, side, _uid)

func _spawn_wave(i: int) -> void:
	wave_index = i
	enemies.clear()
	for id in GameData.WAVES[i]:
		enemies.append(_make(id, GameData.ENEMIES[id], 1))
	_emit({"t": "wave", "index": i, "total": GameData.WAVES.size()})

func _emit(e: Dictionary) -> void:
	events.append(e)

func take_events() -> Array:
	var out := events
	events = []
	return out

# ---------------------------------------------------------------- queries

func all_units() -> Array[Unit]:
	var out: Array[Unit] = []
	out.append_array(heroes)
	out.append_array(enemies)
	return out

func living(side: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in (heroes if side == 0 else enemies):
		if u.alive():
			out.append(u)
	return out

func allies_of(u: Unit) -> Array[Unit]:
	return living(u.side)

func foes_of(u: Unit) -> Array[Unit]:
	return living(1 - u.side)

func element_mod(src: Unit, dst: Unit) -> float:
	if GameData.BEATS.get(src.element, "") == dst.element:
		return ADV_MOD
	if GameData.BEATS.get(dst.element, "") == src.element:
		return DISADV_MOD
	return 0.0

## Next `n` units to act, without changing the battle (for the Tempo Track).
func forecast(n: int) -> Array[Unit]:
	var units: Array[Unit] = []
	var avs: Array[float] = []
	for u in all_units():
		if u.alive():
			units.append(u)
			avs.append(u.av)
	var out: Array[Unit] = []
	if units.is_empty():
		return out
	for _i in n:
		var best := 0
		for j in units.size():
			if avs[j] < avs[best] - 0.0001 or (absf(avs[j] - avs[best]) <= 0.0001 and units[j].uid < units[best].uid):
				best = j
		var step := avs[best]
		for j in units.size():
			avs[j] -= step
		avs[best] = units[best].full_av()
		out.append(units[best])
	return out

# ---------------------------------------------------------------- turn flow

## Advances time to the next unit's turn and returns it (null when the battle is over).
## Start-of-turn effects (burn) are applied here; a unit killed by burn loses its turn.
func next_turn() -> Unit:
	while result == "":
		var actor: Unit = null
		for u in all_units():
			if not u.alive():
				continue
			if actor == null or u.av < actor.av - 0.0001 or (absf(u.av - actor.av) <= 0.0001 and u.uid < actor.uid):
				actor = u
		if actor == null:
			return null
		var step := actor.av
		for u in all_units():
			if u.alive():
				u.av = maxf(0.0, u.av - step)
		_emit({"t": "turn", "unit": actor})
		if actor.burn_turns > 0:
			var dmg := maxi(1, int(round(actor.burn_power)))
			_apply_damage(null, actor, dmg, false, 0.0, true)
			actor.burn_turns -= 1
			if not actor.alive():
				actor.reset_av()
				_check_end()
				continue
		return actor
	return null

func end_turn(u: Unit) -> void:
	u.turns_taken += 1
	if u.taunt_turns > 0:
		u.taunt_turns -= 1
	if u.atk_up_turns > 0:
		u.atk_up_turns -= 1
	if u.surge_turns_left > 0:
		u.surge_turns_left -= 1
		if u.surge_turns_left == 0:
			_emit({"t": "surge_end", "unit": u})
	u.reset_av()
	_check_end()

func _check_end() -> void:
	if result != "":
		return
	if living(0).is_empty():
		result = "lose"
		_emit({"t": "end", "result": result})
	elif living(1).is_empty():
		if wave_index + 1 < GameData.WAVES.size():
			_spawn_wave(wave_index + 1)
		else:
			result = "win"
			_emit({"t": "end", "result": result})

# ---------------------------------------------------------------- actions

func can_skill(u: Unit) -> bool:
	return u.side == 1 or sp >= SKILL_COST

func can_ult(u: Unit) -> bool:
	return u.side == 0 and u.energy >= ENERGY_MAX and not u.current_ult().is_empty()

func can_surge(u: Unit) -> bool:
	return u.can_surge() and sp >= SURGE_COST

## Surge does not end the turn: the hero transforms, then acts in its new form.
func surge(u: Unit, branch: String) -> bool:
	if not can_surge(u):
		return false
	if u.branch == "":
		u.branch = branch
	sp -= SURGE_COST
	u.surge_used = true
	u.surge_turns_left = Unit.SURGE_TURNS
	_emit({"t": "surge", "unit": u, "form": u.form_name(), "sp": sp})
	return true

func basic(u: Unit, target: Unit) -> void:
	_emit({"t": "action", "unit": u, "kind": "basic", "name": "Attack"})
	_run_effects(u, [{"type": "damage", "target": "enemy", "mult": 1.0}], target)
	if u.side == 0:
		sp = mini(MAX_SP, sp + 1)
	_gain_energy(u, ENERGY_PER_ACTION)
	_emit({"t": "sp", "sp": sp})
	end_turn(u)

func skill(u: Unit, target: Unit) -> bool:
	if not can_skill(u):
		return false
	var s := u.current_skill()
	if u.side == 0:
		sp -= SKILL_COST
	_emit({"t": "action", "unit": u, "kind": "skill", "name": s["name"]})
	_run_effects(u, s["effects"], target)
	_gain_energy(u, ENERGY_PER_ACTION)
	_emit({"t": "sp", "sp": sp})
	end_turn(u)
	return true

func ult(u: Unit, target: Unit) -> bool:
	if not can_ult(u):
		return false
	var s := u.current_ult()
	u.energy = 0
	_emit({"t": "action", "unit": u, "kind": "ult", "name": s["name"]})
	_emit({"t": "energy", "unit": u})
	_run_effects(u, s["effects"], target)
	end_turn(u)
	return true

func _gain_energy(u: Unit, amount: int) -> void:
	if u.side != 0 or not u.alive():
		return
	u.energy = mini(ENERGY_MAX, u.energy + amount)
	_emit({"t": "energy", "unit": u})

func _resolve_targets(u: Unit, kind: String, picked: Unit) -> Array[Unit]:
	var foes := foes_of(u)
	var allies := allies_of(u)
	var out: Array[Unit] = []
	match kind:
		"enemy":
			if picked != null and picked.alive() and picked.side != u.side:
				out.append(picked)
			elif not foes.is_empty():
				out.append(foes[0])
		"all_enemies":
			out = foes
		"random_enemy":
			if not foes.is_empty():
				out.append(foes[rng.randi_range(0, foes.size() - 1)])
		"self":
			out.append(u)
		"all_allies":
			out = allies
		"lowest_ally":
			var best: Unit = null
			for a in allies:
				if best == null or a.hp_ratio() < best.hp_ratio():
					best = a
			if best != null:
				out.append(best)
		"top_atk_ally":
			var best2: Unit = null
			for a in allies:
				if a != u and (best2 == null or a.atk() > best2.atk()):
					best2 = a
			out.append(best2 if best2 != null else u)
	return out

func _run_effects(u: Unit, effects: Array, picked: Unit) -> void:
	for e in effects:
		var hits: int = e.get("hits", 1)
		for _h in hits:
			for t in _resolve_targets(u, e["target"], picked):
				if not t.alive():
					continue
				match e["type"]:
					"damage":
						_hit(u, t, float(e["mult"]))
					"burn":
						t.burn_turns = maxi(t.burn_turns, int(e["turns"]))
						t.burn_power = maxf(t.burn_power, u.atk() * 0.35)
						_emit({"t": "status", "unit": t, "text": "Burn"})
					"heal":
						var amt := int(round(u.atk() * float(e["mult"])))
						var before := t.hp
						t.hp = mini(t.max_hp, t.hp + amt)
						_emit({"t": "heal", "unit": t, "amount": t.hp - before})
					"cleanse":
						if t.burn_turns > 0:
							t.burn_turns = 0
							_emit({"t": "status", "unit": t, "text": "Cleansed"})
					"shield":
						var s := int(round(u.max_hp * float(e["pct"])))
						t.shield = maxi(t.shield, s)
						_emit({"t": "shield", "unit": t, "amount": t.shield})
					"taunt":
						t.taunt_turns = maxi(t.taunt_turns, int(e["turns"]))
						_emit({"t": "status", "unit": t, "text": "Taunt"})
					"atk_up":
						t.atk_up_turns = maxi(t.atk_up_turns, int(e["turns"]) + (1 if t == u else 0))
						_emit({"t": "status", "unit": t, "text": "ATK up"})
					"pull":
						t.av = maxf(0.0, t.av - float(e["pct"]) * t.full_av())
						_emit({"t": "status", "unit": t, "text": "Speed up"})
					"push":
						t.av += float(e["pct"]) * t.full_av()
						_emit({"t": "status", "unit": t, "text": "Delayed"})

func _hit(src: Unit, dst: Unit, mult: float) -> void:
	var mod := element_mod(src, dst)
	var dmg := src.atk() * mult * (1.0 + mod) * 1000.0 / (1000.0 + dst.def())
	dmg *= rng.randf_range(0.95, 1.05)
	var crit := rng.randf() < CRIT_CHANCE
	if crit:
		dmg *= CRIT_MULT
	_apply_damage(src, dst, maxi(1, int(round(dmg))), crit, mod, false)

func _apply_damage(src: Unit, dst: Unit, amount: int, crit: bool, mod: float, is_burn: bool) -> void:
	var absorbed := mini(dst.shield, amount)
	dst.shield -= absorbed
	var real := amount - absorbed
	dst.hp = maxi(0, dst.hp - real)
	_emit({"t": "damage", "src": src, "unit": dst, "amount": amount, "absorbed": absorbed,
		"crit": crit, "adv": signf(mod), "burn": is_burn})
	if dst.alive():
		_gain_energy(dst, ENERGY_PER_HIT)
	else:
		dst.burn_turns = 0
		dst.taunt_turns = 0
		dst.shield = 0
		_emit({"t": "death", "unit": dst})

# ---------------------------------------------------------------- AI

## Enemy turn (and the heroes' Auto mode). Returns nothing; events tell what happened.
func ai_act(u: Unit) -> void:
	if u.side == 1:
		_enemy_ai(u)
	else:
		_hero_ai(u)

func _pick_foe_for(u: Unit) -> Unit:
	var foes := foes_of(u)
	if foes.is_empty():
		return null
	for f in foes:
		if f.taunt_turns > 0:
			return f
	if u.side == 1 and rng.randf() < 0.4:
		return foes[rng.randi_range(0, foes.size() - 1)]
	var best: Unit = null
	var best_score := -INF
	for f in foes:
		var score := element_mod(u, f) * 2.0 + (1.0 - f.hp_ratio())
		if score > best_score:
			best_score = score
			best = f
	return best

func _enemy_ai(u: Unit) -> void:
	var target := _pick_foe_for(u)
	var use_skill := u.turns_taken % 3 == 2
	if u.id == "wisp":
		use_skill = false
		for a in allies_of(u):
			if a.hp_ratio() < 0.6:
				use_skill = true
	if use_skill:
		skill(u, target)
	else:
		basic(u, target)

func _hero_ai(u: Unit) -> void:
	var target := _pick_foe_for(u)
	if can_surge(u) and (u.turns_taken >= 1 or living(1).any(func(e): return e.is_boss)):
		surge(u, "A" if rng.randf() < 0.5 else "B")
	if can_ult(u):
		ult(u, target)
		return
	var want_skill := false
	match u.role:
		"Mender":
			for a in allies_of(u):
				if a.hp_ratio() < 0.65 or a.burn_turns > 0:
					want_skill = true
		"Vanguard":
			want_skill = u.taunt_turns == 0
		"Weaver":
			want_skill = sp >= 2
		_:
			want_skill = sp >= 1
	if want_skill and can_skill(u):
		skill(u, target)
	else:
		basic(u, target)
