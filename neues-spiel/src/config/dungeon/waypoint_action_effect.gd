class_name WaypointActionEffect
extends AbilityUpgradeEffect
## Der Effekt eines Pakts, der nur über seinen Folgeschritt wirkt (Opfer, Erzwungene
## Verschmelzung, Krönung; PRD Karten, Builds und Entwicklungen 10.4): Er gibt keine Werte, er
## beschreibt nur, was nach der Wahl geschieht (`DungeonWaypoints`).

@export_group("Text")
## Die Stärke-Zeile der Karte. Beispiel: „Eine Karte aufgeben, eine andere wird legendär“.
@export var strength_text: String = ""


func accumulate_into(_tally: AbilityEffectTally) -> void:
	pass


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return strength_text


func validate() -> Array[String]:
	if strength_text.strip_edges().is_empty():
		return ["strength_text fehlt."] as Array[String]
	return [] as Array[String]
