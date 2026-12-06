class_name SparkField
extends RefCounted
## Alle Funken eines Laufs ("Funkenseelen", PRD Fähigkeiten-Upgrades 7.1): Jeder eingesammelte
## EXP-Orb schießt Funken auf die nächsten Gegner. Ein Funke fliegt gerade auf die Stelle seines
## Ziels zu, trifft jeden Gegner höchstens einmal, durchschlägt so viele weitere, wie die Stufe
## erlaubt, und vergeht an der Reichweite. Ohne Ziel in Reichweite entsteht kein Funke. Mehr als
## `max_active_sparks` fliegen nie gleichzeitig. Reine Rechnung mit Kreis-Mathematik (Regel 5/10),
## der Zufall (Krit) kommt als Parameter. Zustand eines Laufs.

var _sparks: Array[Spark] = []


## Schießt `count` Funken von `origin` auf die nächsten Gegner in Reichweite; hat der Funke k-ter
## Nummer kein eigenes Ziel mehr, nimmt er eines der gefundenen noch einmal. `damage_stats` trägt
## den Schaden je Funken (schon mit `damage_ratio`) samt Krit-Werten.
func spawn(
	origin: Vector2,
	count: int,
	pierce: int,
	params: SparkSoulsParams,
	enemies: Array[TargetCandidate],
	damage_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> void:
	var targets := _find_nearest_targets(origin, enemies, params.range_px, count)
	if targets.is_empty():
		return
	for spark_index in count:
		if _sparks.size() >= params.max_active_sparks:
			return
		var target := targets[spark_index % targets.size()]
		var damage_roll := FireballDamage.roll_fireball_damage(damage_stats, rng)
		_sparks.append(
			Spark.create(
				origin, origin.direction_to(target.position), params.range_px, pierce, damage_roll
			)
		)


## Ein Schritt aller Funken. Gibt die Treffer zurück; vergangene Funken sind danach weg.
func advance(
	delta_ms: float, enemies: Array[TargetCandidate], params: SparkSoulsParams
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var living: Array[Spark] = []
	for spark in _sparks:
		var distance := minf(params.speed_px * delta_ms / 1000.0, spark.range_left)
		spark.move(distance, params.trail_length)
		if (
			_hit_enemies(spark, enemies, params.hit_radius_px, params.lifesteal_coefficient, hits)
			and spark.pierce_left < 0
		):
			continue
		if spark.range_left > 0.0:
			living.append(spark)
	_sparks = living
	return hits


## Die fliegenden Funken (nur lesen).
func get_sparks() -> Array[Spark]:
	return _sparks


## Wendet die Treffer des Funkens an: jeder Gegner in Reichweite, den er noch nicht traf, nimmt den
## Schaden und kostet einen Durchschlag. Gibt zurück, ob etwas getroffen wurde.
func _hit_enemies(
	spark: Spark,
	enemies: Array[TargetCandidate],
	hit_radius: float,
	lifesteal_coefficient: float,
	hits: Array[AbilityHit]
) -> bool:
	var hit_any := false
	for enemy in enemies:
		if spark.pierce_left < 0:
			break
		var reach := enemy.radius + hit_radius
		if spark.position.distance_squared_to(enemy.position) > reach * reach:
			continue
		if spark.has_hit(enemy.id):
			continue
		spark.register_hit(enemy.id)
		hits.append(AbilityHit.create(enemy.id, spark.damage, spark.is_crit))
		hits[hits.size() - 1].lifesteal_coefficient = lifesteal_coefficient
		hits[hits.size() - 1].element = Element.Kind.FIRE
		hits[hits.size() - 1].meter_source = DamageMeterSource.create(
			DamageMeterSource.OWNER_SPARK_SOULS, DamageMeterSource.PART_DIRECT
		)
		hit_any = true
	return hit_any


## Die `count` nächsten Gegner in Reichweite, der nächste zuerst. Eine Auswahl der Besten statt
## einer Sortierung aller Gegner: Es sind nur wenige Funken, aber viele Gegner.
func _find_nearest_targets(
	origin: Vector2, enemies: Array[TargetCandidate], range_px: float, count: int
) -> Array[TargetCandidate]:
	var nearest: Array[TargetCandidate] = []
	var nearest_distances: Array[float] = []
	var range_squared := range_px * range_px
	for enemy in enemies:
		var distance_squared := origin.distance_squared_to(enemy.position)
		if distance_squared > range_squared:
			continue
		var insert_at := nearest_distances.size()
		while insert_at > 0 and nearest_distances[insert_at - 1] > distance_squared:
			insert_at -= 1
		if insert_at >= count:
			continue
		nearest.insert(insert_at, enemy)
		nearest_distances.insert(insert_at, distance_squared)
		if nearest.size() > count:
			nearest.pop_back()
			nearest_distances.pop_back()
	return nearest
