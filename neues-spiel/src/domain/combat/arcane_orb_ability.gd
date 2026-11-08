class_name ArcaneOrbAbility
extends RefCounted
## Die Arkankugel als Fähigkeit des Warlock (PRD Warlock-Mechaniken, Abschnitt 2, ab Phase 1): Alle
## `cooldown_s` zaubert der Boss und schießt, wenn das Freisetzungsbild des Zaubers erreicht ist,
## eine oder mehrere Kugeln auf die Figur. Die Richtung wird beim Abschuss festgelegt und ändert
## sich nie. Eine Kugel trifft die Figur höchstens einmal (sie verschwindet dabei) und endet an
## Reichweite oder Arenarand. Die Klasse entscheidet (Takt, Richtung, Flug, Treffer); die Szene
## zeigt die Kugeln. Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand.
##
## Reihenfolge eines Schritts: erst die Uhr (ein Zauber beginnt, eine Kugel wird frei), dann fliegen
## alle Kugeln, auch die neue, und werden gegen die Figur und den Rand geprüft.

var _config: WarlockArcaneOrbConfig
var _ms_until_next_cast: float
var _ms_until_release: float = 0.0
var _is_release_pending: bool = false
var _is_cast_requested: bool = false
var _orbs: Array[ArcaneOrb] = []
var _next_orb_id: int = 1
var _previous_player_center: Vector2 = Vector2.ZERO
var _has_previous_player_center: bool = false
var _player_velocity: Vector2 = Vector2.ZERO
var _hit_positions: Array[Vector2] = []
var _shot_origins: Array[Vector2] = []


## Die Fähigkeit mit ihrer vollen Abklingzeit vor dem ersten Zauber.
static func create(config: WarlockArcaneOrbConfig) -> ArcaneOrbAbility:
	var ability := ArcaneOrbAbility.new()
	ability._config = config
	ability._ms_until_next_cast = config.cooldown_s * 1000.0
	return ability


## Wie lange es bis zum nächsten Zauber dauert, in Millisekunden (der Boss bremst, wenn es unter die
## Telegraph-Zeit fällt).
func get_ms_until_next_cast() -> float:
	return _ms_until_next_cast


## Die Kugeln in der Luft, in der Reihenfolge des Abschusses (eine Kopie).
func get_orbs() -> Array[ArcaneOrb]:
	return _orbs.duplicate()


## Läuft ein Zauber, dessen Kugel noch nicht frei ist?
func is_casting() -> bool:
	return _is_release_pending


## Wünscht einen Zauber im nächsten Schritt, unabhängig von Abklingzeit und Phase (Debug-Taste); ein
## schon laufender Zauber bleibt, und gesperrter Start gilt weiter.
func request_cast() -> void:
	_is_cast_requested = true


## Die Orte der Treffer seit dem letzten Aufruf (für den Einschlag der Szene); danach leer.
func consume_hit_positions() -> Array[Vector2]:
	var hit_positions := _hit_positions
	_hit_positions = []
	return hit_positions


## Die Orte der Abschüsse seit dem letzten Aufruf (für den Blitz der Szene); danach leer.
func consume_shot_origins() -> Array[Vector2]:
	var shot_origins := _shot_origins
	_shot_origins = []
	return shot_origins


## Ein Schritt. `boss_position` ist die Mitte des Boss in diesem Frame, `cooldown_multiplier` die
## Abklingzeit-Verkürzung der Wut (1 ohne), `release_delay_ms` die Zeit vom Beginn des Zaubers bis
## zum Freisetzungsbild, `can_start` ob eine Fähigkeit starten darf (nicht während der großen
## Mechaniken) und `is_available` ob die Phase die Kugel freigibt. Gibt den Schaden an der Figur und
## zurück, ob ein Zauber begann.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	arena_size: Vector2,
	cooldown_multiplier: float,
	release_delay_ms: float,
	can_start: bool,
	is_available: bool
) -> WarlockAbilityTick:
	_track_player_velocity(player.center, delta_ms)
	_ms_until_next_cast = maxf(0.0, _ms_until_next_cast - delta_ms)

	var did_cast := false
	if _should_start_cast(can_start, is_available):
		_begin_cast(cooldown_multiplier, release_delay_ms)
		did_cast = true
	_is_cast_requested = false

	if _is_release_pending:
		_ms_until_release -= delta_ms
		if _ms_until_release <= 0.0:
			_release(boss_position, player)

	return WarlockAbilityTick.create(_fly_orbs(delta_ms / 1000.0, player, arena_size), did_cast)


