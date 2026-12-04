class_name CharacterConfig
extends Resource
## Basiswerte und Grenzen aller Charakterwerte (STAT_RANGES in character.config.ts).
## Ein neuer Charakterwert braucht hier einen eigenen Bereich (siehe `Stats`).

@export_group("Bereiche")
## Leben: Basiswert und Grenzen.
@export var max_hp: StatRange
## Lebensregeneration (Leben pro Sekunde): Basiswert und Grenzen.
@export var hp_regen: StatRange
## Angriffsschaden: Basiswert und Grenzen.
@export var attack_damage: StatRange
## Bewegungstempo (Boss-Minigame): Basiswert und Grenzen.
@export var move_speed: StatRange
## Kritische Trefferchance (0.05 = 5 %): Basiswert und Grenzen.
@export var crit_chance: StatRange
## Kritischer Schaden als Faktor (2.0 = 200 %): Basiswert und Grenzen.
@export var crit_damage: StatRange
## Lebensraub (0.1 = 10 %): Basiswert und Grenzen.
@export var lifesteal: StatRange
## Abklingzeitverringerung (0.4 = 40 %): Basiswert und Grenzen.
@export var cooldown_reduction: StatRange
## Wirkungsbereich (0.2 = +20 % Radius): Basiswert und Grenzen.
@export var area_of_effect: StatRange
## Zustandsstärke (0.5 = +50 % auf Brand, Kälte und Schock): Basiswert und Grenzen.
@export var status_power: StatRange
## Barriere (Zahl wie das Leben, PRD Barriere 4.1): Basiswert und Grenzen.
@export var barrier: StatRange


func get_range(stat_key: Stats.StatKey) -> StatRange:
	var stat_range: StatRange = null
	match stat_key:
		Stats.StatKey.MAX_HP:
			stat_range = max_hp
		Stats.StatKey.HP_REGEN:
			stat_range = hp_regen
		Stats.StatKey.ATTACK_DAMAGE:
			stat_range = attack_damage
		Stats.StatKey.MOVE_SPEED:
			stat_range = move_speed
		Stats.StatKey.CRIT_CHANCE:
			stat_range = crit_chance
		Stats.StatKey.CRIT_DAMAGE:
			stat_range = crit_damage
		Stats.StatKey.LIFESTEAL:
			stat_range = lifesteal
		Stats.StatKey.COOLDOWN_REDUCTION:
			stat_range = cooldown_reduction
		Stats.StatKey.AREA_OF_EFFECT:
			stat_range = area_of_effect
		Stats.StatKey.STATUS_POWER:
			stat_range = status_power
		Stats.StatKey.BARRIER:
			stat_range = barrier
		_:
			assert(false, "Unbekannter StatKey: %d" % stat_key)
	return stat_range


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Jede Meldung beginnt mit dem Wertnamen.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var key_name := Stats.get_key_name(stat_key)
		var stat_range := get_range(stat_key)
		if stat_range == null:
			problems.append("%s: Bereich fehlt." % key_name)
			continue
		for problem in stat_range.validate():
			problems.append("%s: %s" % [key_name, problem])
	return problems
