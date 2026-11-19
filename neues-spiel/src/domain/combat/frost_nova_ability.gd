class_name FrostNovaAbility
extends RefCounted
## Die Frostnova des Deathknight als Entscheidung, „Der Winter“ (PRD Boss2_Deathknight 3.4, neu
## nach Daniels Probelauf 19.11.2026): Ist sie fällig, steht der Boss, und `warning_s` lang färbt
## sich die Arena, bis auf einen freien Kreis an einer zufälligen Stelle (ganz in der Arena, Radius
## aus `frozen_share`). Dann friert sie: Steht die Mitte der Figur nicht im Kreis, verliert sie
## `damage_percent_of_max_hp` Prozent ihres vollen Lebens. Danach liegt das Eis noch `hold_s` lang
## (Daniel 19.11.2026): Wer den Kreis in dieser Zeit verlässt, verliert den Anteil noch einmal, bei
## jedem Verlassen. Solange das Eis liegt, fliegen Frostblitze vom Rand auf die Figur
## (`FrostBoltBarrage`). Dann beginnt die Pause. Zustand eines Echtzeit-Laufs; reine Mathematik, der
## Zufall kommt von außen (Regel 5).

var _config: FrostNovaConfig
## Volles Leben der Figur beim Kampfstart; daraus der Schaden.
var _player_max_hp: float
## Bis zur nächsten Warnung, in Millisekunden; negativ, solange die Nova in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _warning_ms: float = 0.0
## Wie lange das Eis noch liegt, in Millisekunden.
var _hold_ms: float = 0.0
## Stand die Figur zuletzt im Kreis? Nur wer von drinnen nach draußen geht, nimmt im Eis Schaden.
var _was_inside: bool = false
var _safe_center: Vector2
var _safe_radius: float = 0.0
var _bolts: FrostBoltBarrage


static func create(config: FrostNovaConfig, player_max_hp: float) -> FrostNovaAbility:
	var nova := FrostNovaAbility.new()
	nova._config = config
	nova._player_max_hp = player_max_hp
	nova._bolts = FrostBoltBarrage.create(config, player_max_hp)
	return nova


## Färbt sich die Arena gerade oder liegt das Eis? Dann steht der Boss.
func is_busy() -> bool:
	return _warning_ms > 0.0 or is_frozen()


## Liegt das Eis (nach dem Einfrieren)?
func is_frozen() -> bool:
	return _hold_ms > 0.0


## Die Mitte des freien Kreises.
func get_safe_center() -> Vector2:
	return _safe_center


## Der Radius des freien Kreises.
func get_safe_radius() -> float:
	return _safe_radius


## Wie weit die Warnung ist (0 bis 1); solange das Eis liegt 1, ohne Nova 0.
func get_warning_progress() -> float:
	if is_frozen():
		return 1.0
	if not is_busy():
		return 0.0
	return clampf(1.0 - _warning_ms / (_config.warning_s * 1000.0), 0.0, 1.0)


## Die Frostblitze in der Luft (eine Kopie).
func get_bolts() -> Array[ArcaneOrb]:
	return _bolts.get_bolts()


## Der Schaden, den das Einfrieren macht (und jedes Verlassen des Kreises im Eis).
func get_damage() -> float:
	return _player_max_hp * _config.damage_percent_of_max_hp / 100.0


## Ein Schritt mit der Figur, der Phase und der Arena. `may_start` ist falsch, solange eine andere
## Fähigkeit läuft: Eine fällige Nova wartet. Danach fliegen die Frostblitze. Der Schaden geht durch
## den Filter (`hit_filter`, `null` = jeder Treffer zählt): das Eis als `FROST_NOVA`, die Blitze als
## `FROST_BOLT`. Gibt den Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	arena_size: Vector2,
	rng: RandomNumberGenerator,
	hit_filter: PlayerHitFilter = null
) -> float:
	var damage := PlayerHitFilter.apply(
		hit_filter,
		CombatMechanic.Kind.FROST_NOVA,
		_advance_ice(delta_ms, player, phase, may_start, arena_size, rng)
	)
	var bolt_damage := _bolts.advance(delta_ms, player, arena_size, rng, is_frozen())
	return damage + PlayerHitFilter.apply(hit_filter, CombatMechanic.Kind.FROST_BOLT, bolt_damage)


## Die Nova selbst: Pause, Warnung, Einfrieren und Eis. Gibt den Schaden zurück.
func _advance_ice(
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	arena_size: Vector2,
	rng: RandomNumberGenerator
) -> float:
	if is_frozen():
		return _hold(delta_ms, player)
	if is_busy():
		return _warn(delta_ms, player)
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


## Die Warnung läuft; ist sie vorbei, friert die Arena: Wer draußen steht, nimmt Schaden, und das
## Eis bleibt liegen.
func _warn(delta_ms: float, player: CircleHitbox) -> float:
	_warning_ms -= delta_ms
	if _warning_ms > 0.0:
		return 0.0
	_warning_ms = 0.0
	_hold_ms = _config.hold_s * 1000.0
	_was_inside = _is_inside(player)
	return 0.0 if _was_inside else get_damage()


## Das Eis liegt: Wer von drinnen nach draußen geht, nimmt Schaden. Ist die Zeit um, beginnt die
## Pause.
func _hold(delta_ms: float, player: CircleHitbox) -> float:
	_hold_ms -= delta_ms
	var is_inside := _is_inside(player)
	var damage := get_damage() if _was_inside and not is_inside else 0.0
	_was_inside = is_inside
	if _hold_ms <= 0.0:
		_hold_ms = 0.0
		_ms_until_next = _config.cooldown_s * 1000.0
	return damage


func _is_inside(player: CircleHitbox) -> bool:
	return _safe_center.distance_to(player.center) <= _safe_radius
