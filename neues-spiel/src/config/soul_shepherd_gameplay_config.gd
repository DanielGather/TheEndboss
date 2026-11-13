class_name SoulShepherdGameplayConfig
extends Resource
## Alle Spielwerte des Seelenhirten, des dritten Bosses (PRD Boss3_Seelenhirte, Abschnitt 11):
## Leben, Phasen, Bewegung, Hitbox, Skalierung mit der Ausrüstung und je Mechanik eine eigene
## Resource. Die Optik steht in der `SoulShepherdVisualConfig`. Werte, die das PRD nicht nennt
## (Reichweite und Optik des Knochenspeers, Bewegung außer dem Tempo), sind die des Warlock.

@export_group("Leben")
## Leben des Bosses. Fest: Ausrüstung verkürzt den Kampf, statt den Boss zu stärken.
@export var max_hp: float = 300.0

@export_group("Phasen")
## Lebensanteil, bei dem Phase 2 („Die Fessel“) beginnt (später mit Seelenernte I).
@export var harvest_one_hp_ratio: float = 0.7
## Lebensanteil, bei dem Phase 3 („Der Hunger“) beginnt (später mit Seelenernte II).
@export var harvest_two_hp_ratio: float = 0.4

@export_group("Bewegung")
## Wie der Boss durch die Arena wandert (Tempo 140).
@export var movement: BossMovementConfig
## Bleibt der Boss stehen, solange ein Portal offen ist oder eine Opferseele lebt („er ruft sie“)?
## Er greift weiter an. Das garantiert die Flugzeit der Seele.
@export var stops_while_soul_alive: bool = true

@export_group("Hitbox")
## Radius des Kollisionskreises (Feuerball und Kontakt). Die Sense zählt nicht dazu.
@export var hitbox_radius: float = 55.0

@export_group("Takt")
## Mindestabstand zwischen Seelenflut und Knochengefängnis in Sekunden: Nach dem Beginn der einen
## (Ansage oder Warnstreifen) wartet die andere so lange. 0 = keine Regel.
@export var min_gap_between_big_mechanics_s: float = 3.0

@export_group("Schaffbarkeit")
## So viel länger als die reine Schusszeit der Figur ohne Ausrüstung muss jedes Zeitfenster
## mindestens sein (`SoulShepherdFeasibility`, mindestens 1).
@export var required_time_margin: float = 1.5

@export_group("Skalierung mit Ausrüstung")
## Ziele, Schaden und Heilung je nach Ausrüstung der Figur.
@export var scaling: SoulShepherdScalingConfig

@export_group("Mechaniken")
## Der Knochenspeer je Phase (Index 0 = Phase 1); jede Config gilt nur in ihrer Phase.
@export var bone_spear: Array[WarlockArcaneOrbConfig] = []
## Das Grabfeld unter der Figur.
@export var grave_field: GraveFieldConfig
## Die Opferseele, die zum Boss fliegt.
@export var sacrifice_soul: SacrificeSoulConfig
## Der Seelenhunger, den angekommene Seelen geben.
@export var soul_hunger: SoulHungerConfig
## Die Seelenernte bei 70 % und 40 % Leben.
@export var soul_harvest: SoulHarvestConfig
## Das Knochengefängnis um die Figur (ab Phase 2).
@export var bone_cage: BoneCageConfig
## Der Schildträger, der den Boss abschirmt (ab Phase 2).
@export var shield_bearer: ShieldBearerConfig
## Die Seelenflut (der Baustein der Feuerwand, ab Phase 3 und einmal in Ernte II); Schaden wächst
## mit dem Leben der Figur.
@export var soul_flood: WarlockSweepWallConfig
## Der Berserker, das Zeitlimit des Kampfes.
@export var berserk: BerserkConfig


## Die Schwellen der drei Phasen für `BossPhase`.
func get_phase_thresholds() -> Array[HpThresholdPhase]:
	var thresholds: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, harvest_one_hp_ratio),
		HpThresholdPhase.create(BossPhase.Phase.THREE, harvest_two_hp_ratio),
	]
	return thresholds


## Prüft sich selbst und seine Teile (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(max_hp) or max_hp <= 0.0:
		problems.append("max_hp muss endlich und größer als 0 sein (ist %s)." % max_hp)
	if not is_finite(hitbox_radius) or hitbox_radius <= 0.0:
		problems.append(
			"hitbox_radius muss endlich und größer als 0 sein (ist %s)." % hitbox_radius
		)
	if not (0.0 < harvest_two_hp_ratio and harvest_two_hp_ratio < harvest_one_hp_ratio):
		problems.append(
			(
				"harvest_two_hp_ratio muss größer als 0 und kleiner als harvest_one_hp_ratio sein"
				+ " (ist %s, %s)." % [harvest_two_hp_ratio, harvest_one_hp_ratio]
			)
		)
	var gap_s := min_gap_between_big_mechanics_s
	if not is_finite(gap_s) or gap_s < 0.0:
		problems.append(
			"min_gap_between_big_mechanics_s muss endlich und mindestens 0 sein (ist %s)." % gap_s
		)
	if not is_finite(required_time_margin) or required_time_margin < 1.0:
		problems.append(
			(
				"required_time_margin muss endlich und mindestens 1 sein (ist %s)."
				% required_time_margin
			)
		)
	if not (harvest_one_hp_ratio < 1.0):
		problems.append(
			"harvest_one_hp_ratio muss kleiner als 1 sein (ist %s)." % harvest_one_hp_ratio
		)
	problems.append_array(_find_part_problems())
	problems.append_array(_find_spear_problems())
	return problems


func _find_part_problems() -> Array[String]:
	var problems: Array[String] = []
	var parts: Dictionary[String, Resource] = {
		"movement": movement,
		"scaling": scaling,
		"grave_field": grave_field,
		"sacrifice_soul": sacrifice_soul,
		"soul_hunger": soul_hunger,
		"soul_harvest": soul_harvest,
		"bone_cage": bone_cage,
		"shield_bearer": shield_bearer,
		"soul_flood": soul_flood,
		"berserk": berserk,
	}
	for part_name in parts:
		var part := parts[part_name]
		if part == null:
			problems.append("%s fehlt." % part_name)
			continue
		var part_problems: Array[String] = part.call(&"validate")
		for problem in part_problems:
			problems.append("%s: %s" % [part_name, problem])
	return problems


func _find_spear_problems() -> Array[String]:
	var problems: Array[String] = []
	if bone_spear.size() != 3:
		problems.append("bone_spear braucht drei Configs (ist %d)." % bone_spear.size())
	for index in bone_spear.size():
		var spear := bone_spear[index]
		if spear == null:
			problems.append("bone_spear[%d] fehlt." % index)
			continue
		for problem in spear.validate():
			problems.append("bone_spear[%d]: %s" % [index, problem])
	return problems
