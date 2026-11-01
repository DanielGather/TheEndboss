class_name AreaPulseAbility
extends RefCounted
## Der Takt einer Fläche um die Figur (`update` in FirewaveController.ts und FlameCloakController.ts
## in TheIdle, beide gleich gebaut): Läuft er ab, beginnt er mit dem Intervall neu, es wird EIN
## Schaden gewürfelt (`FireballDamage.roll_fireball_damage`, Krit aus den Charakterwerten, Regel 9),
## und jeder Gegner im Radius bekommt ihn (`Targeting.find_enemies_in_radius`). Der erste Puls kommt
## sofort nach dem Freischalten. Die Treffer tragen kein Krit-Flag: Die Referenz meldet es für
## diese Quellen nicht (der Krit steckt nur in der Höhe). Zustand eines Laufs.

var _cooldown: AbilityCooldown = AbilityCooldown.new()


## Der laufende Takt (nur lesen; für die Anzeige der Abklingzeit).
func get_cooldown() -> AbilityCooldown:
	return _cooldown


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
	var damage_roll := FireballDamage.roll_fireball_damage(damage_stats, rng)
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(center, enemies, radius):
		hits.append(AbilityHit.create(target_id, damage_roll.damage))
	return AreaPulse.create(center, radius, hits)
