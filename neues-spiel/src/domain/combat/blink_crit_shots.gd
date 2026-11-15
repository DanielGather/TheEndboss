class_name BlinkCritShots
extends RefCounted
## Blinkfeuer (Schlüsselknoten des Passivbaums, Wunsch von Daniel vom 15.11.2026): Nach einem Blink
## sind die nächsten Schüsse des Feuerballs kritisch. Zählt mit, wie viele noch übrig sind; Dungeon
## und Boss-Arena melden jeden Blink (`on_blink`) und fragen je Schuss (`take_shot`). Zustand eines
## Laufs bzw. Kampfs.

var _shots_per_blink: int = 0
var _remaining: int = 0


## `shots_per_blink` aus der Summe der Effekte (`AbilityEffectTally.crit_shots_after_blink`); 0 =
## ohne Blinkfeuer.
static func create(shots_per_blink: int) -> BlinkCritShots:
	var crit_shots := BlinkCritShots.new()
	crit_shots._shots_per_blink = maxi(0, shots_per_blink)
	return crit_shots


## Ein Blink füllt die kritischen Schüsse auf (übrige verfallen, sie addieren sich nicht).
func on_blink() -> void:
	_remaining = _shots_per_blink


## Ist dieser Schuss kritisch? Verbraucht dann einen.
func take_shot() -> bool:
	if _remaining <= 0:
		return false
	_remaining -= 1
	return true


func get_remaining() -> int:
	return _remaining
