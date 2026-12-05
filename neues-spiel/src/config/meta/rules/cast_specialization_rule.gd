class_name CastSpecializationRule
extends PassiveRuleDef
## Meisterschaften am Werfen des Start-Zaubers (PRD Berufungen und Passivbaum 5.4): jeder n-te Wurf
## stärker, Krit-Chance bis zum nächsten Krit, EP-Kugeln verkürzen die laufende Abklingzeit, ein
## Geschoss ohne Treffer erstattet einen Teil der Abklingzeit. Den Zustand im Lauf führt
## `SpecializationCasting`. Jede Meisterschaft setzt nur ihre Zahl.

@export_group("Jeder n-te Wurf")
## Jeder so vielte Wurf macht mehr Schaden; 0 = aus. Beispiel: 5.
@export var every_nth_cast: int = 0
## So viel Prozent mehr Schaden macht dieser Wurf. Beispiel: 50.
@export var nth_cast_damage_percent: float = 0.0

@export_group("Geduld")
## So viele Punkte Krit-Chance (0,02 = 2 Punkte) gibt jeder Treffer des Start-Zaubers ohne Krit,
## bis zum nächsten Krit. Beispiel: 0,02.
@export var crit_chance_per_non_crit: float = 0.0

@export_group("EP-Kugeln")
## Jede eingesammelte EP-Kugel senkt die laufende Abklingzeit um so viel Prozent der vollen.
## Beispiel: 2.
@export var xp_orb_cooldown_percent: float = 0.0
## Höchstens so viele Kugeln je Sekunde zählen (mindestens 1). Beispiel: 5.
@export var xp_orb_max_per_s: int = 5

@export_group("Fehlschuss")
## Ein Geschoss, das nichts trifft, erstattet so viel Prozent der vollen Abklingzeit (höchstens
## einmal je Wurf). Beispiel: 30.
@export var miss_refund_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: CastSpecializationRule) -> void:
	if other.every_nth_cast > 0 and every_nth_cast == 0:
		every_nth_cast = other.every_nth_cast
	nth_cast_damage_percent += other.nth_cast_damage_percent
	crit_chance_per_non_crit += other.crit_chance_per_non_crit
	if other.xp_orb_cooldown_percent > 0.0:
		xp_orb_max_per_s = other.xp_orb_max_per_s
	xp_orb_cooldown_percent += other.xp_orb_cooldown_percent
	miss_refund_percent += other.miss_refund_percent


func validate() -> Array[String]:
	var problems: Array[String] = []
	if every_nth_cast < 0:
		problems.append("every_nth_cast darf nicht negativ sein (ist %d)." % every_nth_cast)
	if xp_orb_max_per_s < 1:
		problems.append("xp_orb_max_per_s muss mindestens 1 sein (ist %d)." % xp_orb_max_per_s)
	for value_name: String in ["nth_cast_damage_percent", "xp_orb_cooldown_percent"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"crit_chance_per_non_crit", crit_chance_per_non_crit, 0.0, 1.0
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("miss_refund_percent", miss_refund_percent, 0.0, 100.0)
	)
	return problems
