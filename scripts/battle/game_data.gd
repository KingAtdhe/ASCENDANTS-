class_name GameData
extends RefCounted
## All hero, form and enemy data for the milestone-1 prototype.
## Content is plain data so new heroes and forms need no new code.
##
## Effect targets: enemy (the picked target), all_enemies, random_enemy (one per hit),
## self, all_allies, lowest_ally, top_atk_ally.

const ELEMENT_COLORS := {
	"Ember": Color("#ff6b3d"),
	"Tide": Color("#3da5ff"),
	"Gale": Color("#5fe0a0"),
	"Stone": Color("#c49a6c"),
	"Volt": Color("#ffd23f"),
	"Lumen": Color("#fff1b8"),
	"Umbra": Color("#a66bff"),
}

## Attacker element -> element it beats.
const BEATS := {
	"Ember": "Gale", "Gale": "Stone", "Stone": "Volt", "Volt": "Tide", "Tide": "Ember",
	"Lumen": "Umbra", "Umbra": "Lumen",
}

const HEROES := {
	"kael": {
		"name": "Kael", "element": "Ember", "role": "Striker",
		"hp": 1100, "atk": 160, "def": 80, "spd": 108,
		"skill": {"name": "Cinder Lunge", "effects": [
			{"type": "damage", "target": "enemy", "mult": 2.2},
			{"type": "burn", "target": "enemy", "turns": 2}]},
		"ult": {"name": "Flame Rush", "effects": [
			{"type": "damage", "target": "all_enemies", "mult": 1.6},
			{"type": "burn", "target": "all_enemies", "turns": 2}]},
		"branches": {
			"A": {"name": "Blaze Duelist", "desc": "Single-target burst",
				"skill": {"name": "Blazing Thrust", "effects": [
					{"type": "damage", "target": "enemy", "mult": 3.0},
					{"type": "burn", "target": "enemy", "turns": 2}]},
				"ult": {"name": "Duelist's Verdict", "effects": [
					{"type": "damage", "target": "enemy", "mult": 4.2}]}},
			"B": {"name": "Ash Ronin", "desc": "Multi-hit, spreads burn",
				"skill": {"name": "Ash Flurry", "effects": [
					{"type": "damage", "target": "random_enemy", "mult": 0.9, "hits": 3},
					{"type": "burn", "target": "all_enemies", "turns": 2}]},
				"ult": {"name": "Cinder Storm", "effects": [
					{"type": "damage", "target": "all_enemies", "mult": 2.0},
					{"type": "burn", "target": "all_enemies", "turns": 3}]}},
		},
	},
	"mira": {
		"name": "Mira", "element": "Tide", "role": "Mender",
		"hp": 1000, "atk": 110, "def": 90, "spd": 102,
		"skill": {"name": "Riptide Bloom", "effects": [
			{"type": "heal", "target": "all_allies", "mult": 1.4},
			{"type": "cleanse", "target": "all_allies"}]},
		"ult": {"name": "Tidal Grace", "effects": [
			{"type": "heal", "target": "all_allies", "mult": 2.6},
			{"type": "shield", "target": "all_allies", "pct": 0.08}]},
		"branches": {
			"A": {"name": "Spring Sage", "desc": "Big single heals",
				"skill": {"name": "Wellspring", "effects": [
					{"type": "heal", "target": "lowest_ally", "mult": 4.0},
					{"type": "cleanse", "target": "lowest_ally"}]},
				"ult": {"name": "Font of Life", "effects": [
					{"type": "heal", "target": "lowest_ally", "mult": 6.0},
					{"type": "heal", "target": "all_allies", "mult": 1.6}]}},
			"B": {"name": "Tide Oracle", "desc": "Cleanse and speed up allies",
				"skill": {"name": "Current Call", "effects": [
					{"type": "heal", "target": "all_allies", "mult": 1.1},
					{"type": "cleanse", "target": "all_allies"},
					{"type": "pull", "target": "all_allies", "pct": 0.15}]},
				"ult": {"name": "High Tide", "effects": [
					{"type": "heal", "target": "all_allies", "mult": 2.0},
					{"type": "pull", "target": "all_allies", "pct": 0.35}]}},
		},
	},
	"brask": {
		"name": "Brask", "element": "Stone", "role": "Vanguard",
		"hp": 1600, "atk": 100, "def": 140, "spd": 94,
		"skill": {"name": "Bastion", "effects": [
			{"type": "taunt", "target": "self", "turns": 2},
			{"type": "shield", "target": "self", "pct": 0.22}]},
		"ult": {"name": "Mountain Wall", "effects": [
			{"type": "taunt", "target": "self", "turns": 2},
			{"type": "shield", "target": "all_allies", "pct": 0.15}]},
		"branches": {
			"A": {"name": "Granite Warden", "desc": "Shields the team",
				"skill": {"name": "Granite Ward", "effects": [
					{"type": "taunt", "target": "self", "turns": 2},
					{"type": "shield", "target": "all_allies", "pct": 0.12}]},
				"ult": {"name": "Living Fortress", "effects": [
					{"type": "taunt", "target": "self", "turns": 3},
					{"type": "shield", "target": "all_allies", "pct": 0.25}]}},
			"B": {"name": "Quake Brute", "desc": "Taunt and counter damage",
				"skill": {"name": "Quake Slam", "effects": [
					{"type": "taunt", "target": "self", "turns": 2},
					{"type": "damage", "target": "enemy", "mult": 1.8}]},
				"ult": {"name": "Faultline", "effects": [
					{"type": "taunt", "target": "self", "turns": 2},
					{"type": "damage", "target": "all_enemies", "mult": 2.0},
					{"type": "push", "target": "all_enemies", "pct": 0.2}]}},
		},
	},
	"zephy": {
		"name": "Zephy", "element": "Gale", "role": "Weaver",
		"hp": 950, "atk": 120, "def": 85, "spd": 120,
		"skill": {"name": "Tailwind", "effects": [
			{"type": "pull", "target": "top_atk_ally", "pct": 0.5},
			{"type": "atk_up", "target": "top_atk_ally", "turns": 2}]},
		"ult": {"name": "Gale Front", "effects": [
			{"type": "pull", "target": "all_allies", "pct": 0.3},
			{"type": "push", "target": "all_enemies", "pct": 0.25}]},
		"branches": {
			"A": {"name": "Sky Herald", "desc": "Pulls allies forward",
				"skill": {"name": "Herald's Call", "effects": [
					{"type": "pull", "target": "all_allies", "pct": 0.25},
					{"type": "atk_up", "target": "all_allies", "turns": 2}]},
				"ult": {"name": "Skyward Charge", "effects": [
					{"type": "pull", "target": "all_allies", "pct": 0.6},
					{"type": "atk_up", "target": "all_allies", "turns": 2}]}},
			"B": {"name": "Storm Jester", "desc": "Pushes enemies back",
				"skill": {"name": "Jester's Gust", "effects": [
					{"type": "damage", "target": "enemy", "mult": 1.3},
					{"type": "push", "target": "enemy", "pct": 0.45}]},
				"ult": {"name": "Pandemonium", "effects": [
					{"type": "damage", "target": "all_enemies", "mult": 1.2},
					{"type": "push", "target": "all_enemies", "pct": 0.4}]}},
		},
	},
}

