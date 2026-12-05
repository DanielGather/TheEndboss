class_name BlackEmberDrop
extends RefCounted
## Woher Schwarzglut fällt (PRD Barriere/Schwarzglut/Verderben 5, Muster `RuneDrop`): Ein Boss-Sieg
## gibt sie fest nach der Stufe und würfelt dafür nicht (so bleiben Auswahl, Material und Rune des
## Sieges, wie sie waren); Elite und Schatz-Goblin würfeln je genau einmal mit ihrer Chance. Ohne
## Config fällt nichts. Reine Funktionen (Regel 5).


## Die Schwarzglut eines Sieges über einen Boss dieser Stufe. `has_tiers` false = ein Boss ohne
## Stufen (der Archivar).
static func for_boss(boss_tier: int, has_tiers: bool, catalog: RuneCatalog) -> int:
	var config := _get_config(catalog)
	if config == null:
		return 0
	if not has_tiers:
		return config.untiered_boss_quantity
	if boss_tier >= config.boss_higher_from_tier:
		return config.boss_higher_quantity
	if boss_tier >= config.boss_min_tier:
		return config.boss_quantity
	return 0


## Die Schwarzglut eines erlegten Elites: 1 mit `elite_chance`, sonst 0.
static func roll_elite(catalog: RuneCatalog, rng: RandomNumberGenerator) -> int:
	var config := _get_config(catalog)
	return _roll(config.elite_chance if config != null else 0.0, rng)


## Die Schwarzglut des erlegten Schatz-Goblins: 1 mit `goblin_chance`, sonst 0.
static func roll_goblin(catalog: RuneCatalog, rng: RandomNumberGenerator) -> int:
	var config := _get_config(catalog)
	return _roll(config.goblin_chance if config != null else 0.0, rng)


## Verbraucht immer genau einen Zufallswert, auch ohne Config.
static func _roll(chance: float, rng: RandomNumberGenerator) -> int:
	return 1 if rng.randf() < chance else 0


static func _get_config(catalog: RuneCatalog) -> BlackEmberConfig:
	return catalog.black_ember if catalog != null else null
