class_name ReferenceRuneDef
extends Resource
## Eine Unterstützungs-Rune im Stab einer Referenzfigur (PRD Stäbe/Runen/Passivbaum 9.3): welche
## Rune auf welcher Stufe. Die Reihenfolge in `ReferenceCharacterDef.support_runes` ist die der
## Runenplätze.

## Kennung der Rune (`SupportRuneDef.id`). Beispiel: &"pierce".
@export var rune_id: StringName = &""
## Ihre Stufe (ab 1). Beispiel: 3.
@export var level: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob es die Rune und die Stufe gibt, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if String(rune_id).is_empty():
		problems.append("rune_id fehlt.")
	if level < 1:
		problems.append("level muss mindestens 1 sein (ist %d)." % level)
	return problems
