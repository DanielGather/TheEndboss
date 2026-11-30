class_name PlayArea
extends RefCounted
## Der Bereich, in dem ein Dungeon-Lauf spielt (PRD_Dungeon2_Friedhof 3.1): ein Rechteck in der
## Größe von `DungeonConfig.world_size`. In einer festen Arena (Krypta) liegt es für immer auf
## (0, 0) bis `world_size`: Gegner bleiben darin, nichts ändert sich gegenüber früher. Auf einer
## unendlichen Karte (Friedhof) läuft es mit der Figur mit (`follow`, die Figur in der Mitte):
## Gegner erscheinen an seinem Rand, Feuerbälle und Pfeile enden an ihm, Magnete und Meteore fallen
## in ihm. Gegner werden dort nicht im Bereich gehalten (sie würden sonst an der Kante mitgezogen);
## wer weiter als `recycle_margin_px` zurückbleibt, kehrt an den Rand zurück (`EnemyHorde`).
## Zustand eines Laufs; alle Halter teilen dasselbe Objekt.

## Das Rechteck in Weltkoordinaten.
var rect: Rect2 = Rect2()
## Läuft der Bereich mit der Figur mit (unendliche Karte)?
var follows_player: bool = false
## Wie weit ein Gegner außerhalb des mitlaufenden Bereichs sein darf, bevor er an den Rand
## zurückkehrt (nur mit `follows_player`).
var recycle_margin_px: float = 0.0


## Die feste Arena von (0, 0) bis `size`.
static func fixed(size: Vector2) -> PlayArea:
	var area := PlayArea.new()
	area.rect = Rect2(Vector2.ZERO, size)
	return area


## Ein mitlaufender Bereich der Größe `size` um `center`.
static func following(size: Vector2, center: Vector2, recycle_margin: float) -> PlayArea:
	var area := PlayArea.new()
	area.rect = Rect2(center - size / 2.0, size)
	area.follows_player = true
	area.recycle_margin_px = recycle_margin
	return area


## Die linke obere Ecke (der Ursprung, auf den sich Rand-Rechnungen beziehen).
func get_origin() -> Vector2:
	return rect.position


## Rückt den Bereich so, dass `center` in seiner Mitte liegt (nur mit `follows_player`).
func follow(center: Vector2) -> void:
	if follows_player:
		rect.position = center - rect.size / 2.0


## Ist der Gegner so weit draußen, dass er an den Rand zurückkehren soll?
func is_straggler(position: Vector2) -> bool:
	return follows_player and not rect.grow(recycle_margin_px).has_point(position)
