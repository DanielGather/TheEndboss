class_name ElementLook
extends Resource
## Wie ein Element im Kampf aussieht (PRD Elemente und Zustände 6.5), nur Optik, keine Spielwerte.
## Je Element eine (`ElementDef.look`). Etappe 7: der Zustand am Körper von Gegner und Boss (Shader
## `condition_look.gdshader`): Feuer lässt Flammen am Umriss aufsteigen und die Ränder glühen, Frost
## lässt Reif von den Rändern über den Körper kriechen und schließt ihn eingefroren in einen
## Eispanzer (am Boss: Eis mit Rissen, wenn er spröde ist), Blitz lässt Entladungen ruckartig über
## den Körper springen. Die Formen und Bewegungen unterscheiden sich, nicht nur die Farben.
## Geschoss, Einschlag und Höhepunkte kommen mit Etappe 7a dazu.

@export_group("Zustand am Körper")
## Grundfarbe des Zustands: Flammen (Brand), Reif und Eis (Frost), Entladung (Schock).
@export var condition_color: Color = Color.WHITE
## Hellste Farbe: Flammenkern, Eiskanten und Glanz, Blitzkern.
@export var condition_highlight_color: Color = Color.WHITE
## Deckkraft der Optik über dem Körper, über 0 bis 1. Beispiel: 0.85.
@export var condition_opacity: float = 0.85
## Größe des Musters in Welt-Einheiten (Flammenzungen, Eiskristalle, Blitzäste), größer als 0.
## Beispiel: 6.
@export var pattern_size: float = 6.0
## Tempo der Bewegung je Sekunde (Flackern und Aufsteigen, Glitzern, Zucken), mindestens 0.
## Beispiel: 1.5.
@export var motion_speed: float = 1.0
## Breite des Rands um den Körper in Welt-Einheiten (Flammensaum, Eispanzer, Entladungssaum),
## mindestens 0. Beispiel: 1.5.
@export var rim_width: float = 1.5

@export_group("Am Boss")
## Am Boss ist alles größer: Faktor auf `pattern_size` und `rim_width` (mindestens 1). Beispiel:
## 2.5.
@export var boss_pattern_factor: float = 2.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(condition_opacity) or condition_opacity <= 0.0 or condition_opacity > 1.0:
		problems.append(
			"condition_opacity muss über 0 und höchstens 1 sein (ist %s)." % condition_opacity
		)
	problems.append_array(ConfigChecks.find_positive_problems("pattern_size", pattern_size))
	if not is_finite(motion_speed) or motion_speed < 0.0:
		problems.append("motion_speed muss mindestens 0 sein (ist %s)." % motion_speed)
	if not is_finite(rim_width) or rim_width < 0.0:
		problems.append("rim_width muss mindestens 0 sein (ist %s)." % rim_width)
	if not is_finite(boss_pattern_factor) or boss_pattern_factor < 1.0:
		problems.append(
			"boss_pattern_factor muss mindestens 1 sein (ist %s)." % boss_pattern_factor
		)
	return problems
