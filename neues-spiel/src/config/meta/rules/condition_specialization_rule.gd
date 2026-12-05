class_name ConditionSpecializationRule
extends PassiveRuleDef
## Meisterschaften an Zuständen (PRD Berufungen und Passivbaum 5.4): Zustände halten länger (alle,
## auf die Grunddauer), Krits und Treffer gegen Elite und Bosse legen ihren Zustand mit mehr
## Zustandsstärke auf, Brand-Takte lösen vollen Lebensraub aus. Jede Meisterschaft setzt nur ihre
## Zahl. Im Dungeon und im Boss-Kampf.

@export_group("Dauer")
## So viel Prozent länger halten alle Zustände (Brand, Schock, Einfrieren, Spröde), nach den
## übrigen Zuschlägen auf die Dauer. Beispiel: 30.
@export var duration_bonus_percent: float = 0.0

@export_group("Zustandsstärke")
## So viel mehr Zustandsstärke hat der Zustand eines kritischen Treffers (0,5 = +50 %).
## Beispiel: 0,5.
@export var crit_status_power_bonus: float = 0.0
## So viel mehr Zustandsstärke hat der Zustand eines Treffers gegen Elite und Bosse (0,25 = +25 %).
## Beispiel: 0,25.
@export var strong_target_status_power_bonus: float = 0.0

@export_group("Lebensraub")
## Lösen Brand-Takte vollen Lebensraub aus (statt des Anteils aus der `StatusEffectConfig`)?
@export var burn_full_lifesteal: bool = false


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: ConditionSpecializationRule) -> void:
	duration_bonus_percent += other.duration_bonus_percent
	crit_status_power_bonus += other.crit_status_power_bonus
	strong_target_status_power_bonus += other.strong_target_status_power_bonus
	burn_full_lifesteal = burn_full_lifesteal or other.burn_full_lifesteal


## Zusätzliche Zustandsstärke für den Zustand eines Treffers (ein Krit oder nicht, gegen Elite oder
## Boss oder nicht).
func get_extra_status_power(is_crit: bool, is_strong_target: bool) -> float:
	var extra := crit_status_power_bonus if is_crit else 0.0
	if is_strong_target:
		extra += strong_target_status_power_bonus
	return extra


## Längere Dauer und voller Lebensraub des Brands am Zustand, den ein Treffer gleich auflegt.
func boost_status(status: StatusParams) -> void:
	if duration_bonus_percent > 0.0:
		status.extend_duration(1.0 + duration_bonus_percent / 100.0)
	if burn_full_lifesteal and status.element == Element.Kind.FIRE:
		status.lifesteal_coefficient = 1.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems(
		"duration_bonus_percent", duration_bonus_percent
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("crit_status_power_bonus", crit_status_power_bonus)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"strong_target_status_power_bonus", strong_target_status_power_bonus
		)
	)
	return problems
