class_name UpgradePoolConfig
extends Resource
## Die Regeln der Level-up-Auswahl (`UpgradePoolConfig` in PRD Fähigkeiten-Upgrades 4.5): wie viele
## Karten, wie wahrscheinlich welche Seltenheit, Mitleids-Zähler (Pity), Limits und die Farben der
## Rahmen. Die Upgrades selbst stehen in `DungeonAbilitiesConfig.upgrades` (eine Liste, kein
## zweiter Pool). Abweichung vom PRD: Die Grenzen der Werte (`min_cooldown_multiplier`,
## `max_additional_projectiles`) bleiben in `UpgradeLimits`, wo sie schon sind.

@export_group("Karten")
## Karten pro Level-up (1 bis 6). Beispiel: 3.
@export_range(1, 6) var choices_per_level_up: int = 3
## Höchstens so viele Karten, auch mit Relikten (Seherauge, PRD_Sockel_Praegen 4.3).
@export_range(1, 6) var max_choices_per_level_up: int = 6

@export_group("Neu würfeln")
## Wie oft der Spieler die Karten eines Level-ups in einem Lauf neu würfeln darf (mindestens 0,
## 0 = aus). Beispiel: 5.
@export var rerolls_per_run: int = 5

@export_group("Verbannen")
## Verbannungen je Lauf ohne Verbrauchsgüter und Relikte (PRD_Verbrauchsgueter_Verbannen 5.1; 0 =
## nur über Quellen wie das Bannsiegel).
@export var base_banishes_per_run: int = 0
## Dürfen Verschmelzungskarten verbannt werden?
@export var fusion_banishable: bool = false
## Dürfen Ersatzkarten (Heilung, EXP) verbannt werden?
@export var filler_banishable: bool = false

@export_group("Seltenheit – Ziehchancen pro Karte")
## Relatives Gewicht von Normal. Die Gewichte werden auf 100 % normiert; Beispiel: 75.
@export var weight_common: float = 75.0
## Relatives Gewicht von Selten. Beispiel: 22.
@export var weight_rare: float = 22.0
## Relatives Gewicht von Episch. Beispiel: 7.
@export var weight_epic: float = 7.0
## Relatives Gewicht von Legendär. Beispiel: 3.
@export var weight_legendary: float = 3.0
## Legendäre Karten erst ab diesem Spieler-Level im Lauf (mindestens 1). Beispiel: 5.
@export var legendary_min_player_level: int = 5
## Höchstens so viele legendäre Upgrades pro Lauf gewählt (Verschmelzungen zählen nicht).
## Beispiel: 2.
@export var max_legendary_per_run: int = 2
## Nach so vielen Level-ups ohne angebotene legendäre Karte ist eine garantiert. 0 = aus.
## Beispiel: 15.
@export var pity_after_level_ups: int = 15

@export_group("Limits")
## Höchstens so viele Fähigkeiten gleichzeitig aktiv, die Start-Fähigkeit eingerechnet. Beispiel: 4.
@export var max_active_abilities: int = 4
## Ist die Verschmelzungs-Karte garantiert, sobald ihre Bedingung erfüllt ist?
@export var fusion_guaranteed: bool = true

@export_group("Ersatzkarten")
## IDs der Optionen, die erscheinen, wenn nichts mehr ziehbar ist (Heilung, EXP). Beispiel:
## ["filler_heal", "filler_exp"].
@export var filler_upgrade_ids: PackedStringArray = PackedStringArray()

@export_group("Darstellung")
## Rahmenfarbe Normal.
@export var color_common: Color = Color("c8c8c8")
## Rahmenfarbe Selten.
@export var color_rare: Color = Color("6a8cff")
## Rahmenfarbe Episch.
@export var color_epic: Color = Color("b36bff")
## Rahmenfarbe Legendär.
@export var color_legendary: Color = Color("ffc23d")
## Rahmenfarbe Verschmelzung.
@export var color_fusion: Color = Color("ff6a2b")
## Rahmenfarbe Wandlung (Türkis, deutlich anders als die übrigen Seltenheiten).
@export var color_transformation: Color = Color("3fd8c0")


## Das Gewicht dieser Seltenheit bei der Ziehung; die Verschmelzung wird nie gewürfelt (0).
func get_weight(rarity: UpgradeRarity.Rarity) -> float:
	var weight := 0.0
	match rarity:
		UpgradeRarity.Rarity.COMMON:
			weight = weight_common
		UpgradeRarity.Rarity.RARE:
			weight = weight_rare
		UpgradeRarity.Rarity.EPIC:
			weight = weight_epic
		UpgradeRarity.Rarity.LEGENDARY:
			weight = weight_legendary
	return weight


## Die Rahmenfarbe dieser Seltenheit.
func get_color(rarity: UpgradeRarity.Rarity) -> Color:
	var color := color_common
	match rarity:
		UpgradeRarity.Rarity.RARE:
			color = color_rare
		UpgradeRarity.Rarity.EPIC:
			color = color_epic
		UpgradeRarity.Rarity.LEGENDARY:
			color = color_legendary
		UpgradeRarity.Rarity.FUSION:
			color = color_fusion
		UpgradeRarity.Rarity.TRANSFORMATION:
			color = color_transformation
	return color


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Ersatz-IDs Optionen nennen, prüft
## die `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if choices_per_level_up < 1 or choices_per_level_up > 6:
		problems.append(
			"choices_per_level_up muss von 1 bis 6 sein (ist %d)." % choices_per_level_up
		)
	if max_choices_per_level_up < choices_per_level_up or max_choices_per_level_up > 6:
		problems.append(
			(
				"max_choices_per_level_up muss von choices_per_level_up bis 6 sein (ist %d)."
				% max_choices_per_level_up
			)
		)
	if rerolls_per_run < 0:
		problems.append("rerolls_per_run darf nicht negativ sein (ist %d)." % rerolls_per_run)
	if base_banishes_per_run < 0:
		problems.append(
			"base_banishes_per_run darf nicht negativ sein (ist %d)." % base_banishes_per_run
		)
	for weight_name: String in ["weight_common", "weight_rare", "weight_epic", "weight_legendary"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(weight_name, get(weight_name))
		)
	if weight_common + weight_rare + weight_epic + weight_legendary <= 0.0:
		problems.append("Mindestens ein Gewicht muss größer als 0 sein.")
	if legendary_min_player_level < 1:
		problems.append(
			(
				"legendary_min_player_level muss mindestens 1 sein (ist %d)."
				% legendary_min_player_level
			)
		)
	for count_name: String in ["max_legendary_per_run", "pity_after_level_ups"]:
		if int(get(count_name)) < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [count_name, int(get(count_name))]
			)
	if max_active_abilities < 1:
		problems.append(
			"max_active_abilities muss mindestens 1 sein (ist %d)." % max_active_abilities
		)
	return problems
