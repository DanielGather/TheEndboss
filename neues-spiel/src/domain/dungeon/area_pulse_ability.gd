class_name AreaPulseAbility
extends RefCounted
## Der Takt einer Fläche um die Figur (`update` in FirewaveController.ts und FlameCloakController.ts
## in TheIdle, beide gleich gebaut): Läuft er ab, beginnt er mit dem Intervall neu, es wird EIN
## Schaden gewürfelt (`FireballDamage.roll_fireball_damage`, Krit aus den Charakterwerten, Regel 9),
## und jeder Gegner im Radius bekommt ihn (`Targeting.find_enemies_in_radius`). Der erste Puls kommt
## sofort nach dem Freischalten. Die Treffer tragen kein Krit-Flag: Die Referenz meldet es für
## diese Quellen nicht (der Krit steckt nur in der Höhe). Zustand eines Laufs.

var _cooldown: AbilityCooldown = AbilityCooldown.new()
var _follow_up_remaining_ms: float = -1.0
## Geplante Rückläufe (Nachhall): Mitte, Radius und Zeit bis zum Treffer, gleich lang.
var _echo_centers: Array[Vector2] = []
var _echo_radii: Array[float] = []
var _echo_remaining_ms: Array[float] = []


## Der laufende Takt (nur lesen; für die Anzeige der Abklingzeit).
func get_cooldown() -> AbilityCooldown:
	return _cooldown


## Plant einen zweiten Puls in `delay_ms` Millisekunden (Stufe 5 der Feuerwelle). Ein noch
## wartender wird nicht ersetzt.
func schedule_follow_up(delay_ms: float) -> void:
	if _follow_up_remaining_ms < 0.0:
		_follow_up_remaining_ms = delay_ms


## Lässt den geplanten zweiten Puls laufen und gibt ihn zurück, sobald er fällig ist, sonst `null`.
## Er würfelt seinen Schaden neu und lässt den Takt des Hauptpulses unberührt.
func advance_follow_up(
	delta_ms: float,
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	if _follow_up_remaining_ms < 0.0:
		return null
	_follow_up_remaining_ms -= delta_ms
	if _follow_up_remaining_ms > 0.0:
		return null
	_follow_up_remaining_ms = -1.0
	return _create_pulse(center, radius, enemies, damage_stats, rng)


## Plant den Rücklauf eines Pulses (Nachhall, PRD Fähigkeiten-Wandlung 4.2): Nach `delay_ms`
## trifft er jeden Gegner in derselben Fläche noch einmal.
func schedule_echo(center: Vector2, radius: float, delay_ms: float) -> void:
	_echo_centers.append(center)
	_echo_radii.append(radius)
	_echo_remaining_ms.append(delay_ms)


## Lässt die geplanten Rückläufe laufen und gibt die fälligen als Pulse zurück (`is_echo`), jeder
## mit eigenem Wurf.
func advance_echoes(
	delta_ms: float,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[AreaPulse]:
	var due: Array[AreaPulse] = []
	for echo_index in range(_echo_remaining_ms.size() - 1, -1, -1):
		_echo_remaining_ms[echo_index] -= delta_ms
		if _echo_remaining_ms[echo_index] > 0.0:
			continue
		var echo := _create_pulse(
			_echo_centers[echo_index], _echo_radii[echo_index], enemies, damage_stats, rng
		)
		echo.is_echo = true
		due.push_front(echo)
		_echo_centers.remove_at(echo_index)
		_echo_radii.remove_at(echo_index)
		_echo_remaining_ms.remove_at(echo_index)
	return due


## Ein Schritt (das gedeckelte Delta). `interval_ms` ist die Zeit bis zum nächsten Puls (schon mit
## `cooldown_reduction`, aus den effektiven Werten). Gibt den Puls zurück, oder `null`.
func advance(
	delta_ms: float,
	interval_ms: float,
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	_cooldown.tick(delta_ms)
	if not _cooldown.is_ready():
		return null
	_cooldown.start_ms(interval_ms)
	return _create_pulse(center, radius, enemies, damage_stats, rng)


## Ein Puls sofort, außerhalb des Takts (Vergeltung); der Takt läuft unverändert weiter.
func pulse_now(
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	return _create_pulse(center, radius, enemies, damage_stats, rng)


func _create_pulse(
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	var damage_roll := FireballDamage.roll_fireball_damage(damage_stats, rng)
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(center, enemies, radius):
		hits.append(AbilityHit.create(target_id, damage_roll.damage))
	return AreaPulse.create(center, radius, hits)
