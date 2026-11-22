class_name MeteorShowerConfig
extends Resource
## Die freischaltbare Fähigkeit "Meteorschauer": wiederkehrende, vorgewarnte Flächenschläge auf
## zufällige Positionen in Spielernähe (METEOR_SHOWER_CONFIG in meteorshower.config.ts in TheIdle).
## Jeder Aspekt hat seinen eigenen Abschnitt (Regel 8). **Schaden (Regel 9):** In der Referenz steht
## `baseDamage` als `STAT_RANGES.attackDamage.default * 1.5`; hier ist es ein Vielfaches des
## Basiswerts von `attack_damage` (`base_damage_factor`), damit der Schaden mit dem Charakterwert
## wächst.

@export_group("Upgrades")
## Tags, Lebensraub-Koeffizient und Zusatzprojektile dieser Fähigkeit.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Schaden")
## Grundschaden eines Meteors als Vielfaches des Basiswerts von `attack_damage` (größer als 0).
## Referenzwert (baseDamage): 1,5 mal der Basiswert.
@export var base_damage_factor: float = 1.5

@export_group("Zeit")
## Zeit zwischen zwei neuen Meteor-Spawns in Millisekunden, vor `cooldown_reduction`. Referenzwert
## (spawnIntervalMs): 2500.
@export var spawn_interval_ms: float = 2500.0
## Vorwarnzeit, bevor ein Meteor einschlägt, in Millisekunden. Referenzwert (warningDurationMs):
## 1500.
@export var warning_duration_ms: float = 1500.0
## Wie lange der Einschlag sichtbar und wirksam bleibt, danach wird er entfernt, in Millisekunden.
## Referenzwert (activeDurationMs): 200.
@export var active_duration_ms: float = 200.0

@export_group("Form")
## Einschlagsradius in Einheiten (wächst mit den Stufen des Meteorschauers). Referenzwert
## (radiusPx): 120.
@export var radius_px: float = 120.0
## Wie viele Meteore je Spawn-Zeitpunkt fallen, vor den Stufen des Meteorschauers (mindestens 1).
## Referenzwert (strikesPerSpawn): 2.
@export var strikes_per_spawn: int = 2
## Höchstens so viele Meteore gleichzeitig (Warnung und Einschlag zusammen); muss mindestens
## `strikes_per_spawn` sein. Referenzwert (maxConcurrentStrikes): 12.
@export var max_concurrent_strikes: int = 12

@export_group("Spawn-Bereich")
## Meteore fallen zufällig innerhalb dieses Radius um die Figur in Einheiten. Reicht er über die
## Weltgrenze hinaus, bleibt die Position trotzdem im sichtbaren Bereich (`MeteorSpawnPosition`).
## Referenzwert (radiusAroundPlayerPx): 1000.
@export var spawn_radius_around_player_px: float = 1000.0
## Wie stark sich zwei Meteor-Kreise höchstens überlappen dürfen, relativ zur Summe ihrer Radien
## (0 = gar nicht, 1 = dürfen übereinanderliegen); gilt gegenüber bestehenden Meteoren und innerhalb
## desselben Spawn-Schwungs. Referenzwert (maxOverlapFraction): 0.25.
@export_range(0.0, 1.0, 0.01) var max_overlap_fraction: float = 0.25

@export_group("Darstellung")
## Farbe der Warnung. Referenzwert (warningColor): 0xffaa00.
@export var warning_color: Color = Color8(0xff, 0xaa, 0x00)
## Farbe des Einschlags. Referenzwert (activeColor): 0xff2200.
@export var active_color: Color = Color8(0xff, 0x22, 0x00)
## Strichbreite des Warnrings in Einheiten (größer als 0). In der Referenz fest im Code
## (`width: 3` in MeteorShowerController.syncVisuals): 3.
@export var warning_line_width_px: float = 3.0
## Deckkraft des Warnrings, 0 bis 1. Im Code der Referenz: 0,7.
@export_range(0.0, 1.0, 0.01) var warning_alpha: float = 0.7
## Deckkraft der Einschlagsfläche, 0 bis 1. Im Code der Referenz: 0,55.
@export_range(0.0, 1.0, 0.01) var active_alpha: float = 0.55
## Das Aussehen aus Godot-Effekten: Füllung, Schatten, fallender Meteor, Einschlag, Brandfleck.
@export var visuals: MeteorShowerVisuals = MeteorShowerVisuals.new()


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	problems.append_array(
		ConfigChecks.find_positive_problems("base_damage_factor", base_damage_factor)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("spawn_interval_ms", spawn_interval_ms)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("warning_duration_ms", warning_duration_ms)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("active_duration_ms", active_duration_ms)
	)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems(
			"spawn_radius_around_player_px", spawn_radius_around_player_px
		)
	)
	if strikes_per_spawn < 1:
		problems.append("strikes_per_spawn muss mindestens 1 sein (ist %d)." % strikes_per_spawn)
	if max_concurrent_strikes < 1:
		problems.append(
			"max_concurrent_strikes muss mindestens 1 sein (ist %d)." % max_concurrent_strikes
		)
	elif max_concurrent_strikes < strikes_per_spawn:
		problems.append(
			(
				"max_concurrent_strikes (%d) ist kleiner als strikes_per_spawn (%d)."
				% [max_concurrent_strikes, strikes_per_spawn]
			)
		)
	problems.append_array(
		ConfigChecks.find_range_problems("max_overlap_fraction", max_overlap_fraction, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("warning_line_width_px", warning_line_width_px)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("warning_alpha", warning_alpha, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_range_problems("active_alpha", active_alpha, 0.0, 1.0))
	if visuals == null:
		problems.append("visuals fehlt.")
	else:
		for visuals_problem in visuals.validate():
			problems.append("visuals: %s" % visuals_problem)
	return problems
