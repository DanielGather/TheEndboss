class_name FrostNovaAbility
extends RefCounted
## Die Frostnova des Deathknight als Entscheidung, „Der Winter“ (PRD Boss2_Deathknight 3.4, neu
## nach Daniels Probelauf 19.11.2026): Ist sie fällig, steht der Boss, und `warning_s` lang färbt
## sich die Arena, bis auf einen freien Kreis an einer zufälligen Stelle (ganz in der Arena, Radius
## aus `frozen_share`). Dann friert sie: Steht die Mitte der Figur nicht im Kreis, verliert sie
## `damage_percent_of_max_hp` Prozent ihres vollen Lebens. Danach beginnt die Pause. Zustand eines
## Echtzeit-Laufs; reine Mathematik, der Zufall kommt von außen (Regel 5).

var _config: FrostNovaConfig
## Volles Leben der Figur beim Kampfstart; daraus der Schaden.
var _player_max_hp: float
## Bis zur nächsten Warnung, in Millisekunden; negativ, solange die Nova in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _warning_ms: float = 0.0
var _safe_center: Vector2
var _safe_radius: float = 0.0


static func create(config: FrostNovaConfig, player_max_hp: float) -> FrostNovaAbility:
	var nova := FrostNovaAbility.new()
	nova._config = config
	nova._player_max_hp = player_max_hp
	return nova


## Färbt sich die Arena gerade? Dann steht der Boss.
func is_busy() -> bool:
	return _warning_ms > 0.0


## Die Mitte des freien Kreises.
func get_safe_center() -> Vector2:
	return _safe_center


## Der Radius des freien Kreises.
func get_safe_radius() -> float:
	return _safe_radius


## Wie weit die Warnung ist (0 bis 1); ohne Warnung 0.
func get_warning_progress() -> float:
	if not is_busy():
		return 0.0
	return clampf(1.0 - _warning_ms / (_config.warning_s * 1000.0), 0.0, 1.0)


## Der Schaden, den das Einfrieren macht.
func get_damage() -> float:
	return _player_max_hp * _config.damage_percent_of_max_hp / 100.0


## Ein Schritt mit der Figur, der Phase und der Arena. `may_start` ist falsch, solange eine andere
## Fähigkeit läuft: Eine fällige Nova wartet. Gibt den Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	arena_size: Vector2,
	rng: RandomNumberGenerator
) -> float:
	if is_busy():
		_warning_ms -= delta_ms
		if _warning_ms > 0.0:
			return 0.0
		_warning_ms = 0.0
		_ms_until_next = _config.cooldown_s * 1000.0
		if _safe_center.distance_to(player.center) <= _safe_radius:
			return 0.0
		return get_damage()
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_cast_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_start(arena_size, rng)
	return 0.0


## Die Warnung beginnt: ein freier Kreis an einer zufälligen Stelle, ganz in der Arena.
func _start(arena_size: Vector2, rng: RandomNumberGenerator) -> void:
	_safe_radius = minf(_config.get_safe_radius(arena_size), minf(arena_size.x, arena_size.y) / 2.0)
	_safe_center = Vector2(
		rng.randf_range(_safe_radius, arena_size.x - _safe_radius),
		rng.randf_range(_safe_radius, arena_size.y - _safe_radius)
	)
	_warning_ms = _config.warning_s * 1000.0
