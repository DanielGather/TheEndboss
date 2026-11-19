class_name HitNumberDisplay
extends RefCounted
## Wo die Zahlen eines Dungeon-Laufs erscheinen (Schaden am Gegner, Heilung): in der Welt als eigene
## Szenen (`DungeonDamageNumbers`), in der Balancing-Simulation nirgends. Basisklasse: zeigt nichts.


## Eine Zahl an dieser Stelle, in der Art `kind` (Treffer, Krit, Heilung, Schaden an der Figur).
func show_number(_number_position: Vector2, _amount: float, _kind: DamageNumberKind.Kind) -> void:
	pass
