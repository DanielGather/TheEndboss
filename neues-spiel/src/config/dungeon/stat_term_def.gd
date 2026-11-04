class_name StatTermDef
extends Resource
## Ein Begriff aus den Werten der Fähigkeiten (zum Beispiel "AOE-Radius"): Name, was er bedeutet,
## welche Fähigkeiten er betrifft und womit man ihn erhöht. Die Dungeon-Regeln zeigen ihn als
## Zeile mit einem "i", dessen Tooltip alles erklärt. Nur Text, keine Spielwerte.

## Der Begriff, wie er im Spiel heißt. Beispiel: "AOE-Radius".
@export var term: String = ""
## Was der Begriff bedeutet, in einem Satz.
@export_multiline var explanation: String = ""
## Welche Fähigkeiten davon betroffen sind. Beispiel: "Feuerwelle, Flammenmantel".
@export var affected_abilities: String = ""
## Womit man den Wert erhöht (Upgrades, Ausrüstung).
@export_multiline var boosted_by: String = ""
## Die Farbe des Punkts vor dem Begriff, damit man ihn wiedererkennt.
@export var color: Color = Color.WHITE


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name: String in ["term", "explanation", "affected_abilities", "boosted_by"]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems
