class_name RelicBehaviorEffect
extends RelicEffect
## Ein Relikt-Effekt, der dem Lauf ein Verhalten hinzufügt (PRD_Sockel_Praegen 4.3, wie
## `BehaviorEffect` bei den Upgrades). Das Grundgerüst; benutzt wird es erst im Katalog-PRD.

## Die Szene des Verhaltens, die der Lauf erzeugt.
@export var behavior_scene: PackedScene
## Die Werte des Verhaltens.
@export var params: Resource


func validate_for(relic: RelicDef) -> Array[String]:
	var problems := super.validate_for(relic)
	if behavior_scene == null:
		problems.append("behavior_scene fehlt.")
	return problems
