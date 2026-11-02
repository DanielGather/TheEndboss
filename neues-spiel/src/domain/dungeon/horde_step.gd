class_name HordeStep
extends RefCounted
## Was ein Schritt aller Gegner ergibt (`EnemyUpdateResult` in EnemyController.ts in TheIdle):
## der Schaden an der Figur und die Gegner, die gestorben sind. Nach `create` nie verändert.

## Summe des Schadens an der Figur (Nahkampf, Pfeile, Laser).
var damage_to_player: float
## Die zu Beginn des Schritts entfernten, gestorbenen Gegner.
var deaths: Array[EnemyDeath]
## Die Heilungsreduktionen, die Angriffe in diesem Schritt ausgelöst haben (je Treffer eine).
var debuffs: Array[HealingReductionDef] = []


static func create(damage: float, dead_enemies: Array[EnemyDeath]) -> HordeStep:
	var step := HordeStep.new()
	step.damage_to_player = damage
	step.deaths = dead_enemies
	return step
