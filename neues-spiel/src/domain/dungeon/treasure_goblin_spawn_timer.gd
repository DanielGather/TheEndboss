class_name TreasureGoblinSpawnTimer
extends RefCounted
## Wann der Schatz-Goblin erscheint (PRD_Beute_Fortschrittskette 7.1): die erste Prüfung nach
## `first_check_s`, danach alle `check_interval_s`, je Prüfung ein Wurf gegen `spawn_chance`. Keine
## Prüfung in den letzten `no_spawn_last_s` vor dem geplanten Ende eines normalen Laufs, höchstens
## `max_per_run` Goblins (im Endlos-Modus je angefangene `endless_window_s`). Wird eine Prüfung
## fällig, während ein Boss lebt oder ein Horden-Ereignis läuft (`is_blocked`), wartet sie, bis es
## vorbei ist. Ist der Goblin garantiert (`is_guaranteed`: erster Goblin im n-ten Lauf oder
## Pech-Ausgleich), erscheint er bei der ersten Prüfung sicher. Jede Prüfung mit Wurf verbraucht
## genau einen Wurf, auch die garantierte.

## Faktor auf `spawn_chance` (Goblinköder, PRD_Relikte_Katalog 5.1); `max_per_run` bleibt.
var spawn_chance_mult: float = 1.0
var _config: TreasureGoblinConfig
var _is_guaranteed: bool
var _next_check_s: float
var _spawned_count: int = 0


static func create(config: TreasureGoblinConfig, is_guaranteed: bool) -> TreasureGoblinSpawnTimer:
	var timer := TreasureGoblinSpawnTimer.new()
	timer._config = config
	timer._is_guaranteed = is_guaranteed
	timer._next_check_s = config.first_check_s
	return timer


## Ist der Goblin in diesem Lauf garantiert? Nur ab `min_tier`: wenn der Pech-Ausgleich fällig ist
## (so viele Läufe ohne Goblin) oder wenn noch nie einer erschienen ist und dies mindestens der
## `first_goblin_guaranteed_run`-te Lauf ist (`runs_before` zählt die Läufe davor).
static func is_guaranteed_for(
	config: TreasureGoblinConfig, tier: int, pity: PityState, seen_total: int, runs_before: int
) -> bool:
	if not config.enabled or tier < config.min_tier:
		return false
	if pity.is_due(config.pity_key):
		return true
	var first_run := config.first_goblin_guaranteed_run
	return first_run > 0 and seen_total == 0 and runs_before + 1 >= first_run


## Ein Takt des Laufs. Gibt `true` zurück, wenn jetzt ein Goblin erscheinen soll.
func advance(
	elapsed_s: float,
	planned_end_s: float,
	is_endless: bool,
	is_blocked: bool,
	rng: RandomNumberGenerator
) -> bool:
	if not _config.enabled or elapsed_s < _next_check_s or is_blocked:
		return false
	if not is_endless and elapsed_s > planned_end_s - _config.no_spawn_last_s:
		return false
	_next_check_s = elapsed_s + _config.check_interval_s
	if _spawned_count >= _get_allowed_count(elapsed_s, is_endless):
		return false
	var roll := rng.randf()
	if not _is_guaranteed and roll >= _config.spawn_chance * spawn_chance_mult:
		return false
	_is_guaranteed = false
	_spawned_count += 1
	return true


## Wie viele Goblins in diesem Lauf erschienen sind.
func get_spawned_count() -> int:
	return _spawned_count


func _get_allowed_count(elapsed_s: float, is_endless: bool) -> int:
	if not is_endless:
		return _config.max_per_run
	return _config.max_per_run * (floori(elapsed_s / _config.endless_window_s) + 1)
