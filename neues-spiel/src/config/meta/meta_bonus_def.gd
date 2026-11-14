class_name MetaBonusDef
extends Resource
## Ein Bonus, auf den Meilenstein-Punkte verteilt werden (PRD Account-Meilensteine 4.3): ein
## Charakterwert und wie viel ein Punkt ihm flach hinzufügt. Er wirkt wie ein flacher Bonus der
## Ausrüstung (im Dungeon also gewichtet).

## Der Charakterwert, den der Bonus erhöht. Lebensraub und Abklingzeit sind nicht erlaubt (PRD 4.3).
@export var stat: Stats.StatKey = Stats.StatKey.ATTACK_DAMAGE
## Name in der Liste. Beispiel: "Angriffsschaden".
@export var display_name: String = ""
## Symbol vor dem Namen (ein Emoji wie bei Fähigkeiten und Talenten). Beispiel: "⚔️".
@export var icon: String = ""
## So viel fügt EIN Punkt dem Wert flach hinzu (größer als 0), in der Einheit des Werts. Beispiel:
## 0,1 = +0,1 Angriffsschaden; bei Krit-Chance 0,002 = +0,2 %.
@export var value_per_point: float = 0.1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if icon.is_empty():
		problems.append("icon fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("value_per_point", value_per_point))
	if stat == Stats.StatKey.LIFESTEAL or stat == Stats.StatKey.COOLDOWN_REDUCTION:
		problems.append(
			"stat %s ist im Bonus-Pool nicht erlaubt (PRD 4.3)." % Stats.get_key_name(stat)
		)
	return problems
