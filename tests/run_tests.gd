extends SceneTree
## Headless tests: godot --headless --path . --script res://tests/run_tests.gd

var failures := 0
var passed := 0

func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("FAIL: " + label)

func _init() -> void:
	test_element_cycle()
	test_tempo_order_and_forecast()
	test_spark_points()
	test_surge()
	test_push_pull()
	test_shield_and_taunt()
	test_determinism()
	test_many_auto_battles()
	print("Tests passed: %d, failed: %d" % [passed, failures])
	quit(1 if failures > 0 else 0)

func new_battle(seed_value := 7) -> Battle:
	var b := Battle.new(seed_value)
	b.setup()
	return b

func play_auto(b: Battle, max_turns := 400) -> int:
	var turns := 0
	while b.result == "" and turns < max_turns:
		var u := b.next_turn()
		if u == null:
			break
		b.ai_act(u)
		turns += 1
	return turns

func test_element_cycle() -> void:
	var b := new_battle()
	var kael := b.heroes[0]
	var imp := b.enemies[0]  # Ember vs Ember
	check(b.element_mod(kael, imp) == 0.0, "same element is neutral")
	var mira := b.heroes[1]  # Tide beats Ember
	check(b.element_mod(mira, imp) == Battle.ADV_MOD, "Tide beats Ember")
	check(b.element_mod(imp, mira) == Battle.DISADV_MOD, "Ember is weak to Tide")
	for k in GameData.BEATS:
		check(GameData.BEATS.has(GameData.BEATS[k]), "cycle closes for " + k)

func test_tempo_order_and_forecast() -> void:
	var b := new_battle()
	var fc := b.forecast(6)
	check(fc.size() == 6, "forecast length")
	check(fc[0].id == "zephy", "fastest unit (Zephy, 120 SPD) acts first")
	var first := b.next_turn()
	check(first == fc[0], "next_turn matches forecast")
	b.basic(first, b.enemies[0])
	var second := b.next_turn()
	check(second == fc[1], "second turn matches forecast")

func test_spark_points() -> void:
	var b := new_battle()
	check(b.sp == Battle.START_SP, "start SP")
	var u := b.next_turn()
	b.basic(u, b.enemies[0])
	check(b.sp == Battle.START_SP + 1, "basic gives +1 SP")
	b.sp = 0
	var hero := b.heroes[0]
	check(not b.can_skill(hero), "skill blocked at 0 SP")
	b.sp = Battle.MAX_SP
	b.next_turn()
	check(b.sp <= Battle.MAX_SP, "SP capped")

func test_surge() -> void:
	var b := new_battle()
	var kael := b.heroes[0]
	b.sp = 3
	check(not b.can_surge(kael), "surge needs 4 SP")
	b.sp = 5
	check(b.surge(kael, "A"), "surge succeeds")
	check(b.sp == 1, "surge costs 4 SP")
	check(kael.surged() and kael.form_name() == "Blaze Duelist", "Kael becomes Blaze Duelist")
	check(kael.current_skill()["name"] == "Blazing Thrust", "branch skill active")
	check(absf(kael.atk() - 160.0 * 1.2) < 0.01, "surge stat boost")
	b.sp = 5
	check(not b.surge(kael, "B"), "only one surge per battle")
	b.end_turn(kael)
	check(kael.surged(), "still surged after 1 turn")
	b.end_turn(kael)
	check(not kael.surged(), "surge ends after 2 turns")
	check(kael.form_name() == "Kael", "back to base form")

func test_push_pull() -> void:
	var b := new_battle()
	var e := b.enemies[0]
	var before := e.av
	b._run_effects(b.heroes[3], [{"type": "push", "target": "enemy", "pct": 0.5}], e)
	check(absf(e.av - (before + 0.5 * e.full_av())) < 0.01, "push adds 50% of a turn")
	var h := b.heroes[0]
	h.av = 10.0
	b._run_effects(b.heroes[3], [{"type": "pull", "target": "all_allies", "pct": 0.9}], null)
	check(h.av == 0.0, "pull clamps at 0")

func test_shield_and_taunt() -> void:
	var b := new_battle()
	var brask := b.heroes[2]
	b.sp = 5
	b.skill(brask, null)
	check(brask.taunt_turns > 0, "Bastion taunts")
	check(brask.shield == int(round(1600 * 0.22)), "Bastion shield = 22% max HP")
	for _i in 5:
		check(b._pick_foe_for(b.enemies[1]) == brask, "enemies target the taunter")
	var hp_before := brask.hp
	b._apply_damage(null, brask, 100, false, 0.0, false)
	check(brask.hp == hp_before, "shield absorbs damage first")

func test_determinism() -> void:
	var a := new_battle(42)
	var b := new_battle(42)
	var ta := play_auto(a)
	var tb := play_auto(b)
	check(ta == tb and a.result == b.result, "same seed, same battle")
	var hp_a := a.heroes.map(func(u): return u.hp)
	var hp_b := b.heroes.map(func(u): return u.hp)
	check(hp_a == hp_b, "same seed, same HP")

func test_many_auto_battles() -> void:
	var wins := 0
	var total_turns := 0
	var n := 300
	for s in n:
		var b := new_battle(1000 + s)
		var t := play_auto(b)
		check(b.result != "", "battle %d finishes (turns %d)" % [s, t])
		total_turns += t
		if b.result == "win":
			wins += 1
	var rate := float(wins) / n
	print("Auto battles: %d, win rate %.0f%%, average %.1f turns" % [n, rate * 100.0, float(total_turns) / n])
	check(rate > 0.55 and rate < 0.97, "auto win rate in a fair band (55-97%%), got %.2f" % rate)