func _should_start_cast(can_start: bool, is_available: bool) -> bool:
	if _is_release_pending:
		return false
	if _is_cast_requested:
		return can_start
	return can_start and is_available and _ms_until_next_cast <= 0.0


func _begin_cast(cooldown_multiplier: float, release_delay_ms: float) -> void:
	_ms_until_next_cast = _config.cooldown_s * 1000.0 * cooldown_multiplier
	_ms_until_release = release_delay_ms
	_is_release_pending = true


## Die Geschwindigkeit der Figur aus ihrem Weg seit dem letzten Schritt (für das Vorhalten).
func _track_player_velocity(player_center: Vector2, delta_ms: float) -> void:
	if _has_previous_player_center and delta_ms > 0.0:
		_player_velocity = (player_center - _previous_player_center) / (delta_ms / 1000.0)
	_previous_player_center = player_center
	_has_previous_player_center = true


## Das Freisetzungsbild ist erreicht: Die Kugeln fliegen von der Boss-Mitte los, im Fächer um die
## Richtung zur (mit `lead_factor` vorgehaltenen) Figur. Liegt die Figur genau auf dem Boss, ist die
## Richtung der Nullvektor-Winkel 0.
func _release(boss_position: Vector2, player: CircleHitbox) -> void:
	_is_release_pending = false
	var target := _get_lead_target(boss_position, player.center)
	var offset := target - boss_position
	var base_angle := atan2(offset.y, offset.x)
	var half_fan := (_config.count - 1) / 2.0
	for orb_index in _config.count:
		var angle := base_angle + (orb_index - half_fan) * deg_to_rad(_config.spread_deg)
		var velocity := Vector2(cos(angle), sin(angle)) * _config.speed_px_per_sec
		_orbs.append(ArcaneOrb.create(_next_orb_id, boss_position, velocity))
		_next_orb_id += 1
	_shot_origins.append(boss_position)


## Der Zielpunkt: die Figur plus ihr Weg bis zum Einschlag mal `lead_factor` (0 = die Figur selbst).
func _get_lead_target(boss_position: Vector2, player_center: Vector2) -> Vector2:
	var flight_time_s := boss_position.distance_to(player_center) / _config.speed_px_per_sec
	return player_center + _player_velocity * _config.lead_factor * flight_time_s


## Alle Kugeln fliegen einen Schritt; eine, die trifft, nimmt Schaden mit und verschwindet, eine,
## die ihre Reichweite oder den Rand erreicht hat, verschwindet ohne Schaden. Gibt den Schaden
## zurück.
func _fly_orbs(delta_s: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	var still_flying: Array[ArcaneOrb] = []
	for orb in _orbs:
		orb.advance(delta_s)
		if orb.position.distance_to(player.center) <= _config.hitbox_radius_px + player.radius:
			damage += _config.damage
			_hit_positions.append(orb.position)
			continue
		if orb.travelled_px > _config.max_range_px or _has_left_the_arena(orb.position, arena_size):
			continue
		still_flying.append(orb)
	_orbs = still_flying
	return damage


## Weiter als `arena_exit_margin_px` außerhalb der Arena (genau auf dem Rand fliegt sie noch).
func _has_left_the_arena(point: Vector2, arena_size: Vector2) -> bool:
	var margin := _config.arena_exit_margin_px
	return (
		point.x < -margin
		or point.x > arena_size.x + margin
		or point.y < -margin
		or point.y > arena_size.y + margin
	)
