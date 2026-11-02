class_name AbilityTraits
extends Resource
## Die Eigenschaften einer Fähigkeit für das Upgrade-System (PRD Fähigkeiten-Upgrades 4.1): ihre
## Tags, wie stark ihre Treffer Lebensraub auslösen und ob Mehrfachschuss ihr Zusatzprojektile gibt.
## Jede Fähigkeits-Config trägt eine davon (`traits`), damit die Werte an einer Stelle erklärt sind.

@export_group("Tags")
## Tags dieser Fähigkeit. Upgrades mit `required_tags` greifen, wenn mindestens ein Tag passt.
@export_flags("Projektil:1", "Fläche:2", "Feuer:4", "Aura:8", "Bewegung:16") var tags: int = 0

@export_group("Lebensraub")
## Wie stark Treffer dieser Fähigkeit Lebensraub auslösen, von 0 bis 1. Beispiel: 1 = voll,
## 0,1 = 10 %, 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 1.0

@export_group("Projektile")
## Bekommt die Fähigkeit durch "Mehrfachschuss" Zusatzprojektile? Nur der Feuerball (sonst gäbe es
## eine Kettenreaktion an Projektilen).
@export var can_receive_extra_projectiles: bool = false


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return ConfigChecks.find_range_problems(
		"lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0
	)
