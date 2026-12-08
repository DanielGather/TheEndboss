class_name AbilityTraits
extends Resource
## Die Eigenschaften einer Fähigkeit für das Upgrade-System (PRD Fähigkeiten-Upgrades 4.1): ihre
## Tags, wie stark ihre Treffer Lebensraub auslösen und ob Mehrfachschuss ihr Zusatzprojektile gibt.
## Jede Fähigkeits-Config trägt eine davon (`traits`), damit die Werte an einer Stelle erklärt sind.

@export_group("Tags")
## Tags dieser Fähigkeit. Upgrades mit `required_tags` greifen, wenn mindestens ein Tag passt.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var tags: int = 0

@export_group("Kennwerte")
## Welche Kennwerte die Fähigkeit hat (`AbilityStatKey`, PRD Karten, Builds und Entwicklungen 4.1):
## Karten, die einen Kennwert verlangen (`required_stat_keys`), erscheinen nur mit so einer
## Fähigkeit. Beispiel: Geschosse und Durchschlag beim Feuerball.
@export_flags(
	"Geschosse:1",
	"Durchschlag:2",
	"Sprünge:4",
	"Sprungweite:8",
	"Fläche:16",
	"Takt:32",
	"Dauer:64",
	"Begleiter:128",
	"Fallen:256",
	"Flugtempo:512",
	"Zustandsstärke:1024"
)
var stat_keys: int = 0

@export_group("Lebensraub")
## Wie stark Treffer dieser Fähigkeit Lebensraub auslösen, von 0 bis 1. Beispiel: 1 = voll,
## 0,1 = 10 %, 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 1.0

@export_group("Projektile")
## Bekommt die Fähigkeit durch "Mehrfachschuss" Zusatzprojektile? Nur der Feuerball (sonst gäbe es
## eine Kettenreaktion an Projektilen).
@export var can_receive_extra_projectiles: bool = false


## Das Element der Treffer dieser Fähigkeit, aus ihren Tags (PRD Elemente und Zustände 4.1).
func get_element() -> Element.Kind:
	return Element.from_tags(tags)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := ConfigChecks.find_range_problems(
		"lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0
	)
	if Element.count_tags(tags) > 1:
		problems.append("tags: höchstens ein Element (Feuer, Frost oder Blitz).")
	return problems
