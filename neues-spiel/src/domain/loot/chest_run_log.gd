class_name ChestRunLog
extends RefCounted
## Die Truhen eines Laufs (PRD_Beute_Fortschrittskette 8.1a): wie viele Elites eine hinterlassen
## haben (für `max_elite_chests_per_run`), welche eingesammelt wurden (in dieser Reihenfolge; ihr
## Inhalt ist schon in der Beute des Laufs) und wie viele verloren sind (abgelaufen oder am Ende
## noch im Feld). Das Ergebnisfenster öffnet die eingesammelten. Zustand eines Laufs.

var elite_chest_count: int = 0
var collected: Array[RolledChest] = []
var lost_count: int = 0


## Das Gold aller eingesammelten Truhen.
func get_gold_amount() -> int:
	var gold_amount := 0
	for chest in collected:
		gold_amount += chest.gold_amount
	return gold_amount
