class_name ReferenceGearDef
extends Resource
## Ein Ausrüstungsteil einer Referenzfigur (PRD Balancing-Leiter 10): welches Item, in welcher
## Qualität und auf welcher Upgrade-Stufe. Ob das Item Ausrüstung ist und die Stufe hat, prüft
## `GameContent` (die Config kennt die Items nicht).

@export_group("Item")
## ID des Ausrüstungsteils. Beispiel: "warlock_chestplate".
@export var item_id: String = ""
## Qualität des Teils. Beispiel: Normal.
@export var quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Upgrade-Stufe (mindestens 0, höchstens so viele Schritte, wie das Item hat). Beispiel: 0.
@export var upgrade_level: int = 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id fehlt.")
	if upgrade_level < 0:
		problems.append("upgrade_level muss mindestens 0 sein (ist %d)." % upgrade_level)
	return problems
