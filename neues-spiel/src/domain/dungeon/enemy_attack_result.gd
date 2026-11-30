class_name EnemyAttackResult
extends RefCounted
## Was der Angriff eines Gegners in einem Schritt bewirkt (`updateAttack` in EnemyController.ts in
## TheIdle): Schaden an der Figur und, beim Schützen, ein neuer Pfeil. Nach `create` nie verändert.

## Schaden an der Figur in diesem Schritt (0 = keiner).
var damage: float
## Die Mechanik dieses Angriffs (Schlag, Strahl; der Schütze trifft mit seinen Pfeilen), der die
## Balancing-Simulation ausweichen lässt (`PlayerHitFilter`).
var mechanic: CombatMechanic.Kind
## Der in diesem Schritt abgeschossene Pfeil, oder `null`, wenn keiner entstand.
var arrow: EnemyArrow
## Der in diesem Schritt gespuckte Schleimklumpen (Spucker), oder `null`.
var glob: SlimeGlob = null
## Die Heilungsreduktion, die dieser Angriff auslöst (Treffer des Strahls), oder `null`.
var debuff: HealingReductionDef = null


static func create(
	damage_to_player: float, hit_mechanic: CombatMechanic.Kind, new_arrow: EnemyArrow = null
) -> EnemyAttackResult:
	var result := EnemyAttackResult.new()
	result.damage = damage_to_player
	result.mechanic = hit_mechanic
	result.arrow = new_arrow
	return result
