class_name FirestormAbility
extends RefCounted
## Der Takt des Feuersturms (PRD Fähigkeiten-Upgrades 9): Ein Wirbel um die Figur tickt in festen
## Abständen. Im Abstand des Pulses dehnt sich der Wirbel aus (`OUT`), trifft am Höhepunkt alle
## Gegner in der Fläche einmal und zieht sich dann zurück (`BACK`); dabei werden die getroffenen
## Gegner ein Stück zur Figur gesaugt. Reine Rechnung mit Kreis-Mathematik (Regel 5/10); die Welt
## wendet die Treffer und die Bewegung an. Zustand eines Laufs.

enum Phase {
	IDLE,
	OUT,
	BACK,
}

var _phase: Phase = Phase.IDLE
var _phase_elapsed_ms: float = 0.0
var _tick_cooldown: AbilityCooldown = AbilityCooldown.new()
var _pulse_cooldown: AbilityCooldown = AbilityCooldown.new()
var _pulled_ids: Array[String] = []
var _pulled_total: Dictionary[String, float] = {}


## Der Takt des Pulses (nur lesen; für die Anzeige der Abklingzeit).
func get_cooldown() -> AbilityCooldown:
	return _pulse_cooldown


func get_phase() -> Phase:
	return _phase


## Der Faktor, mit dem der Wirbel gerade gezeichnet wird: 1, beim Puls bis `pulse_scale`.
func get_scale(stats: FirestormStats) -> float:
	match _phase:
		Phase.OUT:
			return lerpf(1.0, stats.pulse_scale, _progress(stats.pulse_out_ms))
		Phase.BACK:
			return lerpf(stats.pulse_scale, 1.0, _progress(stats.pulse_back_ms))
	return 1.0


## Ein Schritt (das gedeckelte Delta). Gibt die Treffer dieses Schritts und die Bewegung der Gegner
## zurück.
func advance(
	delta_ms: float,
	center: Vector2,
	stats: FirestormStats,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> FirestormStep:
	var step := FirestormStep.new()
	_advance_ticks(delta_ms, center, stats, enemies, rng, step)
	_advance_pulse(delta_ms, center, stats, enemies, rng, step)
	step.scale = get_scale(stats)
	return step


func _advance_ticks(
	delta_ms: float,
	center: Vector2,
	stats: FirestormStats,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	step: FirestormStep
) -> void:
	_tick_cooldown.tick(delta_ms)
	if not _tick_cooldown.is_ready():
		return
	_tick_cooldown.start_ms(stats.tick_interval_ms)
	var roll := FireballDamage.roll_fireball_damage(_combat(stats.damage_per_tick, stats), rng)
	for target_id in Targeting.find_enemies_in_radius(center, enemies, stats.radius_px):
		step.tick_hits.append(AbilityHit.create(target_id, roll.damage, roll.is_crit))


func _advance_pulse(
	delta_ms: float,
	center: Vector2,
	stats: FirestormStats,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	step: FirestormStep
) -> void:
	_pulse_cooldown.tick(delta_ms)
	if _phase == Phase.IDLE and _pulse_cooldown.is_ready():
		_pulse_cooldown.start_ms(stats.pulse_interval_ms)
		_phase = Phase.OUT
		_phase_elapsed_ms = 0.0
	_phase_elapsed_ms += delta_ms if _phase != Phase.IDLE else 0.0
	if _phase == Phase.OUT and _phase_elapsed_ms >= stats.pulse_out_ms:
		_strike_at_peak(center, stats, enemies, rng, step)
		_phase = Phase.BACK
		_phase_elapsed_ms = 0.0
	if _phase == Phase.BACK:
		_pull_enemies(delta_ms, center, stats, enemies, step)
		if _phase_elapsed_ms >= stats.pulse_back_ms:
			_phase = Phase.IDLE
			_pulled_ids.clear()
			_pulled_total.clear()


## Am Höhepunkt: einmal Schaden an jedem Gegner in der ausgedehnten Fläche; sie werden gesaugt.
func _strike_at_peak(
	center: Vector2,
	stats: FirestormStats,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	step: FirestormStep
) -> void:
	var roll := FireballDamage.roll_fireball_damage(_combat(stats.pulse_damage, stats), rng)
	_pulled_ids = Targeting.find_enemies_in_radius(
		center, enemies, stats.radius_px * stats.pulse_scale
	)
	for target_id in _pulled_ids:
		step.pulse_hits.append(AbilityHit.create(target_id, roll.damage, roll.is_crit))
	step.reached_peak = true


## Beim Zurückziehen: Jeder getroffene Gegner wird anteilig `pull_px` zur Figur gezogen, nie über
## die Mitte hinaus.
func _pull_enemies(
	delta_ms: float,
	center: Vector2,
	stats: FirestormStats,
	enemies: Array[TargetCandidate],
	step: FirestormStep
) -> void:
	var share := minf(delta_ms / maxf(stats.pulse_back_ms, 1.0), 1.0)
	for enemy in enemies:
		if not _pulled_ids.has(enemy.id):
			continue
		var wanted := stats.pull_px * share
		var movement := minf(wanted, enemy.position.distance_to(center))
		step.pulls[enemy.id] = enemy.position.direction_to(center) * movement


func _progress(duration_ms: float) -> float:
	return clampf(_phase_elapsed_ms / maxf(duration_ms, 1.0), 0.0, 1.0)


func _combat(damage: float, stats: FirestormStats) -> FireballCombatStats:
	return FireballCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0)
