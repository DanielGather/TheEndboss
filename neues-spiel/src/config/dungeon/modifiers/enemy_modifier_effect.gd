class_name EnemyModifierEffect
extends ModifierEffect
## Ein Modifikator auf Gegner (`target: 'enemy'` in PRD_Dungeon_Skalierung 8.4): Ein Wert aller
## passenden Gegner wird mit einem Faktor multipliziert, beim Spawnen und zusätzlich zu Stufe, Zeit,
## Elite und Affixen. Die harten Grenzen gelten danach.

## Welcher Wert.
enum Stat {
	## Leben.
	HP,
	## Schaden (Kontakt, Pfeil, Laser, Explosion).
	DAMAGE,
	## Lauftempo.
	MOVE_SPEED,
	## Angriffstempo (kürzere Abklingzeiten).
	ATTACK_SPEED,
	## Pfeilgeschwindigkeit.
	PROJECTILE_SPEED,
	## EXP-Belohnung.
	XP_REWARD,
	## Dauer des Laser-Strahls.
	LASER_DURATION,
	## Länge des Laser-Strahls.
	LASER_LENGTH,
	## Breite des Laser-Strahls.
	LASER_WIDTH,
	## Abstand, den Schützen und Magier zur Figur halten.
	PREFERRED_RANGE,
}

@export_group("Ziel")
## Nur diese Gegner (IDs, z. B. ["cultist_mage"]). Leer = alle.
@export var enemy_ids: PackedStringArray = PackedStringArray()
## Nur diese Arten. Keine Auswahl = alle.
@export_flags("Nahkämpfer:1", "Schütze:2", "Magier:4") var archetypes: int = 0

@export_group("Wirkung")
## Welcher Wert verändert wird. Beispiel: `LASER_DURATION`.
@export var stat: Stat = Stat.HP
## Der Faktor (größer als 0). Beispiel: 1.3 = 30 % mehr.
@export var multiply: float = 1.0


func modify_enemy(enemy_def: EnemyDef, multipliers: EnemyStatMultipliers) -> void:
	if not _matches(enemy_def):
		return
	match stat:
		Stat.HP:
			multipliers.hp *= multiply
		Stat.DAMAGE:
			multipliers.damage *= multiply
		Stat.MOVE_SPEED:
			multipliers.move_speed *= multiply
		Stat.ATTACK_SPEED:
			multipliers.attack_speed *= multiply
		Stat.PROJECTILE_SPEED:
			multipliers.projectile_speed *= multiply
		Stat.XP_REWARD:
			multipliers.xp_reward *= multiply
		Stat.LASER_DURATION:
			multipliers.laser_duration *= multiply
		Stat.LASER_LENGTH:
			multipliers.laser_length *= multiply
		Stat.LASER_WIDTH:
			multipliers.laser_width *= multiply
		Stat.PREFERRED_RANGE:
			multipliers.preferred_range *= multiply


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("multiply", multiply)
	if archetypes < 0 or archetypes > EnemyDef.ALL_ARCHETYPES:
		problems.append("archetypes ist keine Auswahl (ist %d)." % archetypes)
	return problems


func _matches(enemy_def: EnemyDef) -> bool:
	var fits_id := enemy_ids.is_empty() or enemy_ids.has(enemy_def.id)
	var fits_archetype := archetypes == 0 or archetypes & enemy_def.get_archetype() != 0
	return fits_id and fits_archetype
