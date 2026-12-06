class_name ReferenceGearDef
extends Resource
## Ein Ausrüstungsteil einer Referenzfigur (PRD Balancing-Leiter 10): welches Item, in welcher
## Qualität, mit welchen gewürfelten Werten (PRD Item-Affixe 4.1: ein Grundwert und zwei Affixe,
## grob gesetzt, Daniel am 06.12.2026) und wo im aktiven Raster (zählt nur mit Rahmen,
## PRD_Rahmen_Umrandung 6). Ob das Item Ausrüstung ist und die Affixe zu ihm passen, prüft
## `GameContent` (die Config kennt die Items nicht).

@export_group("Item")
## ID des Ausrüstungsteils. Beispiel: "warlock_chestplate".
@export var item_id: String = ""
## Qualität des Teils. Beispiel: Normal.
@export var quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL

@export_group("Gewürfelte Werte")
## Der Grundwert: ein Affix aus den Grundwerten der Item-Art. Leer = das Teil hat keine gewürfelten
## Werte. Beispiel: &"life".
@export var base_affix_id: StringName = &""
## Tier des Grundwerts (1 = bestes, 6 = schlechtestes). Beispiel: 4.
@export_range(1, 6) var base_tier: int = 6
## Die Affixe des Teils (üblich zwei, nie doppelt, nie der Grundwert). Beispiel: &"crit_chance".
@export var affix_ids: Array[StringName] = []
## Je Affix sein Tier (1 bis 6; 0 für einen Stückzahl-Affix ohne Tiers). So viele wie `affix_ids`.
@export var affix_tiers: Array[int] = []
## Der Wurf aller Plätze im Bereich ihres Tiers (0 = kleinster, 1 = größter Wert). Beispiel: 0,5.
@export_range(0.0, 1.0) var roll_t: float = 0.5

@export_group("Lage im aktiven Raster")
## Spalte der linken oberen Ecke. Beispiel: 0.
@export var column: int = 0
## Zeile der linken oberen Ecke. Beispiel: 0.
@export var row: int = 0
## Drehung in Vierteldrehungen im Uhrzeigersinn (0 bis 3). Beispiel: 1.
@export_range(0, 3) var rotation_quarter_turns: int = 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id fehlt.")
	if base_tier < 1 or base_tier > GearAffixDef.TIER_COUNT:
		problems.append("base_tier muss 1 bis 6 sein (ist %d)." % base_tier)
	if affix_tiers.size() != affix_ids.size():
		problems.append(
			"affix_tiers braucht %d Werte (hat %d)." % [affix_ids.size(), affix_tiers.size()]
		)
	if base_affix_id == &"" and not affix_ids.is_empty():
		problems.append("Affixe ohne Grundwert: base_affix_id fehlt.")
	if roll_t < 0.0 or roll_t > 1.0:
		problems.append("roll_t muss 0 bis 1 sein (ist %s)." % roll_t)
	if rotation_quarter_turns < 0 or rotation_quarter_turns > 3:
		problems.append(
			"rotation_quarter_turns muss 0 bis 3 sein (ist %d)." % rotation_quarter_turns
		)
	return problems


## Die gewürfelten Werte dieses Teils, oder `null` ohne Grundwert. `origin_id` nennt, woher das Teil
## stammt (für die Referenzfigur ohne Belang).
func build_affixes(origin_id: String = "reference") -> ItemAffixes:
	if base_affix_id == &"" or affix_tiers.size() != affix_ids.size():
		return null
	var rolled: Array[RolledAffix] = []
	for affix_index in affix_ids.size():
		rolled.append(RolledAffix.create(affix_ids[affix_index], affix_tiers[affix_index], roll_t))
	return ItemAffixes.create(
		RolledAffix.create(base_affix_id, base_tier, roll_t), rolled, 0, origin_id
	)
