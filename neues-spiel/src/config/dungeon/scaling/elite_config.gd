class_name EliteConfig
extends Resource
## Wann und wie stark Elite-Gegner auftreten (`EliteConfig` in PRD_Dungeon_Skalierung 8.1). Die
## Wahrscheinlichkeit ist `min(max_chance, base_chance x Stufen-Kurve x Zeit-Kurve)`. In Etappe 1
## gibt es die Config und ihre Auflösung (`DungeonValueResolver`); den Elite-Wurf baut
## PRD-Schritt 9. Es gibt eine globale Instanz (`DungeonContent.elite`); Dungeon und Stufe
## überschreiben einzelne Felder (`EliteOverride`).

@export_group("Schalter")
## Gibt es Elites?
@export var enabled: bool = true
## Vor dieser Stufe gibt es keine Elites (mindestens 1). Beispiel: 1 = von Anfang an.
@export var min_tier_for_elites: int = 1

@export_group("Wahrscheinlichkeit")
## Grundwahrscheinlichkeit auf Stufe 1 und in Minute 0, von 0 bis 1. Beispiel: 0.02 = 2 %.
@export_range(0.0, 1.0, 0.001) var base_chance: float = 0.02
## Multiplikator der Wahrscheinlichkeit je Stufe (Eingabe: Stufe - 1). Beispiel: Linear mit 0.10 =
## +10 % je Stufe.
@export var chance_per_tier: ScalingCurve
## Multiplikator der Wahrscheinlichkeit je Laufzeit (Eingabe: Minuten). Beispiel: Linear mit 0.25 =
## +25 % je Minute.
@export var chance_per_minute: ScalingCurve
## Harte Obergrenze der Wahrscheinlichkeit, von 0 bis 1. Beispiel: 0.35 = höchstens jeder dritte.
@export_range(0.0, 1.0, 0.001) var max_chance: float = 0.35

@export_group("Kosten")
## Ein Elite kostet so viel mal seine normalen Spawn-Credits (größer als 0). Beispiel: 4.
@export var cost_multiplier: float = 4.0

@export_group("Stärke")
## Multiplikatoren für Leben, Schaden, Größe und EXP.
@export var multipliers: EliteMultipliers
## Wie viele Affixe je Stufe (mindestens ein Eintrag, einer ab Stufe 1).
@export var affix_count: Array[EliteAffixCount] = []

@export_group("Darstellung")
## Umriss und Leuchten.
@export var visual: EliteVisualConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_tier_for_elites < 1:
		problems.append(
			"min_tier_for_elites muss mindestens 1 sein (ist %d)." % min_tier_for_elites
		)
	problems.append_array(ConfigChecks.find_range_problems("base_chance", base_chance, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_range_problems("max_chance", max_chance, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_positive_problems("cost_multiplier", cost_multiplier))
	for curve_name: String in ["chance_per_tier", "chance_per_minute"]:
		var curve: ScalingCurve = get(curve_name)
		if curve == null:
			problems.append("%s fehlt." % curve_name)
			continue
		for curve_problem in curve.validate():
			problems.append("%s: %s" % [curve_name, curve_problem])
	if multipliers == null:
		problems.append("multipliers fehlt.")
	else:
		for multiplier_problem in multipliers.validate():
			problems.append("multipliers: %s" % multiplier_problem)
	problems.append_array(_find_affix_count_problems())
	if visual == null:
		problems.append("visual fehlt.")
	else:
		for visual_problem in visual.validate():
			problems.append("visual: %s" % visual_problem)
	return problems


func _find_affix_count_problems() -> Array[String]:
	var problems: Array[String] = []
	var has_entry_from_first_tier := false
	for entry_index in affix_count.size():
		var entry := affix_count[entry_index]
		if entry == null:
			problems.append("affix_count[%d] fehlt." % entry_index)
			continue
		has_entry_from_first_tier = has_entry_from_first_tier or entry.from_tier == 1
		for entry_problem in entry.validate():
			problems.append("affix_count[%d]: %s" % [entry_index, entry_problem])
	if not has_entry_from_first_tier:
		problems.append("affix_count braucht einen Eintrag ab Stufe 1.")
	return problems
