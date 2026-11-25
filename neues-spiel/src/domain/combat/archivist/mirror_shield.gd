class_name MirrorShield
extends RefCounted
## Das Spiegelschild (PRD Boss4_Archivar, Abschnitt 5.2): Ansage, dann Schild. Solange es steht,
## wirft es Feuerbälle zurück; den Schaden daran rechnet `ArchivistState`.

enum Step { OFF, ANNOUNCE, ACTIVE }

var _config: ArchivistMirrorShieldConfig
var _remaining_ms: float = 0.0


static func create(config: ArchivistMirrorShieldConfig) -> MirrorShield:
	var shield := MirrorShield.new()
	shield._config = config
	return shield


## Beginnt (auch ein laufendes) von vorn mit der Ansage.
func start() -> void:
	_remaining_ms = (_config.announce_s + _config.active_s) * 1000.0


func stop() -> void:
	_remaining_ms = 0.0


func advance(delta_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)


func get_step() -> Step:
	if _remaining_ms <= 0.0:
		return Step.OFF
	return Step.ANNOUNCE if _remaining_ms > _config.active_s * 1000.0 else Step.ACTIVE


func is_active() -> bool:
	return get_step() == Step.ACTIVE


## Wie weit das Schild aufgebaut ist (0 bis 1).
func get_strength() -> float:
	if get_step() == Step.OFF:
		return 0.0
	var building_ms := _remaining_ms - _config.active_s * 1000.0
	return clampf(1.0 - building_ms / (_config.announce_s * 1000.0), 0.0, 1.0)
