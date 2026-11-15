class_name MetaProgressionResetConfig
extends Resource
## Was mit Charakter-Level (Gesamt-Kills) und Passivbaum bei den beiden Reset-Knöpfen im Profil
## passiert (früher die Account-Meilensteine). Den eigenen Knopf „Charakter-Level zurücksetzen“
## betrifft das nicht. Ändert sich das Verhalten, reicht diese Config (`MetaProgressionReset`).

## Bleiben Level und Baum bei „Neustart (Statistiken behalten)“ erhalten?
@export var level_survives_soft_reset: bool = true
## Bleiben Level und Baum bei „Fortschritt zurücksetzen“ erhalten?
@export var level_survives_hard_reset: bool = true


## Prüft sich selbst (Regel 8). Zwei Schalter, beide Werte sind gültig.
func validate() -> Array[String]:
	return [] as Array[String]
