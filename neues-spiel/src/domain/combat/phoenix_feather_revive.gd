class_name PhoenixFeatherRevive
extends PhoenixRevive
## Die Wiederbelebung durch die Phönixfeder (PRD Crafting-Qualität 5.2): was ihre Feuer-Explosion
## tut. Wie die der Phönixasche (`PhoenixRevive`), nur aus der Effekt-Config der Feder (`effect`
## bleibt leer, die Feder hat keine Zeitlupe und kein eigenes Bild). Reine Daten (Regel 5): Dungeon
## und Boss-Arena wenden sie an. Ohne Krit.

## Anteil des Lebensraubs, der auf den Schaden der Explosion wirkt.
var lifesteal_coefficient: float


static func create_feather(radius: float, damage: float, lifesteal: float) -> PhoenixFeatherRevive:
	var revive := PhoenixFeatherRevive.new()
	revive.explosion_radius_px = radius
	revive.explosion_damage = damage
	revive.lifesteal_coefficient = lifesteal
	return revive


## Die Treffer im Dungeon: jeder Gegner im Kreis um die Figur, Feuer.
func create_hits(center: Vector2, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(center, enemies, explosion_radius_px):
		hits.append(AbilityHit.create(target_id, explosion_damage))
	AbilityHit.set_element_all(hits, Element.Kind.FIRE)
	AbilityHit.claim_meter_all(
		hits,
		DamageMeterSource.create(
			DamageMeterSource.OWNER_PHOENIX_FEATHER, DamageMeterSource.PART_DIRECT
		)
	)
	return AbilityHit.tag_all(hits, lifesteal_coefficient)


## Der Wurf der Explosion im Boss-Kampf: ohne Krit, in der Zeile der Phönixfeder (Damage-Meter).
func create_roll() -> DamageRoll:
	var roll := DamageRoll.create(explosion_damage, false)
	roll.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_PHOENIX_FEATHER, DamageMeterSource.PART_DIRECT
	)
	return roll


## Trifft die Explosion ein Ziel mit diesem Kreis (Boss-Kampf)?
func reaches(center: Vector2, target: CircleHitbox) -> bool:
	return center.distance_to(target.center) <= explosion_radius_px + target.radius
