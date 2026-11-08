class_name QualityRecipeLine
extends RefCounted
## Die Kurzzeile unter dem Herstellen-Knopf (PRD Crafting-Qualität 7.2): die Chancen der
## gewählten Rezept-Stufen und, wenn das Mitleid an ist, in wie vielen Herstellungen ein Meisterwerk
## garantiert ist. Zum Beispiel "Meisterwerk 4 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 12".
## Die Zahlen kommen aus `QualityRoll`, die Texte aus der `QualityConfig`.


## Die Zeile für dieses Rezept. `pity_counter` ist der Stand des Berufs.
static func build(
	config: QualityConfig, skill_level: int, recipe_level: int, pity_counter: int
) -> String:
	var chances := QualityRoll.get_chances(config, skill_level, recipe_level)
	var parts: Array[String] = []
	for tier in config.recipe_line_tiers:
		var chance_values := {
			"quality": config.get_tier_def(tier).display_name,
			"chance": format_chance(chances[tier]),
		}
		parts.append(config.recipe_line_chance_format.format(chance_values))
	if config.pity_enabled:
		var pity_values := {
			"quality": config.get_tier_def(ItemQuality.Tier.MASTERWORK).display_name,
			"count": str(QualityRoll.get_crafts_until_pity(config, pity_counter)),
		}
		parts.append(config.recipe_line_pity_format.format(pity_values))
	return config.recipe_line_separator.join(parts)


## Eine Chance (0.04) als Prozentzahl im deutschen Format: "4 %", "0,1 %".
static func format_chance(chance: float) -> String:
	return "%s %%" % UpgradeStrengthTexts.format_number(chance * 100.0)
