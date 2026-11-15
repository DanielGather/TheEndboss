class_name LastSpark
extends RefCounted
## Letzter Funke im Lauf (PRD Schmiede-Kunstwerke 3, Runde 3): Fällt das Leben der Figur unter die
## Schwelle, läuft der Effekt `duration_ms` lang; in der Zeit liefert er das langsamere Tempo für
## Gegner und Geschosse. Nach dem Auslösen wartet er `cooldown_ms`. Die Zeit läuft in echter Zeit
## (`tick` mit dem Delta des Bildes, nicht dem verlangsamten). Reine Entscheidung (Regel 5),
## Zustand eines Laufs.

var _def: LastSparkEffectDef
var _remaining_ms: float = 0.0
var _cooldown_ms: float = 0.0


static func create(def: LastSparkEffectDef) -> LastSpark:
	var spark := LastSpark.new()
	spark._def = def
	return spark


## Die Figur hat Schaden genommen und steht bei `hp_fraction` ihres Lebens. Startet den Effekt,
## wenn sie unter der Schwelle ist und die Wartezeit um ist. Gibt zurück, ob er gestartet ist.
func on_player_damaged(hp_fraction: float) -> bool:
	if _cooldown_ms > 0.0 or hp_fraction >= _def.trigger_below_hp_fraction:
		return false
	_remaining_ms = _def.duration_ms
	_cooldown_ms = _def.cooldown_ms
	return true


func tick(delta_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)
	_cooldown_ms = maxf(0.0, _cooldown_ms - delta_ms)


func is_active() -> bool:
	return _remaining_ms > 0.0


## Das Tempo der Gegner und ihrer Geschosse (1 = normal).
func get_world_time_scale() -> float:
	return _def.world_time_scale if is_active() else 1.0


## Wie viel der Zeit noch bleibt (1 beim Auslösen, 0 vorbei), für das Glühen.
func get_remaining_fraction() -> float:
	return _remaining_ms / _def.duration_ms
