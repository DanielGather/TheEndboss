class_name HordeStep
extends RefCounted
## Was ein Schritt aller Gegner ergibt (`EnemyUpdateResult` in EnemyController.ts in TheIdle):
## der Schaden an der Figur und die Gegner, die gestorben sind. Nach dem Schritt nie verändert.

## Summe des Schadens an der Figur (Nahkampf, Pfeile, Laser).
var damage_to_player: float
## Die zu Beginn des Schritts entfernten, gestorbenen Gegner.
var deaths: Array[EnemyDeath]
## Die Heilungsreduktionen, die Angriffe in diesem Schritt ausgelöst haben (je Treffer eine).
var debuffs: Array[HealingReductionDef] = []
## Die Takte der Brände in diesem Schritt (Feuerball-Talent), als Treffer an die Gegner.
var burn_hits: Array[AbilityHit] = []
## Beute-Spritzer in diesem Schritt (Schatz-Goblin), je Spritzer die Stelle.
var spills: Array[Vector2] = []
## Die Stellen, an denen Gegner den Lauf ohne Tod verlassen haben (entkommener Schatz-Goblin).
var escapes: Array[Vector2] = []
## Die Gegner, die die Figur in diesem Schritt im Nahkampf getroffen haben (Glutpanzer).
var melee_attacker_ids: Array[String] = []


static func create(damage: float, dead_enemies: Array[EnemyDeath]) -> HordeStep:
	var step := HordeStep.new()
	step.damage_to_player = damage
	step.deaths = dead_enemies
	return step
