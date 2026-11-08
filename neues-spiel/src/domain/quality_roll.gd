class_name QualityRoll
extends RefCounted
## Der Qualitätswurf beim Herstellen (PRD Crafting-Qualität 3). Reine Funktionen ohne Zeit und ohne
## eigenen Zufall: Der `RandomNumberGenerator` kommt als Parameter (Regel 5), die Werte stehen in
## der `QualityConfig` und im `ArtworkEffectPool`.
##
## Ablauf von `roll`: Die Chance jeder Stufe wächst mit dem Abstand zwischen Berufslevel und
## Rezept-Level (`get_chances`). Ein einziger Zufallswert entscheidet, von oben nach unten geprüft
## (Kunstwerk, Meisterwerk, Erlesen, Gut, sonst Normal). Dann greift das Mitleid: Hat der Beruf
## `pity_threshold_masterwork - 1` Herstellungen ohne mindestens Meisterwerk hinter sich, ist das
## Ergebnis mindestens Meisterwerk (ein gewürfeltes Kunstwerk bleibt Kunstwerk). Ein Kunstwerk
## zieht außerdem seinen Effekt aus dem Pool.


## Die Chance jeder Stufe außer Normal (Normal ist der Rest): `lerp(chance_start, chance_max, t)`
## mit `t = clamp((Berufslevel - Rezept-Level) / levels_to_max, 0, 1)`.
static func get_chances(
	config: QualityConfig, skill_level: int, recipe_level: int
) -> Dictionary[ItemQuality.Tier, float]:
	var progress := clampf(float(skill_level - recipe_level) / config.levels_to_max, 0.0, 1.0)
	var chances: Dictionary[ItemQuality.Tier, float] = {}
	for tier: ItemQuality.Tier in _tiers_from_top():
		var tier_def := config.get_tier_def(tier)
		chances[tier] = lerpf(tier_def.chance_start, tier_def.chance_max, progress)
	return chances


## Die Stufe zu einem Zufallswert von 0 bis unter 1: Kunstwerk zuerst, dann abwärts; was übrig
## bleibt, ist Normal. Eine Grenze gehört zur niedrigeren Stufe.
static func pick_tier(
	chances: Dictionary[ItemQuality.Tier, float], random_value: float
) -> ItemQuality.Tier:
	var upper_bound := 0.0
	for tier: ItemQuality.Tier in _tiers_from_top():
		upper_bound += chances[tier]
		if random_value < upper_bound:
			return tier
	return ItemQuality.Tier.NORMAL


## Der Effekt zu einem Zufallswert von 0 bis unter 1, nach Gewicht, in der Reihenfolge des Pools.
static func draw_effect(pool: ArtworkEffectPool, random_value: float) -> String:
	var target_weight := random_value * pool.get_total_weight()
	var upper_bound := 0.0
	for entry in pool.entries:
		upper_bound += entry.weight
		if target_weight < upper_bound:
			return entry.effect.id
	return pool.entries[pool.entries.size() - 1].effect.id


## Der Zähler nach einer Herstellung: Meisterwerk oder Kunstwerk setzen ihn auf 0, alles andere
## zählt hoch. Ist das Mitleid aus, bleibt der Zähler, wie er ist.
static func next_pity_counter(
	config: QualityConfig, tier: ItemQuality.Tier, pity_counter: int
) -> int:
	if not config.pity_enabled:
		return pity_counter
	if tier >= ItemQuality.Tier.MASTERWORK:
		return 0
	return pity_counter + 1


## Würfelt die Qualität einer Herstellung (siehe Klassenkommentar). `pity_counter` ist der Stand des
## Berufs vor dieser Herstellung.
static func roll(
	config: QualityConfig,
	pool: ArtworkEffectPool,
	skill_level: int,
	recipe_level: int,
	pity_counter: int,
	rng: RandomNumberGenerator
) -> QualityRollResult:
	var rolled_tier := pick_tier(get_chances(config, skill_level, recipe_level), rng.randf())
	if _is_pity_due(config, pity_counter) and rolled_tier < ItemQuality.Tier.MASTERWORK:
		rolled_tier = ItemQuality.Tier.MASTERWORK
	var effect_id := ""
	if rolled_tier == ItemQuality.Tier.ARTWORK:
		effect_id = draw_effect(pool, rng.randf())
	return QualityRollResult.create(
		rolled_tier, effect_id, next_pity_counter(config, rolled_tier, pity_counter)
	)


## In wie vielen Herstellungen das Mitleid greift (1 = die nächste ist mindestens Meisterwerk).
## 0, wenn das Mitleid aus ist.
static func get_crafts_until_pity(config: QualityConfig, pity_counter: int) -> int:
	if not config.pity_enabled:
		return 0
	return maxi(config.pity_threshold_masterwork - pity_counter, 1)


## Ein bestimmtes Ergebnis statt eines Wurfs (Dev-Werkzeug "Nächste Qualität erzwingen"). Der Zähler
## wird wie bei einem echten Wurf fortgeschrieben. `effect_id` zählt nur bei einem Kunstwerk.
static func build_forced(
	config: QualityConfig, tier: ItemQuality.Tier, effect_id: String, pity_counter: int
) -> QualityRollResult:
	var forced_effect_id := effect_id if tier == ItemQuality.Tier.ARTWORK else ""
	return QualityRollResult.create(
		tier, forced_effect_id, next_pity_counter(config, tier, pity_counter)
	)


## Bekommt dieses Rezept einen Qualitätswurf? Nur Rezepte eines Berufs mit Qualität
## (`quality_enabled_skills`), deren Ergebnis Ausrüstung ohne Rahmen ist.
static func is_quality_recipe(recipe: RecipeDef, game_content: GameContent) -> bool:
	if not game_content.quality_config.quality_enabled_skills.has(recipe.get_skill_type()):
		return false
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	return output_item != null and output_item.frame == null


static func _is_pity_due(config: QualityConfig, pity_counter: int) -> bool:
	return config.pity_enabled and pity_counter + 1 >= config.pity_threshold_masterwork


static func _tiers_from_top() -> Array[ItemQuality.Tier]:
	return [
		ItemQuality.Tier.ARTWORK,
		ItemQuality.Tier.MASTERWORK,
		ItemQuality.Tier.FINE,
		ItemQuality.Tier.GOOD,
	]
