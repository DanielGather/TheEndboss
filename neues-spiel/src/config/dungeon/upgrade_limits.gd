class_name UpgradeLimits
extends Resource
## Die Grenzen der Level-up-Upgrades im Lauf (`leveling.limits` in PRD_Dungeon_Skalierung 12):
## Ohne sie wirkt zum Beispiel "Schnellere Zauber" bei jeder Wahl noch einmal multiplikativ, und
## fünf Wahlen ergeben ein Vielfaches an Schaden, das keine Gegnerkurve auffängt. Die Grenzen
## gelten nach allen Wahlen. Wie oft eine einzelne Option wählbar ist, steht an der Option selbst
## (`AbilityUpgradeOption.max_picks_per_run`). Die Zahl zusätzlicher Geschosse hat keine Grenze mehr
## (PRD Barriere/Schwarzglut/Verderben 6.3, Daniel).

@export_group("Abklingzeit")
## Kleinster Faktor, auf den die Upgrades die Abklingzeit zusammen senken, von 0 (ausgeschlossen)
## bis 1. Beispiel: 0.25 = die Abklingzeit sinkt im Lauf nie unter 25 % des Werts beim Betreten.
@export_range(0.0, 1.0, 0.01) var min_cooldown_multiplier: float = 0.25

@export_group("Schaden")
## Auf weniger als diesen Anteil senken Abzüge (Preise von Runen und Knoten) den Schaden einer
## Fähigkeit nie (über 0, höchstens 1). Beispiel: 0,1 = es bleiben immer 10 %.
@export_range(0.01, 1.0, 0.01) var min_damage_factor: float = 0.1
## Höchster Faktor des Topfs „mehr Schaden“ (PRD Karten, Builds und Entwicklungen 4.7), mindestens
## 1. Beispiel: 3 = alle Mehr-Boni zusammen höchstens dreifacher Schaden.
@export var max_more_damage_factor: float = 3.0

@export_group("Fläche")
## Auf weniger als diesen Anteil senken Abzüge (Radius-Preise der Runen) den Radius einer Fläche nie
## (über 0, höchstens 1); der Wirkungsbereich kommt danach dazu. Beispiel: 0,4 = höchstens −60 %.
@export_range(0.01, 1.0, 0.01) var min_area_factor: float = 0.4


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if (
		not is_finite(min_cooldown_multiplier)
		or min_cooldown_multiplier <= 0.0
		or min_cooldown_multiplier > 1.0
	):
		problems.append(
			(
				"min_cooldown_multiplier muss größer als 0 und höchstens 1 sein (ist %s)."
				% min_cooldown_multiplier
			)
		)
	if not is_finite(min_damage_factor) or min_damage_factor <= 0.0 or min_damage_factor > 1.0:
		problems.append(
			"min_damage_factor muss größer als 0 und höchstens 1 sein (ist %s)." % min_damage_factor
		)
	if not is_finite(max_more_damage_factor) or max_more_damage_factor < 1.0:
		problems.append(
			"max_more_damage_factor muss mindestens 1 sein (ist %s)." % max_more_damage_factor
		)
	if not is_finite(min_area_factor) or min_area_factor <= 0.0 or min_area_factor > 1.0:
		problems.append(
			"min_area_factor muss größer als 0 und höchstens 1 sein (ist %s)." % min_area_factor
		)
	return problems
