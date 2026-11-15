class_name MetaProgressionConfig
extends Resource
## Die Meta-Progression (Charakter-Level und Passivbaum, seit 15.11.2026; die Account-Meilensteine
## sind entfallen): hier nur das Verhalten bei den Reset-Knöpfen des Profils. Level-Tabelle und Baum
## stehen in der `PassiveTreeConfig`.

## Was die Reset-Knöpfe mit Level und Passivbaum machen.
@export var reset: MetaProgressionResetConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if reset == null:
		problems.append("reset fehlt.")
	return problems
