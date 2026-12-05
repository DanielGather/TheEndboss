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
		impact_hits.append(impact_hit)
	return impact_hits


## Der Gegner, den der Stoß zuerst erreicht: unter denen, deren Kreis den Weg berührt, der nächste
## am Start. Wer gerade keinen Aufprall nehmen kann, zählt nicht.
static func _find_partner(pushed: DungeonEnemy, from: Vector2, horde: EnemyHorde) -> DungeonEnemy:
	var partner: DungeonEnemy = null
	var nearest := INF
	for target in horde.get_targets():
		var enemy_id := int(target.id)
		var closest := Geometry2D.get_closest_point_to_segment(
			target.position, from, pushed.position
		)
		var reach := pushed.get_hitbox_radius() + target.radius
		if enemy_id == pushed.id or closest.distance_to(target.position) > reach:
			continue
		var enemy := horde.get_enemy(enemy_id)
		var distance := from.distance_to(target.position)
		if distance < nearest and enemy.impact_cooldown_ms <= 0.0:
			nearest = distance
			partner = enemy
	return partner
