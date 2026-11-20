class_name ConsumableDef
extends Resource
## Ein Verbrauchsgut (PRD_Verbrauchsgueter_Verbannen 4.2): Es liegt als Zähler im Spielstand (nicht
## im Raster), wird auf dem Startbildschirm eingesetzt und verändert den Lauf nur über
## `RunModifiers`. Genau eine Wirkung ist größer als 0.

## Platzhalter-Zeichnung, solange es kein Bild gibt (PRD 10).
enum PlaceholderShape { DICE, SEAL, SPARK }

@export_group("Anzeige")
## Eindeutige ID (z. B. "wuerfelmarke"); darf nicht zugleich ein Item sein. Nie nachträglich ändern.
@export var id: String = ""
## Name in Auswahl, Truhe und Beuteliste.
@export var display_name: String = ""
## Beschreibung; Platzhalter `{wert}` (die Wirkung eines Stücks).
@export_multiline var description: String = ""
## Bild; leer = gezeichneter Platzhalter (`placeholder_shape` in `placeholder_color`).
@export var icon: Texture2D
## Form des Platzhalters.
@export var placeholder_shape: PlaceholderShape = PlaceholderShape.DICE
## Farbe des Platzhalters.
@export var placeholder_color: Color = Color(0.9, 0.85, 0.7)

@export_group("Einsatz")
## Wie viele davon höchstens in einem Lauf eingesetzt werden dürfen.
@export var max_per_run: int = 3

@export_group("Wirkung je Stück")
## Zusätzliche Rerolls im Level-up.
@export var extra_rerolls: int = 0
## Zusätzliche Verbannungen im Level-up.
@export var extra_banishes: int = 0
## Level-ups direkt zu Laufbeginn.
@export var start_level_ups: int = 0


## Die Wirkung eines Stücks (der eine Wert über 0).
func get_effect_value() -> int:
	return maxi(extra_rerolls, maxi(extra_banishes, start_level_ups))


## Die Beschreibung mit der Wirkung eines Stücks.
func describe() -> String:
	return description.format({"wert": str(get_effect_value())})


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.strip_edges().is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if max_per_run < 1:
		problems.append("max_per_run muss mindestens 1 sein (ist %d)." % max_per_run)
	var effect_count := 0
	for effect_name: String in ["extra_rerolls", "extra_banishes", "start_level_ups"]:
		var value := int(get(effect_name))
		if value < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [effect_name, value])
		elif value > 0:
			effect_count += 1
	if effect_count != 1:
		problems.append("Genau eine Wirkung muss größer als 0 sein (sind %d)." % effect_count)
	return problems
