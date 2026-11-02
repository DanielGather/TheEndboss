class_name EliteRoll
extends RefCounted
## Der Elite-Wurf (`rollElite` in PRD_Dungeon_Skalierung 8.1): wie wahrscheinlich ein Gegner ein
## Elite ist und welche Affixe er bekommt. Reine Funktionen (Regel 5); der Zufall kommt als
## Parameter.


## Die Wahrscheinlichkeit, dass ein neuer Gegner ein Elite ist: `min(max_chance, base_chance x
## Stufen-Kurve x Zeit-Kurve)`; 0, wenn Elites aus sind oder die Stufe unter `min_tier_for_elites`
## liegt. `chance_multiplier` ist der Faktor der Modifikatoren (vor der Obergrenze).
static func get_chance(
	config: EliteConfig, tier: int, minutes: float, chance_multiplier: float = 1.0
) -> float:
	if not config.enabled or tier < config.min_tier_for_elites:
		return 0.0
	var chance := (
		config.base_chance
		* config.chance_per_tier.evaluate(tier - 1)
		* config.chance_per_minute.evaluate(minutes)
	)
	return minf(config.max_chance, chance * chance_multiplier)


## Würfelt, ob es ein Elite wird. Bei Wahrscheinlichkeit 0 wird nicht gewürfelt.
static func roll_is_elite(chance: float, rng: RandomNumberGenerator) -> bool:
	return chance > 0.0 and rng.randf() < chance


## Wie viele Affixe ein Elite auf dieser Stufe bekommt: der Eintrag mit der größten `from_tier`
## bis zur Stufe, darin ein Wurf zwischen `min_count` und `max_count`.
static func roll_affix_count(config: EliteConfig, tier: int, rng: RandomNumberGenerator) -> int:
	var matching: EliteAffixCount = null
	for entry in config.affix_count:
		if entry.from_tier <= tier and (matching == null or entry.from_tier > matching.from_tier):
			matching = entry
	if matching == null:
		return 0
	return rng.randi_range(matching.min_count, matching.max_count)


## Wählt die Affixe nach Gewicht aus denen, die passen (Stufe, Art des Gegners, vereinbar mit den
## schon gewählten, jeder höchstens einmal). Gibt es weniger passende als gewünscht, bekommt der
## Elite weniger.
static func roll_affixes(
	config: EliteConfig,
	available_affixes: Array[AffixDef],
	enemy_def: EnemyDef,
	tier: int,
	rng: RandomNumberGenerator
) -> Array[AffixDef]:
	var chosen: Array[AffixDef] = []
	for _pick in roll_affix_count(config, tier, rng):
		var candidates := _find_candidates(available_affixes, chosen, enemy_def, tier)
		if candidates.is_empty():
			break
		chosen.append(_pick_by_weight(candidates, rng))
	return chosen


## Der Elite eines Gegners: Affixe gewürfelt und alles Nötige für Größe, Aussehen und Explosionen.
static func build(
	config: EliteConfig,
	available_affixes: Array[AffixDef],
	enemy_def: EnemyDef,
	tier: int,
	total_damage_multiplier: float,
	rng: RandomNumberGenerator
) -> EliteInfo:
	return EliteInfo.create(
		roll_affixes(config, available_affixes, enemy_def, tier, rng),
		config,
		total_damage_multiplier
	)


static func _find_candidates(
	available_affixes: Array[AffixDef], chosen: Array[AffixDef], enemy_def: EnemyDef, tier: int
) -> Array[AffixDef]:
	var candidates: Array[AffixDef] = []
	for affix in available_affixes:
		if affix.min_tier > tier or not affix.allows_archetype(enemy_def.get_archetype()):
			continue
		var is_usable := not chosen.has(affix)
		for other in chosen:
			is_usable = is_usable and affix.is_compatible_with(other)
		if is_usable:
			candidates.append(affix)
	return candidates


static func _pick_by_weight(candidates: Array[AffixDef], rng: RandomNumberGenerator) -> AffixDef:
	var total_weight := 0.0
	for affix in candidates:
		total_weight += affix.weight
	var roll := rng.randf() * total_weight
	for affix in candidates:
		roll -= affix.weight
		if roll < 0.0:
			return affix
	return candidates[candidates.size() - 1]
