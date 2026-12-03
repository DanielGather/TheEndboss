class_name EnemyConditions
extends RefCounted
## Die Zustände eines Gegners aus den Elementen (PRD Elemente und Zustände 6.1): bisher der Brand
## (Feuer). `DungeonEnemy` hält sie und lässt sie in `advance_conditions` laufen. Zustand eines
## Laufs.

## Der Brand; brennt nicht, solange keiner ihn entzündet hat.
var burn: EnemyBurn = EnemyBurn.new()


## Legt den Zustand aus `status` auf, aus dem angerichteten Schaden `hit_damage` (nach allen
## Faktoren) der Fähigkeit `source_id`.
func apply(status: StatusParams, hit_damage: float, source_id: StringName) -> void:
	if status.element == Element.Kind.FIRE:
		burn.ignite(status, hit_damage, source_id)


## Lässt die Zustände laufen (das gedeckelte Delta in Millisekunden). Gibt den fälligen Brandschaden
## zurück (0 ohne Brand); anwenden muss ihn der Aufrufer.
func advance(delta_ms: float) -> float:
	return burn.advance(delta_ms)
