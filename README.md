# ASCENDANTS

A 2D turn-based hero collector with branching evolution. Godot 4.7, Android first, portrait.

Design doc: "ASCENDANTS – Game Design Doc" (Claude Docs).

## Milestone 1: battle prototype (0.1.0-m1)

- **Tempo Track:** turn order by speed (`ActionValue = 10000 / SPD`), the next 8 turns are shown at the top.
- **Actions:** Attack (+1 Spark), Skill (1 Spark), Ultimate (full energy), Surge (4 Sparks).
- **Surge:** the hero takes a stage-2 evolution form for 2 turns (+20% stats, new skill and ultimate). The first Surge asks the player to choose one of two branches. One Surge per hero per battle; Surge does not end the turn.
- **Elements:** Ember > Gale > Stone > Volt > Tide > Ember; Lumen and Umbra beat each other (+30% / −20%).
- **Heroes:** Kael, Mira, Brask, Zephy, each with two branches. **Enemies:** 2 waves, ending with the Rift Warden boss.
- Placeholder art is drawn in code (shape = role, colour = element).

## Layout

- `scripts/battle/` – pure battle logic (`Battle`, `Unit`, `GameData`), deterministic per seed.
- `scripts/ui/` – battle screen and unit drawing.
- `tests/run_tests.gd` – headless tests, including 300 seeded auto battles (win rate band check).
- `tests/capture.tscn` – renders reference screenshots under a virtual display.

## Run

```
godot --headless --path . --script res://tests/run_tests.gd
```

A push to `main` builds a debug APK and attaches it to a GitHub Release (`apk-<version>`).

## Art

Character art lives in `art/characters/` (PNG, 2× of the SVG source). The source is `art/make_art.py`, a flat chibi
style shared with the "ASCENDANTS – Hero Art" Claude Design canvas: 4 starter heroes with both stage-2 branch forms,
plus the 4 enemies. Surge swaps a hero to its branch art (`<hero>_a.png` / `<hero>_b.png`).
