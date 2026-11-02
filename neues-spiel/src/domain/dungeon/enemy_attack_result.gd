class_name EnemyAttackResult
extends RefCounted
## Was der Angriff eines Gegners in einem Schritt bewirkt (`updateAttack` in EnemyController.ts in
## TheIdle): Schaden an der Figur und, beim Schützen, ein neuer Pfeil. Nach `create` nie verändert.

## Schaden an der Figur in diesem Schritt (0 = keiner).
var damage: float
## Der in diesem Schritt abgeschossene Pfeil, oder `null`, wenn keiner entstand.
var arrow: EnemyArrow
## Die Heilungsreduktion, die dieser Angriff auslöst (Treffer des Strahls), oder `null`.
var debuff: HealingReductionDef = null


static func create(damage_to_player: float, new_arrow: EnemyArrow = null) -> EnemyAttackResult:
	var result := EnemyAttackResult.new()
	result.damage = damage_to_player
	result.arrow = new_arrow
	return result
