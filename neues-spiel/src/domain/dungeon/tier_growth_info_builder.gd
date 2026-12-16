class_name TierGrowthInfoBuilder
extends RefCounted
## Was eine Dungeon-Stufe gegenüber Stufe 1 schwerer macht (Wunsch von Daniel vom 21.11.2026), als
## Block im Überblick ab Stufe 2: die Faktoren der Gegnerwerte zu Beginn eines Laufs, das Wachstum
## des Lebens je Minute, die Credits des Spielleiters, die Elite-Chance mit den Affixen und der
## Zuschlag auf die Drop-Chancen. Die Werte jedes Gegners stehen im Reiter „Gegner“. Alles aus den
## Configs (Regel 12), reine Funktion (Regel 5).


## Der Block; auf Stufe 1 keiner.
static func build(
	content: DungeonContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	if tier <= 1:
		return []
	var resolved := content.create_resolver().resolve(dungeon, null, tier)
	var multipliers := EnemyStatMultipliers.compute(resolved.scaling, tier, 0.0)
	var section := InfoSection.create(
		texts.tier_growth_heading_format.format({"tier": str(tier)}), InfoSection.Category.OVERVIEW
	)
	section.add(_line(texts.tier_growth_hp_format, {"factor": format_amount(multipliers.hp)}))
	var hp_per_minute := resolved.scaling.hp.get_minute_multiplier(1.0) - 1.0
	if hp_per_minute > 0.0:
		var percent := format_amount(hp_per_minute * 100.0)
		section.add(_line(texts.tier_growth_hp_minute_format, {"percent": percent}))
	section.add(
		_line(texts.tier_growth_damage_format, {"factor": format_amount(multipliers.damage)})
	)
	var speeds := {
		"move": format_amount(multipliers.move_speed),
		"attack": format_amount(multipliers.attack_speed),
		"projectile": format_amount(multipliers.projectile_speed),
	}
	section.add(_line(texts.tier_growth_speed_format, speeds))
	if dungeon.uses_director():
		var credits := resolved.director.credits_per_tier.evaluate(tier - 1)
		section.add(_line(texts.tier_growth_credits_format, {"factor": format_amount(credits)}))
	var elite_chance := EliteRoll.get_chance(resolved.elite, tier, 0.0)
	if elite_chance > 0.0:
		var base_chance := EliteRoll.get_chance(resolved.elite, 1, 0.0)
		var chances := {
			"percent": format_amount(elite_chance * 100.0),
			"base": format_amount(base_chance * 100.0),
		}
		section.add(_line(texts.tier_growth_elite_format, chances))
		var affix_count := DungeonInfoBuilder.describe_affix_count(resolved.elite, tier, texts)
		if not affix_count.is_empty():
			section.add(InfoLine.create(affix_count))
	if DropChanceBoost.for_tier(dungeon, tier).is_active():
		section.add(
			InfoLine.create(texts.describe_drop_boost(texts.tier_growth_drops_format, dungeon))
		)
	return [section] as Array[InfoSection]


## Eine Zahl für die Box: unter 1.000 mit höchstens zwei Nachkommastellen, darüber ganz mit
## Tausenderpunkten (die Leben hoher Stufen).
static func format_amount(value: float) -> String:
	if absf(value) < 1000.0:
		return UpgradeStrengthTexts.format_number(value)
	return GermanNumberFormat.format_whole_number(roundf(value))


## Ein Wert dieser Stufe, dahinter der Faktor gegenüber Stufe 1 (`base_value`), wenn er sich
## geändert hat.
static func with_factor(value: float, base_value: float, texts: DungeonInfoUiConfig) -> String:
	var value_text := format_amount(value)
	if base_value <= 0.0 or is_equal_approx(value, base_value):
		return value_text
	return texts.enemy_tier_factor_format.format(
		{"value": value_text, "factor": format_amount(value / base_value)}
	)


static func _line(format: String, values: Dictionary) -> InfoLine:
	return InfoLine.create(format.format(values))
