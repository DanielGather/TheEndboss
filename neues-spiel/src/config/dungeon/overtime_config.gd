class_name OvertimeConfig
extends Resource
## Die Druckphase (Overtime) eines Dungeons (`OvertimeConfig` in PRD_Dungeon_Skalierung 9): Ab
## einem Zeitpunkt wachsen Leben und Schaden neuer Gegner und die Credits des Directors
## exponentiell, bis jedes Build verliert. Gedacht für Endlos-Läufe: Es zählt dann, wie lange man
## überlebt. Es gibt eine globale Instanz (`DungeonContent.overtime`, ausgeschaltet); ein Dungeon
## schaltet sie per `OvertimeOverride` ein.

@export_group("Phase")
## Ist die Druckphase an?
@export var enabled: bool = false
## Ab dieser Laufzeit in Sekunden (mindestens 0) beginnt sie. Beispiel: 600 = nach 10 Minuten.
@export var start_at_sec: float = 600.0
## Hinweis im HUD beim Beginn.
@export var banner_text: String = "Die Dunkelheit erwacht …"

@export_group("Endlos")
## Gilt die Druckphase automatisch in Endlos-Dungeons (nur der Tod beendet den Lauf), auch wenn
## `enabled` aus ist? So wird es dort nach `start_at_sec` immer schwieriger.
@export var enabled_in_endless_dungeons: bool = true

@export_group("Kurven")
## Multiplikator auf das Leben neuer Gegner (Eingabe: Minuten seit Beginn der Phase). Beispiel:
## Exponentiell mit 1.6.
@export var hp: ScalingCurve
## Multiplikator auf den Schaden neuer Gegner (Eingabe: Minuten seit Beginn). Beispiel:
## Exponentiell mit 1.35.
@export var damage: ScalingCurve
## Multiplikator auf die Credit-Rate des Directors (Eingabe: Minuten seit Beginn). Beispiel:
## Exponentiell mit 1.3.
@export var credits: ScalingCurve


## Läuft die Phase bei dieser Laufzeit?
func is_active(elapsed_seconds: float) -> bool:
	return enabled and elapsed_seconds >= start_at_sec


## Der Faktor auf das Leben neuer Gegner bei dieser Laufzeit; 1 außerhalb der Phase.
func get_hp_multiplier(elapsed_seconds: float) -> float:
	return _evaluate(hp, elapsed_seconds)


## Der Faktor auf den Schaden neuer Gegner bei dieser Laufzeit; 1 außerhalb der Phase.
func get_damage_multiplier(elapsed_seconds: float) -> float:
	return _evaluate(damage, elapsed_seconds)


## Der Faktor auf die Credit-Rate bei dieser Laufzeit; 1 außerhalb der Phase.
func get_credits_multiplier(elapsed_seconds: float) -> float:
	return _evaluate(credits, elapsed_seconds)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_non_negative_problems("start_at_sec", start_at_sec))
	if banner_text.strip_edges().is_empty():
		problems.append("banner_text darf nicht leer sein.")
	for curve_name: String in ["hp", "damage", "credits"]:
		var curve: ScalingCurve = get(curve_name)
		if curve == null:
			problems.append("%s fehlt." % curve_name)
			continue
		for curve_problem in curve.validate():
			problems.append("%s: %s" % [curve_name, curve_problem])
	return problems


func _evaluate(curve: ScalingCurve, elapsed_seconds: float) -> float:
	if not is_active(elapsed_seconds):
		return 1.0
	return curve.evaluate((elapsed_seconds - start_at_sec) / RunEnemyScaling.SECONDS_PER_MINUTE)
