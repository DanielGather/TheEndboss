class_name SoulHungerConfig
extends Resource
## Seelenhunger (PRD Boss3_Seelenhirte, Abschnitt 3.3): Jede Opferseele, die den Boss erreicht,
## gibt ihm dauerhaft einen Stapel. Je Stapel werden die Abklingzeiten seiner Angriffe kürzer (nicht
## der Takt der Opferseele selbst) und seine Knochenspeere schneller.

@export_group("Seelenhunger")
## Ist der Seelenhunger eingeschaltet? Aus: Angekommene Seelen heilen nur.
@export var enabled: bool = true
## Höchstens so viele Stapel.
@export var max_stacks: int = 5
## Faktor auf die Abklingzeiten je Stapel (0,92 = 8 % kürzer, multipliziert sich je Stapel).
@export var cooldown_multiplier_per_stack: float = 0.92
## Mehr Tempo des Knochenspeers je Stapel (0,08 = + 8 %, addiert sich je Stapel).
@export var spear_speed_bonus_per_stack: float = 0.08


## Der Faktor auf die Abklingzeiten bei so vielen Stapeln.
func get_cooldown_multiplier(stacks: int) -> float:
	return pow(cooldown_multiplier_per_stack, stacks)


## Der Faktor auf das Tempo des Knochenspeers bei so vielen Stapeln.
func get_spear_speed_multiplier(stacks: int) -> float:
	return 1.0 + spear_speed_bonus_per_stack * stacks


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_stacks < 0:
		problems.append("max_stacks muss mindestens 0 sein (ist %d)." % max_stacks)
	var multiplier := cooldown_multiplier_per_stack
	if not is_finite(multiplier) or multiplier <= 0.0 or multiplier > 1.0:
		problems.append(
			(
				"cooldown_multiplier_per_stack muss größer als 0 und höchstens 1 sein (ist %s)."
				% multiplier
			)
		)
	if not is_finite(spear_speed_bonus_per_stack) or spear_speed_bonus_per_stack < 0.0:
		problems.append(
			(
				"spear_speed_bonus_per_stack muss endlich und mindestens 0 sein (ist %s)."
				% spear_speed_bonus_per_stack
			)
		)
	return problems
