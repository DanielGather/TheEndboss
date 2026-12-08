class_name ElementShiftEffect
extends AbilityUpgradeEffect
## Eine Wandelkarte (PRD Karten, Builds und Entwicklungen 8.3, episch, höchstens eine je Lauf): Für
## den Rest des Laufs wird ein Teil des Schadens des Start-Zaubers zum anderen Element. Seine
## Treffer legen beide Zustände, den zweiten schwächer. Das zweite Element zählt für die
## Kartenauswahl (der Start-Zauber hat danach beide Element-Tags); das Element des Start-Zaubers
## (Kartennamen, Element-Platz, Formen) bleibt das erste.

## Das Element des Start-Zaubers, für das die Karte gilt (Glühender Draht: Feuer).
@export var from_element: Element.Kind = Element.Kind.FIRE
## Das zweite Element (Glühender Draht: Blitz).
@export var to_element: Element.Kind = Element.Kind.LIGHTNING
## So viel Prozent des Schadens zählen gegen die Resistenz des zweiten Elements, über 0 bis 100.
## Beispiel: 40.
@export var share_percent: float = 40.0
## Stärke des zweiten Zustands in Prozent der vollen Stärke, über 0 bis 100. Beispiel: 40.
@export var status_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var rules := tally.card_element_rules
	rules.shift_from_element = from_element
	rules.shift_to_element = to_element
	rules.shift_share = share_percent / 100.0
	rules.shift_status_share = status_percent / 100.0


## Nur für einen Start-Zauber dieses Elements, und nur, solange keine Wandelkarte gewählt ist.
func get_required_start_element() -> Element.Kind:
	return from_element


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_element_shift(self, texts.element_names)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST


func validate() -> Array[String]:
	var problems: Array[String] = []
	if from_element == to_element or Element.Kind.NONE in [from_element, to_element]:
		problems.append("from_element und to_element müssen zwei verschiedene Elemente sein.")
	for percent: float in [share_percent, status_percent]:
		problems.append_array(_find_percent_problems(percent))
	return problems
