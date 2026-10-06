class_name AbilityHit
extends RefCounted
## Ein Treffer einer Fähigkeit an einem Gegner (`AbilityDamageEvent` in AbilityController.ts in
## TheIdle): welcher Gegner (Nummer als Text, wie in `TargetCandidate`), wie viel Schaden und ob es
## ein Krit war (nicht jede Quelle kennt einen: der Flächenschaden der Explosion nicht). Nach
## `create` nie verändert.

var target_id: String
var amount: float
var is_crit: bool


static func create(hit_target_id: String, hit_amount: float, was_crit: bool = false) -> AbilityHit:
	var hit := AbilityHit.new()
	hit.target_id = hit_target_id
	hit.amount = hit_amount
	hit.is_crit = was_crit
	return hit
