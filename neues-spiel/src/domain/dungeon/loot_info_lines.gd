class_name LootInfoLines
extends RefCounted
## Zeilen für Einträge einer Beute-Tabelle im Regeln-Fenster (Schatz-Goblin, Truhen): Item-Name mit
## Symbol, Menge („3 Stück“, „3–6 Stück“) und Chance. Texte aus der `DungeonInfoUiConfig`.


## Die Menge eines Eintrags („10 Stück“ oder „10–20 Stück“).
static func describe_quantity(entry: LootEntryDef, texts: DungeonInfoUiConfig) -> String:
	if entry.quantity_max == entry.quantity_min:
		return texts.quantity_single_format.format({"count": str(entry.quantity_min)})
	return texts.quantity_range_format.format(
		{"min": str(entry.quantity_min), "max": str(entry.quantity_max)}
	)


## Eine Zeile mit Symbol nach `line_format`; Platzhalter `{item}`, `{quantity}`, `{percent}` und
## `{tier}` (leer, `elite_bonus_tier_format`, wenn der Eintrag erst ab einer Stufe gilt, oder
## `loot_tier_band_format`, wenn er nur bis zu einer Stufe gilt).
static func create_line(
	entry: LootEntryDef, line_format: String, game_content: GameContent, texts: DungeonInfoUiConfig
) -> InfoLine:
	var item := game_content.get_item(entry.item_id)
	var tier_text := ""
	if entry.max_tier > 0:
		tier_text = texts.loot_tier_band_format.format(
			{"min": str(entry.min_tier), "max": str(entry.max_tier)}
		)
	elif entry.min_tier > 1:
		tier_text = texts.elite_bonus_tier_format.format({"tier": str(entry.min_tier)})
	var values := {
		"item": game_content.get_display_name(entry.item_id),
		"quantity": describe_quantity(entry, texts),
		"percent": UpgradeStrengthTexts.format_number(entry.drop_chance_percent),
		"tier": tier_text,
	}
	var line := InfoLine.create(line_format.format(values))
	if item != null:
		line.with_icon(item.icon_ref)
	return line
