class_name GearResultList
extends VBoxContainer
## Die gefundene Ausrüstung im Ergebnis-Bildschirm (PRD Item-Affixe 7): je Stück eine Zeile in der
## Farbe seiner Qualität, mit den Tiers von Grundwert und Affixen und den Sockeln. Ein Stab hat
## keine gewürfelten Werte und steht nur mit Namen und Qualität da. Texte in `DungeonUiConfig`.


func show_gear(gear: Array[GearDrop], game_content: GameContent, texts: DungeonUiConfig) -> void:
	for line in get_children():
		remove_child(line)
		line.queue_free()
	for drop in gear:
		var label := Label.new()
		label.text = _describe(drop, game_content, texts)
		var quality := game_content.quality_config.get_tier_def(drop.quality)
		if quality != null:
			label.add_theme_color_override(&"font_color", quality.color)
		add_child(label)


## Die Zeilen, die gerade zu sehen sind.
func get_texts() -> Array[String]:
	var texts: Array[String] = []
	for line in get_children():
		texts.append((line as Label).text)
	return texts


static func _describe(drop: GearDrop, game_content: GameContent, texts: DungeonUiConfig) -> String:
	var item := game_content.get_item(drop.item_id)
	var shown_name := item.display_name if item != null else drop.item_id
	var quality := game_content.quality_config.get_tier_def(drop.quality)
	if drop.quality != ItemQuality.Tier.NORMAL and quality != null:
		shown_name = game_content.quality_config.name_with_quality_format.format(
			{"item": shown_name, "quality": quality.display_name}
		)
	if drop.affixes == null:
		return shown_name
	var tiers := PackedStringArray()
	for rolled in drop.affixes.get_all():
		if rolled.tier != RolledAffix.NO_TIER:
			tiers.append(texts.result_gear_tier_format.format({"tier": str(rolled.tier)}))
	var sockets := ""
	if drop.affixes.socket_count > 0:
		sockets = texts.result_gear_socket_format.format({"count": str(drop.affixes.socket_count)})
	return (
		texts
		. result_gear_format
		. format(
			{
				"name": shown_name,
				"tiers": texts.result_gear_tier_separator.join(tiers),
				"sockets": sockets,
			}
		)
	)
