class_name ShieldEffect
extends AffixEffect
## Der Affix "Geschützt" (`shield` in PRD_Dungeon_Skalierung 8.2): Der Elite hat ein Schild, das
## Schaden vor seinem Leben abfängt und sich nach einer Pause ohne Treffer wieder füllt. Sichtbar
## als Bogen um den Gegner, der sich mit dem Schild leert.

@export_group("Schild")
## Größe des Schilds als Anteil des Lebens beim Spawnen (größer als 0). Beispiel: 0.5 = 50 %.
@export var shield_percent_of_hp: float = 0.5
## Pause ohne Treffer, bevor das Schild sich füllt, in Millisekunden (mindestens 0). Beispiel: 3000.
@export var regen_delay_ms: float = 3000.0
## Wie schnell es sich füllt, als Anteil des Maximums pro Sekunde (mindestens 0). Beispiel: 0.2 =
## 20 % pro Sekunde.
@export var regen_percent_per_sec: float = 0.2

@export_group("Darstellung")
## Abstand des Schildbogens zum Ring des Elites in Einheiten (mindestens 0). Beispiel: 5.
@export var bar_gap_px: float = 5.0
## Breite des Schildbogens in Einheiten (größer als 0). Beispiel: 4.
@export var bar_width_px: float = 4.0
## Wie viele Segmente der volle Bogen hat (mindestens 8). Beispiel: 32.
@export var arc_points: int = 32


func create_runtime(enemy_hp: float, affix_color: Color) -> AffixRuntime:
	return ShieldRuntime.create(self, enemy_hp, affix_color)


func get_description_values() -> Dictionary[String, String]:
	return {"prozent": UpgradeStrengthTexts.format_number(shield_percent_of_hp * 100.0)}


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("shield_percent_of_hp", shield_percent_of_hp)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("regen_delay_ms", regen_delay_ms))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("regen_percent_per_sec", regen_percent_per_sec)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("bar_gap_px", bar_gap_px))
	problems.append_array(ConfigChecks.find_positive_problems("bar_width_px", bar_width_px))
	if arc_points < 8:
		problems.append("arc_points muss mindestens 8 sein (ist %d)." % arc_points)
	return problems
