class_name WarlockGameplayConfig
extends Resource
## Alle Spielzahlen des Warlock (`WARLOCK_GAMEPLAY_CONFIG` in warlock.gameplay.config.ts in
## TheIdle): Leben, Bewegung, Wut und die drei Phasen mit ihren Fähigkeiten, damit Balancing nie das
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

@export_group("Wut (Enrage)")
## Ab Phase 3: schnellere Fähigkeiten und schnellere Bewegung.
@export var enrage: WarlockEnrageConfig

@export_group("Heilung bei Fehlschuss")
## Für jeden Feuerball, der die Arena verlässt, ohne zu treffen, heilt der Warlock so viel Prozent
## seines vollen Lebens. In jeder Phase wirksam. Referenzwert (missHeal.healPercentOfMaxHp): 2.
@export var miss_heal_percent_of_max_hp: float = 2.0

@export_group("Phase 1: Geschoss")
## Ab diesem Anteil des Lebens (1 = ganz oben) gilt Phase 1, bis die Schwelle der Phase 2 erreicht
## ist. Referenzwert (phase1.hpThreshold): 1.
@export var phase1_hp_threshold: float = 1.0
## Das Geschoss.
@export var bolt: WarlockBoltConfig

@export_group("Phase 2: Welle")
## Ab diesem Anteil des Lebens gilt Phase 2. Referenzwert (phase2.hpThreshold): 0.7.
@export var phase2_hp_threshold: float = 0.7
## Die Welle.
@export var wave: WarlockWaveConfig

@export_group("Phase 3: Feuersäulen")
## Ab diesem Anteil des Lebens gilt Phase 3 (Wut, Feuersäulen). Referenzwert (phase3.hpThreshold):
## 0.25.
@export var phase3_hp_threshold: float = 0.25
## Die Feuersäulen.
@export var pillars: WarlockPillarsConfig


## Die drei Schwellen für `BossPhase`.
func get_phase_thresholds() -> Array[HpThresholdPhase]:
	var thresholds: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, phase1_hp_threshold),
		HpThresholdPhase.create(BossPhase.Phase.TWO, phase2_hp_threshold),
		HpThresholdPhase.create(BossPhase.Phase.THREE, phase3_hp_threshold),
	]
	return thresholds


## Prüft sich selbst und seine Teile (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_own_problems())
	problems.append_array(_find_threshold_problems())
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


## Die Schwellen liegen zwischen 0 (ausgeschlossen) und 1 und fallen von Phase 1 zu Phase 3.
func _find_threshold_problems() -> Array[String]:
	var problems: Array[String] = []
	var thresholds: Dictionary[String, float] = {
		"phase1_hp_threshold": phase1_hp_threshold,
		"phase2_hp_threshold": phase2_hp_threshold,
		"phase3_hp_threshold": phase3_hp_threshold,
	}
	for threshold_name in thresholds:
		var threshold := thresholds[threshold_name]
		if is_nan(threshold) or threshold <= 0.0 or threshold > 1.0:
			problems.append(
				"%s muss größer als 0 und höchstens 1 sein (ist %s)." % [threshold_name, threshold]
			)
	if not (
		phase3_hp_threshold < phase2_hp_threshold and phase2_hp_threshold < phase1_hp_threshold
	):
		problems.append(
			(
				"Die Schwellen müssen von Phase 1 zu Phase 3 fallen (ist %s, %s, %s)."
				% [phase1_hp_threshold, phase2_hp_threshold, phase3_hp_threshold]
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
	if enrage == null:
		problems.append("enrage fehlt.")
	else:
		problems.append_array(_with_prefix("enrage", enrage.validate()))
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
