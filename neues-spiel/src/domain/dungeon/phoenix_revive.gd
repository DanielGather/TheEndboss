class_name PhoenixRevive
extends RefCounted
## Die Wiederbelebung durch Phönixasche (PRD Fähigkeiten-Upgrades 8.1): ob sie greift und was sie
## bewirkt. Reine Entscheidung (Regel 5); die Welt führt sie aus (Leben, Unverwundbarkeit,
## Explosion, Zeitlupe). Greift einmal je Lauf; mit der Ewigen Glut lädt sie sich danach wieder auf
## (`advance_recharge`).

## Der Effekt, der wiederbelebt hat.
var effect: PhoenixAshEffect
## Die Explosion trifft jeden Gegner in dieser Entfernung von der Figur.
var explosion_radius_px: float
## Schaden der Explosion.
var explosion_damage: float


## Greift Phönixasche jetzt? Wenn das Upgrade gewählt ist, noch nicht verbraucht und die Figur tot.
## Gibt dann die Wiederbelebung zurück und merkt den Effekt als verbraucht, sonst `null`.
## `start_ability_damage` ist der effektive Schaden der Start-Fähigkeit pro Treffer.
static func try_revive(
	run_effects: AbilityEffectTally,
	upgrades: RunUpgradeState,
	vitals: PlayerVitals,
	start_ability_damage: float
) -> PhoenixRevive:
	var effect := run_effects.phoenix_ash
	if effect == null or upgrades.is_effect_consumed(effect) or vitals.is_alive():
		return null
	upgrades.consume_effect(effect)
	vitals.revive(effect.revive_hp_ratio)
	vitals.grant_invulnerability(effect.invulnerable_sec * 1000.0)
	var revive := PhoenixRevive.new()
	revive.effect = effect
	revive.explosion_radius_px = effect.explosion_radius_px
	revive.explosion_damage = start_ability_damage * effect.explosion_damage_ratio
	return revive


## Ewige Glut (PRD Fähigkeiten-Wandlung 5.3): Ist die Phönixasche verbraucht, lädt sie in
## `recharge_sec` wieder auf und ist dann wieder bereit. Ohne Ewige Glut tut es nichts.
static func advance_recharge(
	run_effects: AbilityEffectTally, upgrades: RunUpgradeState, delta_ms: float
) -> void:
	var eternal := run_effects.eternal_ember
	var ash := run_effects.phoenix_ash
	if eternal == null or ash == null or not upgrades.is_effect_consumed(ash):
		upgrades.phoenix_recharge_remaining_ms = -1.0
		return
	if upgrades.phoenix_recharge_remaining_ms < 0.0:
		upgrades.phoenix_recharge_remaining_ms = eternal.recharge_sec * 1000.0
	upgrades.phoenix_recharge_remaining_ms -= delta_ms
	if upgrades.phoenix_recharge_remaining_ms <= 0.0:
		upgrades.restore_effect(ash)
		upgrades.phoenix_recharge_remaining_ms = -1.0


## Die Treffer der Explosion: jeder Gegner im Kreis um die Figur, ohne Krit, Feuer.
func create_hits(center: Vector2, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(center, enemies, explosion_radius_px):
		hits.append(AbilityHit.create(target_id, explosion_damage))
	AbilityHit.set_element_all(hits, Element.Kind.FIRE)
	AbilityHit.claim_meter_all(
		hits,
		DamageMeterSource.create(DamageMeterSource.OWNER_PHOENIX_ASH, DamageMeterSource.PART_DIRECT)
	)
	return AbilityHit.tag_all(hits, effect.lifesteal_coefficient)
