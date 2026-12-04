class_name SupportRuneDef
extends Resource
## Eine Unterstützungs-Rune (PRD Stäbe/Runen/Passivbaum 5.4): Sie verändert, wie die Fertigkeit im
## Stab wirkt. Ihre Wirkung je Stufe besteht aus den vorhandenen `AbilityUpgradeEffect`-Klassen;
## der Preis (weniger Schaden, längere Abklingzeit) steht getrennt davon, damit eine
## Stabeigenschaft ihn erlassen und die Oberfläche ihn nennen kann.

@export_group("Anzeige")
## Stabile Kennung, z. B. &"pierce". Nicht umbenennen (Spielstand).
@export var id: StringName = &""
## Name der Rune in der Oberfläche.
@export var display_name: String = ""
## Erklärung für den Spieler, ohne Zahlen (die nennt die Oberfläche je Stufe aus den Effekten).
@export_multiline var description: String = ""
## Akzentfarbe (Regel 14).
@export var accent_color: Color = Color.WHITE

@export_group("Passt zu")
## Die Fertigkeit braucht alle diese Tags. 0 = passt zu jeder.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var required_tags: int = 0

@export_group("Wirkung je Stufe")
## Die Wirkung je Stufe (Index 0 = Stufe 1), ohne den Preis. Genau so viele Einträge wie
## `RuneConfig.max_effective_level` (die wirkende Stufe kann über der des Items liegen); mehrere
## Effekte einer Stufe stehen in einem `CombinedUpgradeEffect`.
@export var effects_by_level: Array[AbilityUpgradeEffect] = []

@export_group("Preis je Stufe")
## Abzug vom Schaden der Fertigkeit in Prozent je Stufe (0 bis unter 100, 0 = kein Preis).
## Beispiel: [30, 40, 30, 20, 10, 0].
@export var damage_cost_percent_by_level: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Aufschlag auf die Abklingzeit der Fertigkeit in Prozent je Stufe (ab 0). Beispiel:
## [15, 20, 25, 30, 35, 40].
@export var cooldown_cost_percent_by_level: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

@export_group("Spielerstärke")
## Nur für die Spielerstärke: Faktor auf den Schaden pro Sekunde je Stufe, in der Simulation
## gemessen (PRD 9.2). 1 = die Rune ändert die Stärke nicht. Stufe 4 bis 6 tragen vorerst den Wert
## von Stufe 3. Beispiel: [1.1, 1.18, 1.28, 1.28, 1.28, 1.28].
@export var power_dps_factor_by_level: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]


## Passt die Rune zu einer Fertigkeit mit diesen Tags (`AbilityTag`-Bitfeld)?
func fits_tags(ability_tags: int) -> bool:
	return (ability_tags & required_tags) == required_tags


## Die Wirkung dieser Stufe (1 = erste), ohne den Preis.
func get_effect(level: int) -> AbilityUpgradeEffect:
	return effects_by_level[level - 1]


func get_damage_cost_percent(level: int) -> float:
	return damage_cost_percent_by_level[level - 1]


func get_cooldown_cost_percent(level: int) -> float:
	return cooldown_cost_percent_by_level[level - 1]


func get_power_dps_factor(level: int) -> float:
	return power_dps_factor_by_level[level - 1]


## Prüft sich selbst (Regel 8) für `level_count` Stufen (`RuneConfig.max_effective_level`).
## Leere Liste = gültig.
func validate(level_count: int) -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	var level_lists: Dictionary[String, int] = {
		"effects_by_level": effects_by_level.size(),
		"damage_cost_percent_by_level": damage_cost_percent_by_level.size(),
		"cooldown_cost_percent_by_level": cooldown_cost_percent_by_level.size(),
		"power_dps_factor_by_level": power_dps_factor_by_level.size(),
	}
	for list_name in level_lists:
		if level_lists[list_name] != level_count:
			problems.append(
				(
					"%s braucht %d Einträge (hat %d)."
					% [list_name, level_count, level_lists[list_name]]
				)
			)
	for level_index in effects_by_level.size():
		var effect := effects_by_level[level_index]
		if effect == null:
			problems.append("effects_by_level[%d] fehlt." % level_index)
			continue
		for effect_problem in effect.validate():
			problems.append("effects_by_level[%d]: %s" % [level_index, effect_problem])
	for level_index in damage_cost_percent_by_level.size():
		var damage_cost := damage_cost_percent_by_level[level_index]
		if damage_cost < 0.0 or damage_cost >= 100.0:
			problems.append(
				"damage_cost_percent_by_level[%d] muss von 0 bis unter 100 liegen." % level_index
			)
	for level_index in cooldown_cost_percent_by_level.size():
		if cooldown_cost_percent_by_level[level_index] < 0.0:
			problems.append(
				"cooldown_cost_percent_by_level[%d] darf nicht negativ sein." % level_index
			)
	for level_index in power_dps_factor_by_level.size():
		if power_dps_factor_by_level[level_index] <= 0.0:
			problems.append("power_dps_factor_by_level[%d] muss über 0 liegen." % level_index)
	return problems
