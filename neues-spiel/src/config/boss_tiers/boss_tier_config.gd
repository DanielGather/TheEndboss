class_name BossTierConfig
extends Resource
## Die Stufen eines Bosses (PRD Balancing-Leiter 7): je Stufe die festen Affixe, dazu Kurven für
## Leben, Schaden und Tempo über die Stufe und die Zielstärke von Stufe 1. Stufe 1 mit Kurven, die
## dort 1 ergeben, und ohne Affix ist der Kampf wie bisher. Eine Instanz je Boss
## (`BossEncounterConfig.tiers`).

@export_group("Stufen")
## Die Stufen, Index 0 = Stufe 1 (mindestens eine). Beispiel: 4 Stufen, ab Stufe 2 je ein Affix
## mehr.
@export var tiers: Array[BossTierDef] = []

@export_group("Bedingungen")
## IDs der Affixe, die man vor dem Kampf zuschalten kann (PRD Boss-Bedingungen), in der Reihenfolge
## der Anzeige. Beispiel: ["armored", "furious"].
@export var condition_ids: PackedStringArray = PackedStringArray()

@export_group("Kurven")
## Faktor auf das Leben von Boss und Zielen über die Stufe (Eingabe: Stufe - 1). Beispiel:
## exponentiell 1,15.
@export var hp_curve: ScalingCurve
## Faktor auf den Schaden aller Angriffe und Mechaniken (Eingabe: Stufe - 1). Beispiel: exponentiell
## 1,08.
@export var damage_curve: ScalingCurve
## Faktor auf das Tempo des Bosses (Eingabe: Stufe - 1), linear und gedeckelt, damit Ausweichen
## spielbar bleibt. Beispiel: linear 0,03 je Stufe, höchstens 1,2.
@export var speed_curve: ScalingCurve

@export_group("Zielstärke")
## Die Spielerstärke (Power), mit der Stufe 1 "angemessen" ist (größer als 0). Höhere Stufen
## rechnen Kurven und Affix-Gewichte darauf. Beispiel: 150.
@export var base_recommended_power: float = 100.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Affixe im Pool stehen, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if tiers.is_empty():
		problems.append("tiers braucht mindestens eine Stufe.")
	for tier_index in tiers.size():
		if tiers[tier_index] == null:
			problems.append("tiers[%d] fehlt." % tier_index)
			continue
		for tier_problem in tiers[tier_index].validate():
			problems.append("Stufe %d: %s" % [tier_index + 1, tier_problem])
	var seen_ids: Dictionary[String, bool] = {}
	for condition_id in condition_ids:
		if seen_ids.has(condition_id):
			problems.append('condition_ids: "%s" steht doppelt.' % condition_id)
		seen_ids[condition_id] = true
	var curves: Dictionary[String, ScalingCurve] = {
		"hp_curve": hp_curve, "damage_curve": damage_curve, "speed_curve": speed_curve
	}
	for curve_name in curves:
		if curves[curve_name] == null:
			problems.append("%s fehlt." % curve_name)
			continue
		for curve_problem in curves[curve_name].validate():
			problems.append("%s: %s" % [curve_name, curve_problem])
	problems.append_array(
		ConfigChecks.find_positive_problems("base_recommended_power", base_recommended_power)
	)
	return problems


## Wie viele Stufen der Boss hat.
func get_tier_count() -> int:
	return tiers.size()


## Die Stufe (ab 1), oder null außerhalb.
func get_tier(tier: int) -> BossTierDef:
	if tier < 1 or tier > tiers.size():
		return null
	return tiers[tier - 1]
