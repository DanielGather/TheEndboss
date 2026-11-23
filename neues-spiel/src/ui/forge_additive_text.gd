class_name ForgeAdditiveText
extends RefCounted
## Die Texte zur Wirkung eines Schmiede-Zusatzes (PRD Inventar 5.3): Wie ändern sich die Chancen
## jeder Stufe gegenüber dem Schmieden ohne Zusatz ("Gut: 20 % → 35 % (+15 %)"). Die Zahlen kommen
## aus der `ForgeConfig` (`ForgeCraft.get_full_chances`), die Vorlagen stehen in der
## `ForgeUiConfig`; hier werden beide zusammengesetzt. Der Infokasten des Items und das
## Schmiede-Fenster zeigen dieselben Zeilen.

## Die Stufen in der Reihenfolge der Anzeige.
const _TIERS: Array[ItemQuality.Tier] = [
	ItemQuality.Tier.NORMAL,
	ItemQuality.Tier.GOOD,
	ItemQuality.Tier.FINE,
	ItemQuality.Tier.MASTERWORK,
	ItemQuality.Tier.ARTWORK,
]


## Eine Zeile je Stufe, deren Chance sich durch den Zusatz ändert, bei einer Essenz dazu Veredelung
## und Extra-Sockel (`EssenceEffectText`). Leer, wenn die Config den Zusatz nicht kennt, es der
## Eintrag "kein Zusatz" ist oder sich nichts ändert.
static func build_lines(
	game_content: GameContent, ui_config: ForgeUiConfig, additive_item_id: String
) -> Array[String]:
	var lines: Array[String] = []
	var forge_config := game_content.forge_config
	if additive_item_id.is_empty() or forge_config == null:
		return lines
	if not ForgeCraft.is_additive(game_content, additive_item_id):
		return lines
	var base_chances := ForgeCraft.get_full_chances(forge_config, "")
	var chances := ForgeCraft.get_full_chances(
		forge_config, additive_item_id, game_content.essence_config
	)
	for tier in _TIERS:
		var change: float = chances[tier] - base_chances[tier]
		if absf(change) < 0.0000001:
			continue
		(
			lines
			. append(
				(
					ui_config
					. additive_change_format
					. format(
						{
							"quality": game_content.quality_config.get_tier_def(tier).display_name,
							"from": format_percent(base_chances[tier]),
							"to": format_percent(chances[tier]),
							"delta": format_percent(change, true),
						}
					)
				)
			)
		)
	var essence_config := game_content.essence_config
	if essence_config != null:
		lines.append_array(
			EssenceEffectText.build_lines(
				essence_config.get_essence(additive_item_id), essence_config
			)
		)
	return lines


## Eine Chance als Prozent im deutschen Format ("4,5 %"); mit `with_sign` auch "+15 %" und "−30 %".
static func format_percent(chance: float, with_sign: bool = false) -> String:
	var number := String.num(absf(chance) * 100.0, 1).trim_suffix(".0").replace(".", ",")
	var sign_text := ""
	if with_sign:
		sign_text = "+" if chance >= 0.0 else "−"
	return "%s%s %%" % [sign_text, number]
