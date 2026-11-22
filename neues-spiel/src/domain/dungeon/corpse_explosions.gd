class_name CorpseExplosions
extends RefCounted
## Leichenzünder (Wandlung des Flammenmantels, PRD Fähigkeiten-Wandlung 4.3): Gegner, die in der
## Aura gestorben sind, explodieren; höchstens `max_explosions_per_second` (ein Vorrat, der sich
## wieder füllt). Ketten entstehen von selbst: Wer durch eine Explosion in der Aura stirbt, kommt im
## nächsten Schritt als Toter wieder hierher. Zustand eines Laufs.

var _budget: float = 0.0


## Die Explosionen dieses Schritts: je Toter in der Aura (`aura_center`, `aura_radius`) eine,
## solange Vorrat da ist. Gibt die Mitten zurück; die Treffer liefert `hit_enemies`.
func explode(
	delta_ms: float,
	death_positions: Array[Vector2],
	aura_center: Vector2,
	aura_radius: float,
	igniter: FlameCloakCorpseIgniterEffect
) -> Array[Vector2]:
	var max_budget := igniter.max_explosions_per_second
	_budget = minf(_budget + delta_ms / 1000.0 * max_budget, max_budget)
	var centers: Array[Vector2] = []
	for death_position in death_positions:
		if death_position.distance_to(aura_center) > aura_radius or _budget < 1.0:
			continue
		_budget -= 1.0
		centers.append(death_position)
	return centers


## Die Treffer der Explosionen an allen Gegnern in ihrem Radius, je Explosion mit `damage`.
static func hit_enemies(
	centers: Array[Vector2],
	enemies: Array[TargetCandidate],
	radius_px: float,
	damage: float,
	lifesteal_coefficient: float
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for center in centers:
		for target_id in Targeting.find_enemies_in_radius(center, enemies, radius_px):
			var hit := AbilityHit.create(target_id, damage)
			hit.lifesteal_coefficient = lifesteal_coefficient
			hits.append(hit)
	return hits
