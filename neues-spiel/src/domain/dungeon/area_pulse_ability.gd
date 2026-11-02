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
	damage_stats: FireballCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	if _follow_up_remaining_ms < 0.0:
		return null
	_follow_up_remaining_ms -= delta_ms
	if _follow_up_remaining_ms > 0.0:
		return null
	_follow_up_remaining_ms = -1.0
	return _create_pulse(center, radius, enemies, damage_stats, rng)


## Ein Schritt (das gedeckelte Delta). `interval_ms` ist die Zeit bis zum nächsten Puls (schon mit
## `cooldown_reduction`, aus den effektiven Werten). Gibt den Puls zurück, oder `null`.
func advance(
	delta_ms: float,
	interval_ms: float,
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: FireballCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	_cooldown.tick(delta_ms)
	if not _cooldown.is_ready():
		return null
	_cooldown.start_ms(interval_ms)
	return _create_pulse(center, radius, enemies, damage_stats, rng)


func _create_pulse(
	center: Vector2,
	radius: float,
	enemies: Array[TargetCandidate],
	damage_stats: FireballCombatStats,
	rng: RandomNumberGenerator
) -> AreaPulse:
	var damage_roll := FireballDamage.roll_fireball_damage(damage_stats, rng)
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(center, enemies, radius):
		hits.append(AbilityHit.create(target_id, damage_roll.damage))
	return AreaPulse.create(center, radius, hits)
