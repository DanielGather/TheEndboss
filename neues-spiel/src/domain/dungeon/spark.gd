class_name Spark
extends RefCounted
## Ein fliegender Funke von "Funkenseelen": Lage, Richtung, wie weit er noch kommt, wie viele
## Gegner er noch durchschlägt, sein ausgewürfelter Schaden und wen er schon traf. Der Schweif
## (die letzten Lagen) ist nur für die Darstellung. Zustand eines Laufs; `SparkField` verändert ihn.

## Wo der Funke ist.
var position: Vector2
## Wohin er fliegt (Länge 1).
var direction: Vector2
## Wie weit er noch fliegt, in Einheiten.
var range_left: float
## Wie viele Gegner er noch durchschlägt; unter 0 vergeht er beim nächsten Treffer.
var pierce_left: int
## Sein Schaden pro Treffer (schon gewürfelt).
var damage: float
## War der Wurf ein Krit?
var is_crit: bool
## Die letzten Lagen, die älteste zuerst (für den Schweif).
var trail: PackedVector2Array = PackedVector2Array()

var _hit_enemy_ids: Dictionary[String, bool] = {}


static func create(
	start: Vector2, flight_direction: Vector2, flight_range: float, pierce: int, roll: DamageRoll
) -> Spark:
	var spark := Spark.new()
	spark.position = start
	spark.direction = flight_direction
	spark.range_left = flight_range
	spark.pierce_left = pierce
	spark.damage = roll.damage
	spark.is_crit = roll.is_crit
	return spark


## Fliegt `distance` Einheiten weiter und merkt die alte Lage für den Schweif (höchstens
## `trail_length`).
func move(distance: float, trail_length: int) -> void:
	trail.append(position)
	if trail.size() > trail_length:
		trail.remove_at(0)
	position += direction * distance
	range_left -= distance


func has_hit(enemy_id: String) -> bool:
	return _hit_enemy_ids.has(enemy_id)


## Merkt den Treffer und zieht einen Durchschlag ab.
func register_hit(enemy_id: String) -> void:
	_hit_enemy_ids[enemy_id] = true
	pierce_left -= 1
