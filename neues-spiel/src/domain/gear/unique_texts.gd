class_name UniqueTexts
extends RefCounted
## Texte rund um die Unikate, die andere Fenster zeigen (PRD Boss-Ressourcen und Unikate 5.2). Rein.


## Die Zeile im Infokasten einer Rune mit „Alles auf Krit“ (`CritOnlyEffect`), deren Krit-Regel ein
## getragenes Unikat mit „nie Krit“ (`TaggedNoCritEffect`) für Zauber mit bestimmten Tags
## aussticht, z. B. „Wirkt nicht bei Zaubern mit Projektil, solange du Splitterhandschuhe trägst.“
## Leer, wenn die Rune keine Krit-Regel hat oder kein solches Unikat getragen wird.
static func describe_rune_crit_block(
	rune: SupportRuneDef,
	worn_uniques: Array[GridEquipmentItemDef],
	unique_config: UniqueConfig,
	rune_ui: RuneUiConfig
) -> String:
	if rune == null or unique_config == null or not _claims_crit_only(rune):
		return ""
	for equipment in worn_uniques:
		for effect in equipment.unique.effects:
			var no_crit := effect as TaggedNoCritEffect
			if no_crit == null:
				continue
			return unique_config.rune_crit_blocked_format.format(
				{
					"tags": rune_ui.describe_tags(no_crit.affected_tags),
					"name": equipment.display_name
				}
			)
	return ""


static func _claims_crit_only(rune: SupportRuneDef) -> bool:
	for effect in rune.effects_by_level:
		if effect is CritOnlyEffect:
			return true
	return false
