class_name ReferenceGearDef
extends Resource
## Ein Ausrüstungsteil einer Referenzfigur (PRD Balancing-Leiter 10): welches Item, in welcher
## Qualität, auf welcher Upgrade-Stufe und wo im aktiven Raster (zählt nur mit Rahmen,
## PRD_Rahmen_Umrandung 6). Ob das Item Ausrüstung ist und die Stufe hat, prüft
## `GameContent` (die Config kennt die Items nicht).

@export_group("Item")
## ID des Ausrüstungsteils. Beispiel: "warlock_chestplate".
@export var item_id: String = ""
## Qualität des Teils. Beispiel: Normal.
@export var quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Upgrade-Stufe (mindestens 0, höchstens so viele Schritte, wie das Item hat). Beispiel: 0.
@export var upgrade_level: int = 0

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
	if upgrade_level < 0:
		problems.append("upgrade_level muss mindestens 0 sein (ist %d)." % upgrade_level)
	if rotation_quarter_turns < 0 or rotation_quarter_turns > 3:
		problems.append(
			"rotation_quarter_turns muss 0 bis 3 sein (ist %d)." % rotation_quarter_turns
		)
	return problems
