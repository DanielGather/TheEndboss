class_name EnemyArrow
extends RefCounted
## Ein Pfeil eines Schützen (`ActiveArrow`, `spawnArrow` und `updateArrows` in EnemyController.ts
## in TheIdle, Mechanik M9 in PLAN.md): fliegt gerade, trifft die Figur, wenn sich die Kreise
## berühren, und verschwindet, wenn er mehr als den Rand außerhalb der Welt ist. Kreis-Mathematik
## (Regel 10); die Szene zeigt ihn nur. Zustand eines Laufs, nie im Spielstand.

## Nummer im Lauf (vergibt `EnemyHorde.add_arrow`; die Szene ordnet Pfeil und Bild damit zu).
var id: int = 0
## Mitte des Pfeils in Welt-Einheiten.
var position: Vector2
## Flugrichtung mal Geschwindigkeit (Einheiten pro Sekunde).
var velocity: Vector2
## Schaden an der Figur bei einem Treffer.
var damage: float
## Radius des Trefferkreises in Einheiten (beim Abschuss aus der Config fest).
var hit_radius: float
## Wie der Pfeil aussieht (Bild, Ausschnitt, Skalierung, Drehung); `null` = ohne Bild (Tests).
var sprite: RangedSpriteDef = null


## Ein Pfeil an `origin` mit Richtung `direction` (Länge 1).
static func launch(
	origin: Vector2, direction: Vector2, speed: float, arrow_damage: float, radius: float
) -> EnemyArrow:
	var arrow := EnemyArrow.new()
	arrow.position = origin
	arrow.velocity = direction * speed
	arrow.damage = arrow_damage
	arrow.hit_radius = radius
	return arrow


## Ein Schritt (das gedeckelte Delta in Sekunden).
func advance(delta_s: float) -> void:
	position += velocity * delta_s


## Trifft der Pfeil die Figur? Abstand der Mitten höchstens die Summe der Radien.
func is_hitting(player_hitbox: CircleHitbox) -> bool:
	return position.distance_to(player_hitbox.center) <= player_hitbox.radius + hit_radius


## Ist er mehr als `margin` außerhalb der Welt (genau auf dem Rand fliegt er noch)? Die Welt reicht
## von `origin` bis `origin + world_size` (der Spielbereich, `PlayArea`).
func has_left_world(world_size: Vector2, margin: float, origin: Vector2 = Vector2.ZERO) -> bool:
	var local := position - origin
	return (
		local.x < -margin
		or local.x > world_size.x + margin
		or local.y < -margin
		or local.y > world_size.y + margin
	)


## Der Winkel der Flugrichtung im Bogenmaß (für die Drehung des Bildes).
func get_angle() -> float:
	return velocity.angle()
