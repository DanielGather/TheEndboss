class_name ProjectileFan
extends RefCounted
## Zusätzliche Projektile eines Stapels von "Mehrfachschuss": `count` Stück, gleichmäßig über
## [-angle, +angle] verteilt. Jeder Stapel bringt seinen eigenen Fächer mit, so wächst die Salve
## nach außen (Stufe 1: ±30°, Stufe 2: zusätzlich ±60°). Nach `create` nie verändert.

## Kein eigener Schadensfaktor: Es gilt der gemeinsame (`AbilityEffectTally`, vom ersten Stapel).
const SHARED_DAMAGE: float = -1.0

var count: int
var angle_deg: float
## Eigener Schadensfaktor dieses Fächers (Splitterhandschuhe: volle Geschosse, PRD Boss-Ressourcen
## und Unikate 5.2), oder `SHARED_DAMAGE`.
var own_damage_multiplier: float = SHARED_DAMAGE


static func create(
	fan_count: int, fan_angle_deg: float, fan_damage_multiplier: float = SHARED_DAMAGE
) -> ProjectileFan:
	var fan := ProjectileFan.new()
	fan.count = fan_count
	fan.angle_deg = fan_angle_deg
	fan.own_damage_multiplier = fan_damage_multiplier
	return fan


## Der Schadensfaktor der Projektile dieses Fächers: der eigene, sonst der gemeinsame.
func get_damage_multiplier(shared_multiplier: float) -> float:
	return shared_multiplier if own_damage_multiplier < 0.0 else own_damage_multiplier
