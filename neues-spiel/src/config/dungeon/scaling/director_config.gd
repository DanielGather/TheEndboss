class_name DirectorConfig
extends Resource
## Die Einstellungen des Wellen-Directors (`DirectorConfig` in PRD_Dungeon_Skalierung 7.2): Er
## sammelt laufend Credits und gibt sie für Gegner aus dem Pool des Dungeons aus. In Etappe 1
## gibt es die Config und ihre Auflösung (`DungeonValueResolver`); den Director selbst baut
## PRD-Schritt 5. Es gibt eine globale Instanz (`DungeonContent.director`); Dungeon und Stufe
## überschreiben einzelne Felder (`DirectorOverride`).

## Die Seiten der Welt als Bits von `spawn_sides`.
enum Side {
	TOP = 1,
	BOTTOM = 2,
	LEFT = 4,
	RIGHT = 8,
}

## Alle vier Seiten (Oben, Unten, Links, Rechts).
const ALL_SIDES: int = 15

@export_group("Schalter")
## Ist der Director an? Aus = der Dungeon spawnt nur seine festen Wellen.
@export var enabled: bool = true

@export_group("Takt")
## Wie oft der Director einkaufen darf, in Millisekunden (größer als 0). Beispiel: 500 = zweimal
## pro Sekunde.
@export var tick_ms: float = 500.0
## Schonfrist am Anfang des Laufs, in Sekunden (mindestens 0). Beispiel: 2.
@export var start_delay_sec: float = 2.0

@export_group("Credits")
## Credits auf dem Konto beim Start (mindestens 0). Beispiel: 5 = genug für fünf Nahkämpfer zu je 1.
@export var starting_credits: float = 5.0
## Credits pro Sekunde auf Stufe 1 und in Minute 0 (mindestens 0). Beispiel: 1.2.
@export var base_credits_per_sec: float = 1.2
## Multiplikator der Credit-Rate je Stufe (Eingabe: Stufe - 1). Beispiel: Linear mit 0.03 = +3 % je
## Stufe. Bewusst klein: Die Schwierigkeit wächst über die Gegnerwerte, nicht doppelt. Ohne
## Obergrenze, damit endlose Dungeons auf jeder Stufe mehr Gegner bringen (Wunsch von Daniel vom
## 21.11.2026).
@export var credits_per_tier: ScalingCurve
## Multiplikator der Credit-Rate je Laufzeit (Eingabe: Minuten). Beispiel: Linear mit 0.35 = +35 %
## je Minute.
@export var credits_per_minute: ScalingCurve
## Obergrenze des Kontos in Credits (größer als 0). Verhindert einen Riesen-Spawn nach einer Phase
## ohne Käufe. Beispiel: 60.
@export var max_banked_credits: float = 60.0

@export_group("Spawns")
## Wie viele Spawn-Vorgänge pro Tick höchstens (mindestens 1): Schutz für Leistung und Fairness.
## Beispiel: 4.
@export var max_spawns_per_tick: int = 4
## An welchen Seiten der Welt Gegner erscheinen dürfen (mindestens eine). Beispiel: alle vier.
@export_flags("Oben:1", "Unten:2", "Links:4", "Rechts:8") var spawn_sides: int = ALL_SIDES
## Streuung der Gegner eines Packs um den Spawnpunkt, in Einheiten (mindestens 0). Beispiel: 60.
@export var pack_spread_px: float = 60.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("tick_ms", tick_ms))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("start_delay_sec", start_delay_sec)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("starting_credits", starting_credits)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("base_credits_per_sec", base_credits_per_sec)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("max_banked_credits", max_banked_credits)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("pack_spread_px", pack_spread_px))
	if max_spawns_per_tick < 1:
		problems.append(
			"max_spawns_per_tick muss mindestens 1 sein (ist %d)." % max_spawns_per_tick
		)
	if spawn_sides <= 0 or spawn_sides > ALL_SIDES:
		problems.append("spawn_sides braucht mindestens eine Seite (ist %d)." % spawn_sides)
	for curve_name: String in ["credits_per_tier", "credits_per_minute"]:
		var curve: ScalingCurve = get(curve_name)
		if curve == null:
			problems.append("%s fehlt." % curve_name)
			continue
		for curve_problem in curve.validate():
			problems.append("%s: %s" % [curve_name, curve_problem])
	return problems
