class_name ConsumableCatalog
extends Resource
## Alle Verbrauchsgüter (PRD_Verbrauchsgueter_Verbannen 4.2 und 4.3) und ihre gemeinsamen Werte:
## Obergrenze im Bestand und die Texte rund um Einsetzen und Finden. Ob eine ID zugleich ein Item
## ist, prüft `GameContent`.

@export_group("Verbrauchsgüter")
## Die Verbrauchsgüter in der Reihenfolge der Anzeige.
@export var consumables: Array[ConsumableDef] = []

@export_group("Bestand")
## Höchstens so viele je Verbrauchsgut; darüber wird nichts mehr gutgeschrieben.
@export var max_stack: int = 99

@export_group("Texte")
## Überschrift des Bereichs auf dem Startbildschirm.
@export var preparation_heading: String = "Vorbereitung"
## Steht dort, wenn von keinem Verbrauchsgut etwas da ist.
@export var empty_text: String = "Verbrauchsgüter findest du in Truhen."
## Bestand und Auswahl; Platzhalter `{chosen}` (eingesetzt) und `{stock}` (vorhanden).
@export var stock_format: String = "{chosen} / {stock}"
## Hängt an der Überschrift der Vorbereitung, sobald etwas eingesetzt ist (auch eingeklappt
## sichtbar); Platzhalter `{count}` (Summe der eingesetzten).
@export var planned_summary_format: String = " · {count} eingesetzt"
## Einmal-Hinweis beim ersten gefundenen Verbrauchsgut (Ergebnisfenster).
@export var first_found_hint_text: String = (
	"Verbrauchsgut gefunden! Setze es vor dem nächsten Lauf" + " auf dem Startbildschirm ein."
)
## Hinweis, wenn der Bestand voll war; Platzhalter `{name}`.
@export var stock_full_format: String = "Lager voll: {name}"


## Das Verbrauchsgut mit dieser ID, oder `null`.
func get_consumable(consumable_id: String) -> ConsumableDef:
	for consumable in consumables:
		if consumable != null and consumable.id == consumable_id:
			return consumable
	return null


func has_consumable(consumable_id: String) -> bool:
	return get_consumable(consumable_id) != null


## Prüft sich selbst (Regel 8): jedes Verbrauchsgut, keine doppelte ID, die Texte.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for index in consumables.size():
		var consumable := consumables[index]
		if consumable == null:
			problems.append("consumables[%d] fehlt." % index)
			continue
		for problem in consumable.validate():
			problems.append("consumables[%d]: %s" % [index, problem])
		if seen.has(consumable.id):
			problems.append('consumables[%d]: ID "%s" ist doppelt.' % [index, consumable.id])
		seen[consumable.id] = true
	if max_stack < 1:
		problems.append("max_stack muss mindestens 1 sein (ist %d)." % max_stack)
	for text_name: String in ["preparation_heading", "empty_text", "first_found_hint_text"]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"stock_format", stock_format, PackedStringArray(["chosen", "stock"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"stock_full_format", stock_full_format, PackedStringArray(["name"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"planned_summary_format", planned_summary_format, PackedStringArray(["count"])
		)
	)
	return problems
