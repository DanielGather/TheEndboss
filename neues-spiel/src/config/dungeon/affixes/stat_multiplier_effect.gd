class_name StatMultiplierEffect
extends AffixEffect
## Der Affix "Flink" (`statMultiplier` in PRD_Dungeon_Skalierung 8.2): Ein Wert des Elites wird mit
## einem Faktor multipliziert, zusätzlich zur Skalierung und zum Elite-Faktor. Die harten Grenzen
## (z. B. das Tempo-Maximum) gelten danach.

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
}

@export_group("Wirkung")
## Welcher Wert verändert wird. Beispiel: `MOVE_SPEED`.
@export var stat: Stat = Stat.MOVE_SPEED
## Der Faktor (größer als 0). Beispiel: 1.4 = 40 % mehr Tempo.
@export var multiply: float = 1.4


func modify_multipliers(multipliers: EnemyStatMultipliers) -> void:
	match stat:
		Stat.HP:
			multipliers.hp *= multiply
		Stat.DAMAGE:
			multipliers.damage *= multiply
		Stat.MOVE_SPEED:
			multipliers.move_speed *= multiply
		Stat.ATTACK_SPEED:
			multipliers.attack_speed *= multiply


func get_description_values() -> Dictionary[String, String]:
	return {"prozent": UpgradeStrengthTexts.format_number((multiply - 1.0) * 100.0)}


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("multiply", multiply)
