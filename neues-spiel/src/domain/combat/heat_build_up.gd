class_name HeatBuildUp
extends RefCounted
## Hitzestau im Lauf (PRD Schmiede-Kunstwerke 3): Die Zeit ohne Treffer gegen die Figur wird zu
## mehr Schaden, bis zur Obergrenze der Config; ein Treffer setzt auf 0. Ohne Effekt (`null`)
## bleibt alles neutral. Reine Entscheidung (Regel 5), Zustand eines Laufs.

var _def: HeatBuildUpEffectDef = null
var _seconds_without_hit: float = 0.0


static func create(def: HeatBuildUpEffectDef) -> HeatBuildUp:
	var heat := HeatBuildUp.new()
	heat._def = def
	return heat


func is_active() -> bool:
	return _def != null


## Zeit vergeht ohne Treffer.
func tick(delta_ms: float) -> void:
	_seconds_without_hit += delta_ms / 1000.0


## Die Figur hat Schaden genommen: der Stapel fällt auf 0.
func reset() -> void:
	_seconds_without_hit = 0.0


## Wie viel mehr Schaden gerade, in Prozent (0 ohne Effekt).
func get_bonus_percent() -> float:
	if _def == null:
		return 0.0
	return minf(_seconds_without_hit * _def.percent_per_s, _def.max_percent)


## Faktor auf jeden Treffer der Figur (1 = kein Bonus).
func get_damage_factor() -> float:
	return 1.0 + get_bonus_percent() / 100.0


## Wie voll der Stapel ist (0 bis 1), für das Glühen.
func get_fraction() -> float:
	if _def == null:
		return 0.0
	return get_bonus_percent() / _def.max_percent
