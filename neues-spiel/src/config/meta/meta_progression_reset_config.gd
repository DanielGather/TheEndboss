class_name MetaProgressionResetConfig
extends Resource
## Was mit dem Meilenstein-Fortschritt (Gesamt-Kills und verteilte Punkte) bei den beiden
## Reset-Knöpfen im Profil passiert (PRD Account-Meilensteine 5). Das Verhalten ist noch nicht
## entschieden; ändert es sich, reicht diese Config (`MetaProgressionReset` liest sie).

## Bleibt der Fortschritt bei „Neustart (Statistiken behalten)“ erhalten?
@export var milestones_survive_soft_reset: bool = true
## Bleibt der Fortschritt bei „Fortschritt zurücksetzen“ erhalten?
@export var milestones_survive_hard_reset: bool = true


## Prüft sich selbst (Regel 8). Zwei Schalter, beide Werte sind gültig.
func validate() -> Array[String]:
	return [] as Array[String]
