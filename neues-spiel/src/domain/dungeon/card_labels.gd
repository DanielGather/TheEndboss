class_name CardLabels
extends RefCounted
## Kartennamen je Element im Lauf (PRD Karten, Builds und Entwicklungen 4.4): Eine Karte mit
## `label_template` wird für die Anzeige zu einer Kopie mit dem Namen des Elements (Wirkung und
## Sub-Resources bleiben dieselben). Maßgeblich ist das Element des Start-Zaubers im Lauf
## (`RunBuild.get_start_element`).


## Die Karte mit dem Namen dieses Elements: ohne Vorlage sie selbst, sonst eine flache Kopie.
static func resolve(
	option: AbilityUpgradeOption, abilities: DungeonAbilitiesConfig, element: Element.Kind
) -> AbilityUpgradeOption:
	if option.label_template.is_empty():
		return option
	var named := option.duplicate() as AbilityUpgradeOption
	named.label = abilities.get_card_label(option, element)
	return named


## Alle Karten mit den Namen dieses Elements, in derselben Reihenfolge.
static func resolve_all(
	options: Array[AbilityUpgradeOption], abilities: DungeonAbilitiesConfig, element: Element.Kind
) -> Array[AbilityUpgradeOption]:
	var named: Array[AbilityUpgradeOption] = []
	for option in options:
		named.append(resolve(option, abilities, element))
	return named
