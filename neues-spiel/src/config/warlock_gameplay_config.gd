class_name WarlockGameplayConfig
extends Resource
## Alle Spielzahlen des Warlock (`WARLOCK_GAMEPLAY_CONFIG` in warlock.gameplay.config.ts in
## TheIdle): Leben, Bewegung, Phasen mit Wut und die Fähigkeiten, damit Balancing nie das
## Verhalten anfasst. Optik, Skalierung, Anker und Hitbox-Radius stehen in der
## `WarlockVisualConfig`. Jede Mechanik hat eine eigene Gruppe, die größeren als eigene Resource
## (Regel 8). Schaden, Tempo und Abklingzeit der *Spielfigur* stehen nicht hier: Sie kommen aus den
## Endwerten (Regel 9).

@export_group("Leben")
## Das volle Leben des Warlock. Referenzwert (maxHp): 100.
@export var max_hp: float = 100.0

@export_group("Bewegung")
## Wandern über die Fläche.
@export var movement: BossMovementConfig

@export_group("Telegraph")
## Ist das nächste Geschoss in so vielen Sekunden oder früher fällig, bremst der Boss und steht
## still, damit der Schuss lesbar ist. Referenzwert (telegraph.durationSeconds): 0.5.
@export var telegraph_duration_s: float = 0.5

@export_group("Phasen und Wut (Enrage)")
## Wann Phase 2 und die Wut beginnen und was die Wut ändert.
@export var phases: WarlockPhasesConfig

@export_group("Heilung bei Fehlschuss")
## Für jeden Feuerball, der die Arena verlässt, ohne zu treffen, heilt der Warlock so viel Prozent
## seines vollen Lebens. In jeder Phase wirksam. Referenzwert (missHeal.healPercentOfMaxHp): 2.
@export var miss_heal_percent_of_max_hp: float = 2.0

@export_group("Arkankugel")
## Die Arkankugel, der Standardangriff.
@export var arcane_orb: WarlockArcaneOrbConfig

@export_group("Feuerwand")
## Die Feuerwand.
@export var sweep_wall: WarlockSweepWallConfig

@export_group("Strahlenkreuz")
## Das Strahlenkreuz.
@export var rotating_beams: WarlockRotatingBeamsConfig

@export_group("Phase 1: Geschoss")
## Das Geschoss.
@export var bolt: WarlockBoltConfig

@export_group("Phase 2: Welle")
## Die Welle.
@export var wave: WarlockWaveConfig

@export_group("Phase 3: Feuersäulen")
## Die Feuersäulen.
@export var pillars: WarlockPillarsConfig


## Die drei Schwellen für `BossPhase`: Phase 1 gilt ab vollem Leben, Phase 3 ist die Wut.
func get_phase_thresholds() -> Array[HpThresholdPhase]:
	var thresholds: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, phases.phase2_hp_ratio),
		HpThresholdPhase.create(BossPhase.Phase.THREE, phases.enrage_hp_ratio),
	]
	return thresholds


## Prüft sich selbst und seine Teile (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_own_problems())
	problems.append_array(_find_part_problems())
	return problems


func _find_own_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(max_hp) or max_hp <= 0.0:
		problems.append("max_hp muss endlich und größer als 0 sein (ist %s)." % max_hp)
	if not is_finite(telegraph_duration_s) or telegraph_duration_s < 0.0:
		problems.append(
			(
				"telegraph_duration_s muss endlich und mindestens 0 sein (ist %s)."
				% telegraph_duration_s
			)
		)
	if (
		not is_finite(miss_heal_percent_of_max_hp)
		or miss_heal_percent_of_max_hp < 0.0
		or miss_heal_percent_of_max_hp > 100.0
	):
		problems.append(
			(
				"miss_heal_percent_of_max_hp muss zwischen 0 und 100 liegen (ist %s)."
				% miss_heal_percent_of_max_hp
			)
		)
	return problems


## Ein fehlender Teil ist ein Fehler, ein vorhandener nennt seine Probleme mit dem Namen davor.
func _find_part_problems() -> Array[String]:
	var problems: Array[String] = []
	if movement == null:
		problems.append("movement fehlt.")
	else:
		problems.append_array(_with_prefix("movement", movement.validate()))
	if phases == null:
		problems.append("phases fehlt.")
	else:
		problems.append_array(_with_prefix("phases", phases.validate()))
	if arcane_orb == null:
		problems.append("arcane_orb fehlt.")
	else:
		problems.append_array(_with_prefix("arcane_orb", arcane_orb.validate()))
	if sweep_wall == null:
		problems.append("sweep_wall fehlt.")
	else:
		problems.append_array(_with_prefix("sweep_wall", sweep_wall.validate()))
	if rotating_beams == null:
		problems.append("rotating_beams fehlt.")
	else:
		problems.append_array(_with_prefix("rotating_beams", rotating_beams.validate()))
	if bolt == null:
		problems.append("bolt fehlt.")
	else:
		problems.append_array(_with_prefix("bolt", bolt.validate()))
	if wave == null:
		problems.append("wave fehlt.")
	else:
		problems.append_array(_with_prefix("wave", wave.validate()))
	if pillars == null:
		problems.append("pillars fehlt.")
	else:
		problems.append_array(_with_prefix("pillars", pillars.validate()))
	return problems


func _with_prefix(part_name: String, part_problems: Array[String]) -> Array[String]:
	var prefixed: Array[String] = []
	for problem in part_problems:
		prefixed.append("%s: %s" % [part_name, problem])
	return prefixed
