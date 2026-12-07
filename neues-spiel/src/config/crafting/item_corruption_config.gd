class_name ItemCorruptionConfig
extends Resource
## Verderben von Ausrüstung in der Schmiede (PRD Item-Umschmieden 6): Schwarzglut verdirbt ein
## Rüstungs- oder Schmuckstück einmal, mit genau einem von fünf Ausgängen. Das Stück geht nie
## verloren. Die Gewichte stehen offen in der Werkbank (Annahme A3). Eine Instanz an
## `ReforgeConfig.corruption`.

@export_group("Kosten")
## Item-ID der Währung des Verderbens (PRD 6.1: Schwarzglut). Muss ein Material sein (prüft
## `ReforgeContentCheck`).
@export var currency_item_id: String = "black_ember"
## So viel davon kostet ein Verderben, immer gleich (Annahme A5; mindestens 1). Beispiel: 1.
@export var currency_cost: int = 1

@export_group("Ausgänge")
## Gewicht „Dritter Affix“: Ein weiterer Affix aus dem Pool kommt dazu (mindestens 0). Beispiel: 25.
@export var third_affix_weight: int = 25
## Gewicht „Überladen“: Jeder Platz steigt um ein Tier, auch über die Herkunfts-Grenze; ein Platz
## auf T1 bekommt den besten Wurf (mindestens 0). Beispiel: 20.
@export var overload_weight: int = 20
## Gewicht „Umbruch“: Einer der Affixe wird neu gewürfelt, auf seinem bisherigen Tier
## (mindestens 0). Beispiel: 15.
@export var upheaval_weight: int = 15
## Gewicht „Nichts“: Das Stück ist nur verderbt (mindestens 0). Beispiel: 30.
@export var nothing_weight: int = 30
## Gewicht „Zerfall“: Einer der Affixe verschwindet, das Stück hat danach einen weniger
## (mindestens 0). Beispiel: 10.
@export var decay_weight: int = 10

@export_group("Dritter Affix")
## So viele Tiers breit ist das Fenster des dritten Affixes, vom besten Tier der Herkunft abwärts
## (1 bis 3). Mit 2: Krypta T5–T4, Warlock T4–T3, Friedhof und Deathknight T2–T1 (PRD 6.2). Das
## bessere Tier fällt mit `ReforgeConfig.better_tier_weight_factor` seltener.
@export var third_affix_window_width: int = 2

@export_group("Texte")
## Name des Ausgangs „Dritter Affix“ (Werkbank, Regeln-Fenster).
@export var third_affix_name: String = "Dritter Affix"
## Was „Dritter Affix“ tut, ein Satz.
@export var third_affix_description: String = (
	"Ein weiterer Affix aus dem Pool kommt dazu, " + "aus dem besten Fenster der Herkunft."
)
## Name des Ausgangs „Überladen“.
@export var overload_name: String = "Überladen"
## Was „Überladen“ tut, ein Satz.
@export var overload_description: String = (
	"Jeder Platz steigt um ein Tier, auch über die Herkunfts-Grenze; "
	+ "T1 bekommt den besten Wurf."
)
## Name des Ausgangs „Umbruch“.
@export var upheaval_name: String = "Umbruch"
## Was „Umbruch“ tut, ein Satz.
@export var upheaval_description: String = "Einer der Affixe wird neu gewürfelt, sein Tier bleibt."
## Name des Ausgangs „Nichts“.
@export var nothing_name: String = "Nichts"
## Was „Nichts“ tut, ein Satz.
@export var nothing_description: String = "Das Stück ist nur verderbt."
## Name des Ausgangs „Zerfall“.
@export var decay_name: String = "Zerfall"
## Was „Zerfall“ tut, ein Satz.
@export var decay_description: String = (
	"Einer der Affixe verschwindet; das Stück hat danach" + " einen Affix weniger."
)

@export_group("Anzeige")
## Zeile eines verderbten Stücks im Infokasten und in der Werkbank (Etappe 6).
@export var corrupted_note: String = "Verderbt – Affixe und Qualität stehen fest"
## Textfarbe dieser Zeile: ein helles Karmesin, mindestens 4,5 : 1 zum dunklen Hintergrund
## (Regel 14). Die Marke im Raster nimmt die Farben der verderbten Runen.
@export var corrupted_text_color: Color = Color(1.0, 0.47, 0.52)


## Das Gewicht dieses Ausgangs.
func get_weight(result: ItemCorruption.Result) -> int:
	return int(get(_field_prefix(result) + "_weight"))


## Die Chance dieses Ausgangs (0 bis 1); 0, wenn kein Gewicht über 0 liegt.
func get_chance(result: ItemCorruption.Result) -> float:
	var total := 0
	for any_result: ItemCorruption.Result in ItemCorruption.Result.values():
		total += maxi(get_weight(any_result), 0)
	return float(maxi(get_weight(result), 0)) / total if total > 0 else 0.0


func get_outcome_name(result: ItemCorruption.Result) -> String:
	return String(get(_field_prefix(result) + "_name"))


func get_outcome_description(result: ItemCorruption.Result) -> String:
	return String(get(_field_prefix(result) + "_description"))


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Währung ein Material ist, prüft
## `ReforgeContentCheck`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if currency_item_id.strip_edges().is_empty():
		problems.append("currency_item_id darf nicht leer sein.")
	if currency_cost < 1:
		problems.append("currency_cost muss mindestens 1 sein (ist %d)." % currency_cost)
	var weight_sum := 0
	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		var weight := get_weight(result)
		weight_sum += maxi(weight, 0)
		if weight < 0:
			problems.append(
				"%s_weight darf nicht negativ sein (ist %d)." % [_field_prefix(result), weight]
			)
		for text_field: String in ["_name", "_description"]:
			if String(get(_field_prefix(result) + text_field)).strip_edges().is_empty():
				problems.append("%s%s darf nicht leer sein." % [_field_prefix(result), text_field])
	if corrupted_note.strip_edges().is_empty():
		problems.append("corrupted_note darf nicht leer sein.")
	if weight_sum <= 0:
		problems.append("Mindestens ein Ausgang braucht ein Gewicht über 0.")
	if third_affix_window_width < 1 or third_affix_window_width > GearTierWindowDef.MAX_WIDTH:
		problems.append(
			(
				"third_affix_window_width muss zwischen 1 und %d liegen (ist %d)."
				% [GearTierWindowDef.MAX_WIDTH, third_affix_window_width]
			)
		)
	return problems


## Der Anfang der Feldnamen eines Ausgangs („third_affix“ für `third_affix_weight` usw.).
static func _field_prefix(result: ItemCorruption.Result) -> String:
	match result:
		ItemCorruption.Result.THIRD_AFFIX:
			return "third_affix"
		ItemCorruption.Result.OVERLOAD:
			return "overload"
		ItemCorruption.Result.UPHEAVAL:
			return "upheaval"
		ItemCorruption.Result.DECAY:
			return "decay"
	return "nothing"
