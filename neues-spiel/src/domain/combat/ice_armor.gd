class_name IceArmor
extends RefCounted
## Eispanzer des Frostwebers im Dungeon (`FreezeBarrierRule`, PRD Zauber, Auslöser, Runenwörter
## 4.8): Jeder eingefrorene Gegner füllt einen Anteil der vollen Barriere, höchstens
## `max_per_second` in jeder Sekunde (gleitend). Ohne Regel füllt nichts. Zustand eines Laufs.

var _rule: FreezeBarrierRule = null
var _recent_ms: Array[float] = []


static func create(rule: FreezeBarrierRule) -> IceArmor:
	var armor := IceArmor.new()
	armor._rule = rule
	return armor


## Ein Gegner ist zur Laufzeit `now_ms` eingefroren: füllt die Barriere von `vitals`, wenn die
## Sekunde noch Platz hat. Gibt zurück, wie viel dazukam.
func on_frozen(vitals: PlayerVitals, now_ms: float) -> float:
	if _rule == null or vitals == null:
		return 0.0
	while not _recent_ms.is_empty() and now_ms - _recent_ms[0] >= 1000.0:
		_recent_ms.pop_front()
	if _recent_ms.size() >= _rule.max_per_second:
		return 0.0
	_recent_ms.append(now_ms)
	return vitals.restore_barrier(vitals.max_barrier * _rule.barrier_percent / 100.0)
