class_name TimeSand
extends RefCounted
## Der Zeitsand (PRD_Relikte_Katalog 7.2): ab `first_after_s` alle `interval_s` laufen Gegner und
## ihre Geschosse `duration_s` lang mit `enemy_speed_factor`. Die Figur bleibt schnell (nie
## `Engine.time_scale`). Rein: nur eine Funktion der Laufzeit.

var _config: RelicRunConfig
var _duration_s: float


static func create(config: RelicRunConfig, duration_s: float) -> TimeSand:
	var sand := TimeSand.new()
	sand._config = config
	sand._duration_s = duration_s
	return sand


## Läuft die Zeitlupe nach `elapsed_s` Laufzeit?
func is_active(elapsed_s: float) -> bool:
	if _duration_s <= 0.0 or elapsed_s < _config.time_sand_first_after_s:
		return false
	var since_start := fmod(
		elapsed_s - _config.time_sand_first_after_s, _config.time_sand_interval_s
	)
	return since_start < _duration_s


## Der Zeitfaktor der Gegner (1 außerhalb der Zeitlupe).
func get_enemy_time_scale(elapsed_s: float) -> float:
	return _config.time_sand_enemy_speed_factor if is_active(elapsed_s) else 1.0


## Sekunden bis zur nächsten Zeitlupe (für eine Anzeige); ohne Zeitsand -1.
func get_seconds_until_next(elapsed_s: float) -> float:
	if _duration_s <= 0.0:
		return -1.0
	if elapsed_s < _config.time_sand_first_after_s:
		return _config.time_sand_first_after_s - elapsed_s
	var since_start := fmod(
		elapsed_s - _config.time_sand_first_after_s, _config.time_sand_interval_s
	)
	return _config.time_sand_interval_s - since_start
