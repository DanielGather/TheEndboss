class_name DungeonStatWeights
extends Resource
## Wie stark der Ausrüstungsbonus eines Werts im Dungeon zählt (`DungeonStatWeights` in PRD
## Fähigkeiten-Upgrades 10.1). 1 = voll, 0,5 = halb, 0 = gar nicht. Die Basiswerte des Charakters
## zählen immer voll: `Dungeonwert = Basis + (Wert mit Ausrüstung - Basis) mal Gewicht`, danach
## gilt das Minimum und Maximum des Werts (`DungeonStatCalc`). Der gespeicherte Charakter bleibt
## unverändert. Abweichung vom PRD: ein Feld je Wert statt eines Dictionarys, damit der Inspector
## jeden Wert mit Tooltip zeigt und ein Tippfehler nicht still ins Leere läuft.

@export_group("Gewichte")
## Maximales Leben aus Ausrüstung. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var max_hp: float = 1.0
## Regeneration aus Ausrüstung. Beispiel: 0,5 = halb.
@export_range(0.0, 1.0, 0.05) var hp_regen: float = 0.5
## Angriffsschaden aus Ausrüstung. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var attack_damage: float = 1.0
## Bewegungstempo aus Ausrüstung. Beispiel: 0,5 = halb.
@export_range(0.0, 1.0, 0.05) var move_speed: float = 0.5
## Krit-Chance aus Ausrüstung. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var crit_chance: float = 1.0
## Krit-Schaden aus Ausrüstung. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var crit_damage: float = 1.0
## Lebensraub aus Ausrüstung. Beispiel: 0,5 = halb.
@export_range(0.0, 1.0, 0.05) var lifesteal: float = 0.5
## Abklingzeit-Verringerung aus Ausrüstung. Beispiel: 0,5 = halb.
@export_range(0.0, 1.0, 0.05) var cooldown_reduction: float = 0.5
## Wirkungsbereich aus Ausrüstung und Rahmen. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var area_of_effect: float = 1.0
## Zustandsstärke aus Ausrüstung und Rahmen. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var status_power: float = 1.0
## Barriere aus Ausrüstung und Rahmen. Beispiel: 1 = voll.
@export_range(0.0, 1.0, 0.05) var barrier: float = 1.0


## Das Gewicht dieses Werts.
func get_weight(stat_key: Stats.StatKey) -> float:
	var weight := 1.0
	match stat_key:
		Stats.StatKey.MAX_HP:
			weight = max_hp
		Stats.StatKey.HP_REGEN:
			weight = hp_regen
		Stats.StatKey.ATTACK_DAMAGE:
			weight = attack_damage
		Stats.StatKey.MOVE_SPEED:
			weight = move_speed
		Stats.StatKey.CRIT_CHANCE:
			weight = crit_chance
		Stats.StatKey.CRIT_DAMAGE:
			weight = crit_damage
		Stats.StatKey.LIFESTEAL:
			weight = lifesteal
		Stats.StatKey.COOLDOWN_REDUCTION:
			weight = cooldown_reduction
		Stats.StatKey.AREA_OF_EFFECT:
			weight = area_of_effect
		Stats.StatKey.STATUS_POWER:
			weight = status_power
		Stats.StatKey.BARRIER:
			weight = barrier
	return weight


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for definition in Stats.get_definitions():
		var weight := get_weight(definition.key)
		problems.append_array(
			ConfigChecks.find_range_problems(Stats.get_key_name(definition.key), weight, 0.0, 1.0)
		)
	return problems
