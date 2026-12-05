class_name EnemyScalingConfig
extends Resource
## Wie Gegnerwerte mit Stufe und Laufzeit wachsen (`EnemyScalingConfig` in
## PRD_Dungeon_Skalierung 6.1). Endwert = Basiswert x Stufen-Kurve x Zeit-Kurve, danach auf
## `limits` begrenzt (`EnemyStatScaler`). Es gibt eine globale Instanz (`DungeonContent.scaling`);
## Gegnertyp, Dungeon, Dungeon-Gegner und Stufe überschreiben einzelne Felder
## (`EnemyScalingOverride`, Reihenfolge in PRD 4). Wer die Kurven ändert, ändert sie hier.

@export_group("Kurven")
## Leben. Wirkt auf `hp`.
@export var hp: StatScaling
## Schaden. Wirkt auf Kontakt-, Pfeil- und Laserschaden.
@export var damage: StatScaling
## Lauftempo. Wirkt auf `move_speed_px` (Grenze: `limits.move_speed_px_max`).
@export var move_speed: StatScaling
## Angriffstempo. Größer als 1 = schneller: Die Abklingzeiten (Kontakt, Schuss, Laser-Pause) werden
## durch den Multiplikator geteilt (Grenze: `limits.attack_cooldown_ms_min`).
@export var attack_speed: StatScaling
## Geschosstempo. Wirkt auf die Pfeilgeschwindigkeit (Grenze: `limits.projectile_speed_px_max`).
@export var projectile_speed: StatScaling
## EXP-Belohnung. Standard: keine Skalierung, denn wer auf hohen Stufen schneller levelt, wird
## zusätzlich stärker.
@export var xp_reward: StatScaling

@export_group("Endlos")
## Gilt in Endlos-Dungeons (nur der Tod beendet den Lauf) die Skalierung über die Zeit immer wie
## hier eingestellt, auch wenn der Dungeon sie per Override abschaltet? So wird es dort mit jeder
## Minute schwieriger, ohne dass jeder Endlos-Dungeon es selbst einschalten muss.
@export var time_scaling_always_in_endless: bool = true

@export_group("Elemente")
## Ab dieser Dungeon-Stufe wächst jede positive Resistenz der Gegner (mindestens 1; PRD Elemente
## und Zustände 5.1). Beispiel: 5 = Stufe 5 gibt den ersten Zuschlag.
@export var resistance_start_tier: int = 5
## Prozentpunkte Resistenz mehr je Stufe ab `resistance_start_tier` (mindestens 0). Schwächen und
## Werte von 0 wachsen nicht. Beispiel: 5 = Stufe 5 gibt +5, Stufe 6 +10.
@export var resistance_per_tier_percent: float = 5.0
## Höchste Resistenz nach Grundwert, Stufe und Elite zusammen, in Prozent (0 bis unter 100).
## Beispiel: 75 = ein Treffer kommt immer mit mindestens einem Viertel an.
@export var resistance_cap_percent: float = 75.0

@export_group("Grenzen")
## Die harten Grenzen nach allen Multiplikatoren.
@export var limits: EnemyScalingLimits


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var named_scalings: Dictionary[String, StatScaling] = {
		"hp": hp,
		"damage": damage,
		"move_speed": move_speed,
		"attack_speed": attack_speed,
		"projectile_speed": projectile_speed,
		"xp_reward": xp_reward,
	}
	for scaling_name in named_scalings:
		var scaling := named_scalings[scaling_name]
		if scaling == null:
			problems.append("%s fehlt." % scaling_name)
			continue
		for scaling_problem in scaling.validate():
			problems.append("%s: %s" % [scaling_name, scaling_problem])

	problems.append_array(_find_element_problems())
	if limits == null:
		problems.append("limits fehlt.")
		return problems
	for limit_problem in limits.validate():
		problems.append("limits: %s" % limit_problem)
	return problems


func _find_element_problems() -> Array[String]:
	var problems: Array[String] = []
	if resistance_start_tier < 1:
		problems.append(
			"resistance_start_tier muss mindestens 1 sein (ist %d)." % resistance_start_tier
		)
	if not is_finite(resistance_per_tier_percent) or resistance_per_tier_percent < 0.0:
		problems.append(
			(
				"resistance_per_tier_percent muss endlich und mindestens 0 sein (ist %s)."
				% resistance_per_tier_percent
			)
		)
	if (
		not is_finite(resistance_cap_percent)
		or resistance_cap_percent < 0.0
		or resistance_cap_percent >= 100.0
	):
		problems.append(
			(
				"resistance_cap_percent muss mindestens 0 und kleiner als 100 sein (ist %s)."
				% resistance_cap_percent
			)
		)
	return problems
