class_name CardLabels
extends RefCounted
## Kartennamen je Element im Lauf (PRD Karten, Builds und Entwicklungen 4.4): Eine Karte mit
## `label_template` wird für die Anzeige zu einer Kopie mit dem Namen des Elements (Wirkung und
## Sub-Resources bleiben dieselben). Maßgeblich ist das Element des Start-Zaubers im Lauf
## (`RunBuild.get_start_element`). Die Karten der Formen (PRD 11) bekommen in einem anderen Element
## als Feuer Name, Beschreibung, Symbol und Kartenbild ihrer Variante (`FormElementVariantDef`);
## die ID bleibt.


## Die Karte mit dem Namen dieses Elements: ohne Vorlage sie selbst, sonst eine flache Kopie.
static func resolve(
	option: AbilityUpgradeOption, abilities: DungeonAbilitiesConfig, element: Element.Kind
) -> AbilityUpgradeOption:
	var variant := abilities.get_form_variant(element)
	var form_text := variant.find_text(option.id) if variant != null else null
	if option.label_template.is_empty() and form_text == null:
		return option
	var named := option.duplicate() as AbilityUpgradeOption
	named.label = abilities.get_card_label(option, element)
	if form_text == null:
		return named
	if not form_text.label.is_empty():
		named.label = form_text.label
	named.description = form_text.description
	if not form_text.icon.is_empty():
		named.icon = form_text.icon
	if form_text.card_background != null:
		named.card_background = form_text.card_background
	return named


## Alle Karten mit den Namen dieses Elements, in derselben Reihenfolge.
static func resolve_all(
	options: Array[AbilityUpgradeOption], abilities: DungeonAbilitiesConfig, element: Element.Kind
) -> Array[AbilityUpgradeOption]:
	var named: Array[AbilityUpgradeOption] = []
	for option in options:
		named.append(resolve(option, abilities, element))
	return named
