class_name RelicRollDef
extends Resource
## Ein gewürfelter Wert eines Relikts (PRD_Sockel_Praegen 4.1 und 4.2). Die Instanz speichert nur
## den normierten Wurf `t` (0 bis 1); der Wert ergibt sich immer neu aus diesem Bereich. Ändert
## sich der Bereich, passen sich alle Relikte ohne Migration an.

## Name des Werts (Tooltip, Regeln-Fenster), z. B. "Schaden".
@export var label: String = ""
## Kleinster Wert (bei `t` = 0, oder bei `higher_is_better` aus bei `t` = 1).
@export var min_value: float = 0.10
## Größter Wert.
@export var max_value: float = 0.20
## Rundung (0,01 = ganze Prozent bei Anteilen, 1 = ganze Zahlen).
@export var step: float = 0.01
## Aus, wenn ein kleinerer Wert besser ist (dann ist `t` = 1 der kleinste Wert).
@export var higher_is_better: bool = true
## An: als Prozent anzeigen (0,17 → „17 %“), aus: als Zahl.
@export var shown_as_percent: bool = true
## Hängt an eine Zahl (nicht an Prozente), z. B. " s" oder "×" davor über `prefix`.
@export var unit_suffix: String = ""
## Steht vor einer Zahl (nicht vor Prozenten), z. B. "×".
@export var prefix: String = ""


## Der Wert zu einem Wurf `t` (0 bis 1, `t` = 1 ist immer der beste).
func value_for(t: float) -> float:
	var position := clampf(t, 0.0, 1.0)
	if not higher_is_better:
		position = 1.0 - position
	return snappedf(lerpf(min_value, max_value, position), step)


## Ein Wert zum Anzeigen („17 %“ oder „3“).
func format_value(value: float) -> String:
	if shown_as_percent:
		return "%s %%" % UpgradeStrengthTexts.format_number(roundf(value * 1000.0) / 10.0)
	return prefix + UpgradeStrengthTexts.format_number(value) + unit_suffix


## Ein Wert kurz für den Stein im Raster („17%“, „×1,7“, „2,5 s“).
func format_compact(value: float) -> String:
	return format_value(value).replace(" %", "%")


## Der Bereich zum Anzeigen („10–20 %“), vom schlechtesten zum besten Wert (bei
## `higher_is_better` aus also „25–15 %“).
func format_range() -> String:
	var worst := min_value if higher_is_better else max_value
	var best := max_value if higher_is_better else min_value
	if shown_as_percent:
		return "%s–%s %%" % [_percent_number(worst), _percent_number(best)]
	return (
		prefix
		+ UpgradeStrengthTexts.format_number(worst)
		+ "–"
		+ UpgradeStrengthTexts.format_number(best)
		+ unit_suffix
	)


func _percent_number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(value * 1000.0) / 10.0)


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if label.strip_edges().is_empty():
		problems.append("label fehlt.")
	if max_value < min_value:
		problems.append(
			"max_value muss mindestens min_value sein (%s < %s)." % [max_value, min_value]
		)
	problems.append_array(ConfigChecks.find_positive_problems("step", step))
	return problems
