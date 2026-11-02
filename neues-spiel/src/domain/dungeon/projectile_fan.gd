class_name ProjectileFan
extends RefCounted
## Zusätzliche Projektile eines Stapels von "Mehrfachschuss": `count` Stück, gleichmäßig über
## [-angle, +angle] verteilt. Jeder Stapel bringt seinen eigenen Fächer mit, so wächst die Salve
## nach außen (Stufe 1: ±30°, Stufe 2: zusätzlich ±60°). Nach `create` nie verändert.

var count: int
var angle_deg: float


static func create(fan_count: int, fan_angle_deg: float) -> ProjectileFan:
	var fan := ProjectileFan.new()
	fan.count = fan_count
	fan.angle_deg = fan_angle_deg
	return fan
