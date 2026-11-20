class_name ConsumableInfoBuilder
extends RefCounted
## Die Verbrauchsgüter und das Verbannen im Regeln-Fenster des Dungeons (Regel 12,
## PRD_Verbrauchsgueter_Verbannen), auf der Seite „Upgrades“: woher sie kommen und wo man sie
## einsetzt, je Verbrauchsgut seine Wirkung und die Grenze je Lauf, dazu die Regel des Verbannens.
## Texte aus der `DungeonInfoUiConfig` und dem `ConsumableCatalog`.


static func build(game_content: GameContent, texts: DungeonInfoUiConfig) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := game_content.consumables
	if catalog == null or catalog.consumables.is_empty():
		return sections
	var section := InfoSection.create(texts.consumables_heading, InfoSection.Category.UPGRADES)
	section.add(InfoLine.create(texts.consumables_intro_text))
	for consumable in catalog.consumables:
		(
			section
			. add(
				(
					InfoLine
					. create(
						(
							texts
							. consumable_line_format
							. format(
								{
									"name": consumable.display_name,
									"effect": consumable.describe(),
									"max": str(consumable.max_per_run),
								}
							)
						)
					)
				)
			)
		)
	section.add(InfoLine.create(texts.banish_rule_text))
	sections.append(section)
	return sections
