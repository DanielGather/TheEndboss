class_name EnemyImpact
extends RefCounted
## Der Aufprall eines weggestoßenen Gegners auf einen anderen (Feuerball-Talent Aufprall,
## Pulsschlag-Talent Brandung, `AbilityHit.get_impact`): wen er auf dem Weg berührt und die beiden
## Treffer daraus; der Aufrufer wendet sie an. Sie tragen keine Talente und stoßen nicht, also löst
## ein Aufprall nie einen weiteren aus. Ein Aufprall ist Wucht,
## kein Element (`Element.Kind.NONE`).


## Die Treffer, wenn `pushed` von `from` bis zu seiner jetzigen Position gestoßen wurde; leer, wenn
## er nicht bewegt wurde, gerade keinen Aufprall nehmen kann oder keinen anderen berührt. Setzt bei
## beiden die Sperre.
static func collide(
	pushed: DungeonEnemy, from: Vector2, hit: AbilityHit, horde: EnemyHorde
) -> Array[AbilityHit]:
	var impact_hits: Array[AbilityHit] = []
	if pushed.position == from or pushed.impact_cooldown_ms > 0.0:
		return impact_hits
	var partner := _find_partner(pushed, from, horde)
	if partner == null:
		return impact_hits
	var effect := hit.get_impact()
	for enemy: DungeonEnemy in [pushed, partner]:
		enemy.impact_cooldown_ms = effect.cooldown_ms
		var impact_hit := AbilityHit.create(
			str(enemy.id), hit.amount * effect.damage_percent / 100.0
		)
		impact_hit.lifesteal_coefficient = hit.lifesteal_coefficient * effect.lifesteal_coefficient
		impact_hit.source_ability_id = hit.source_ability_id
		impact_hit.meter_source = DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_IMPACT
		)
		impact_hits.append(impact_hit)
	return impact_hits


## Der Gegner, den der Stoß zuerst erreicht: unter denen, deren Kreis den Weg berührt, der nächste
## am Start. Wer gerade keinen Aufprall nehmen kann, stirbt oder nicht anvisierbar ist, zählt nicht.
## Läuft direkt über die Gegner der Horde (ohne `get_targets`): Ein Puls mit Brandung stößt eine
## ganze Gruppe auf einmal.
static func _find_partner(pushed: DungeonEnemy, from: Vector2, horde: EnemyHorde) -> DungeonEnemy:
	var partner: DungeonEnemy = null
	var nearest := INF
	var pushed_radius := pushed.get_hitbox_radius()
	for enemy in horde.get_enemies():
		if enemy == pushed or enemy.is_dying() or enemy.impact_cooldown_ms > 0.0:
			continue
		var goblin := enemy as TreasureGoblinDungeonEnemy
		if goblin != null and not goblin.is_targetable():
			continue
		var closest := Geometry2D.get_closest_point_to_segment(
			enemy.position, from, pushed.position
		)
		if closest.distance_to(enemy.position) > pushed_radius + enemy.get_hitbox_radius():
			continue
		var distance := from.distance_to(enemy.position)
		if distance < nearest:
			nearest = distance
			partner = enemy
	return partner