const ENEMIES := {
	"grunt": {"name": "Rift Grunt", "element": "Stone", "role": "Vanguard",
		"hp": 1100, "atk": 190, "def": 100, "spd": 88,
		"skill": {"name": "Rock Bash", "effects": [{"type": "damage", "target": "enemy", "mult": 1.8}]}},
	"imp": {"name": "Ember Imp", "element": "Ember", "role": "Striker",
		"hp": 800, "atk": 220, "def": 70, "spd": 112,
		"skill": {"name": "Spark Spit", "effects": [
			{"type": "damage", "target": "enemy", "mult": 1.5},
			{"type": "burn", "target": "enemy", "turns": 2}]}},
	"wisp": {"name": "Tide Wisp", "element": "Tide", "role": "Mender",
		"hp": 900, "atk": 160, "def": 80, "spd": 100,
		"skill": {"name": "Murky Mend", "effects": [{"type": "heal", "target": "lowest_ally", "mult": 2.2}]}},
	"warden": {"name": "Rift Warden", "element": "Volt", "role": "Vanguard", "boss": true,
		"hp": 3600, "atk": 270, "def": 110, "spd": 104,
		"skill": {"name": "Storm Collapse", "effects": [
			{"type": "damage", "target": "all_enemies", "mult": 1.3},
			{"type": "push", "target": "all_enemies", "pct": 0.15}]}},
}

const WAVES := [
	["imp", "grunt", "wisp"],
	["imp", "warden", "imp"],
]

const PARTY := ["kael", "mira", "brask", "zephy"]
