class_name StatBlock
extends Resource
## Ein Zahlenwert pro Charakterwert: die Basiswerte eines Charakters oder der flache Bonus eines
## Items (BaseStats und ItemStats in TheIdle). Alle Werte sind immer vorhanden, es gibt
## keinen "vergessenen" Stat (Regel 4). 0 = kein Effekt und wird in der Item-Anzeige ausgeblendet.
## Prozentwerte als Dezimalzahl (0.05 = 5 %).

@export_group("Charakterwerte")
## Leben.
@export var max_hp: float = 0.0
## Lebensregeneration in Leben pro Sekunde.
@export var hp_regen: float = 0.0
## Angriffsschaden.
@export var attack_damage: float = 0.0
## Bewegungstempo (Boss-Minigame).
@export var move_speed: float = 0.0
## Kritische Trefferchance (0.05 = 5 %).
@export var crit_chance: float = 0.0
## Kritischer Schaden (0.5 = +50 % Schadensfaktor).
@export var crit_damage: float = 0.0
## Lebensraub (0.1 = 10 %).
@export var lifesteal: float = 0.0
## Abklingzeitverringerung (0.1 = 10 %).
@export var cooldown_reduction: float = 0.0
## Wirkungsbereich: größerer Radius von Flächen, Auren und Explosionen (0.2 = +20 %).
@export var area_of_effect: float = 0.0
## Zustandsstärke: stärkerer Brand, mehr Kälte, stärkerer Schock (0.5 = +50 %).
@export var status_power: float = 0.0
## Barriere: Schicht vor dem Leben, die sich von selbst auflädt (Zahl wie das Leben).
@export var barrier: float = 0.0


## Baut einen vollständigen Block: alle Stats starten bei 0, nur die übergebenen Werte weichen ab
## (createItemStats in TheIdle). So muss ein neues Item nicht alle acht Stats einzeln angeben.
static func with_values(overrides: Dictionary[Stats.StatKey, float] = {}) -> StatBlock:
	var stat_block := StatBlock.new()
	for stat_key: Stats.StatKey in overrides:
		stat_block.set_value(stat_key, overrides[stat_key])
	return stat_block


func get_value(stat_key: Stats.StatKey) -> float:
	var value := 0.0
	match stat_key:
		Stats.StatKey.MAX_HP:
			value = max_hp
		Stats.StatKey.HP_REGEN:
			value = hp_regen
		Stats.StatKey.ATTACK_DAMAGE:
			value = attack_damage
		Stats.StatKey.MOVE_SPEED:
			value = move_speed
		Stats.StatKey.CRIT_CHANCE:
			value = crit_chance
		Stats.StatKey.CRIT_DAMAGE:
			value = crit_damage
		Stats.StatKey.LIFESTEAL:
			value = lifesteal
		Stats.StatKey.COOLDOWN_REDUCTION:
			value = cooldown_reduction
		Stats.StatKey.AREA_OF_EFFECT:
			value = area_of_effect
		Stats.StatKey.STATUS_POWER:
			value = status_power
		Stats.StatKey.BARRIER:
			value = barrier
		_:
			assert(false, "Unbekannter StatKey: %d" % stat_key)
	return value


func set_value(stat_key: Stats.StatKey, new_value: float) -> void:
	match stat_key:
		Stats.StatKey.MAX_HP:
			max_hp = new_value
		Stats.StatKey.HP_REGEN:
			hp_regen = new_value
		Stats.StatKey.ATTACK_DAMAGE:
			attack_damage = new_value
		Stats.StatKey.MOVE_SPEED:
			move_speed = new_value
		Stats.StatKey.CRIT_CHANCE:
			crit_chance = new_value
		Stats.StatKey.CRIT_DAMAGE:
			crit_damage = new_value
		Stats.StatKey.LIFESTEAL:
			lifesteal = new_value
		Stats.StatKey.COOLDOWN_REDUCTION:
			cooldown_reduction = new_value
		Stats.StatKey.AREA_OF_EFFECT:
			area_of_effect = new_value
		Stats.StatKey.STATUS_POWER:
			status_power = new_value
		Stats.StatKey.BARRIER:
			barrier = new_value
		_:
			assert(false, "Unbekannter StatKey: %d" % stat_key)


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Negative Werte sind erlaubt (Flüche).
func validate() -> Array[String]:
	var problems: Array[String] = []
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var stat_value := get_value(stat_key)
		if not is_finite(stat_value):
			problems.append(
				(
					"%s: Wert ist keine endliche Zahl (%s)."
					% [Stats.get_key_name(stat_key), stat_value]
				)
			)
	return problems
