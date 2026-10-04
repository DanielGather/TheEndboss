class_name ItemUpgradeConfig
extends Resource
## Alle Item-Upgrades (Ausrüstung im Inventar verbessern), itemUpgrades.config.ts in TheIdle. Nur
## hier ändern.
##
## Jedes Ausrüstungs-Item hat genau einen Eintrag (`ItemUpgradeDef`) mit einer Liste von Schritten
## (`ItemUpgradeStepDef`): wie oft man es verbessern kann, was jeder Schritt kostet und wie stark er
## ist. Ein Eintrag mit leerer Schrittliste heißt "nicht verbesserbar". `GameContent.validate()`
## meldet vergessene Items, damit kein Item ungewollt ohne Balancing bleibt.
##
## Die Werte in `item_upgrade_config.tres` sind Start-Platzhalter zum Ausbalancieren.

@export_group("Upgrades")
## Ein Eintrag je Ausrüstungs-Item.
@export var upgrades: Array[ItemUpgradeDef] = []


## Der Eintrag dieses Items, oder null, wenn es keinen gibt.
func get_upgrade_def(item_id: String) -> ItemUpgradeDef:
	for upgrade_def in upgrades:
		if upgrade_def != null and upgrade_def.item_id == item_id:
			return upgrade_def
	return null


## Alle Schritte eines Items; leer, wenn es sich nicht verbessern lässt oder keinen Eintrag hat.
func get_steps(item_id: String) -> Array[ItemUpgradeStepDef]:
	var upgrade_def := get_upgrade_def(item_id)
	if upgrade_def == null:
		var no_steps: Array[ItemUpgradeStepDef] = []
		return no_steps
	return upgrade_def.steps


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, Ausrüstung sind und
## jede Ausrüstung einen Eintrag hat, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_item_ids: Dictionary[String, bool] = {}
	for upgrade_index in upgrades.size():
		var upgrade_def := upgrades[upgrade_index]
		if upgrade_def == null:
			problems.append("upgrades[%d] fehlt." % upgrade_index)
			continue
		for def_problem in upgrade_def.validate():
			problems.append('Upgrade "%s": %s' % [upgrade_def.item_id, def_problem])
		if seen_item_ids.has(upgrade_def.item_id):
			problems.append('doppelte Item-ID "%s".' % upgrade_def.item_id)
		seen_item_ids[upgrade_def.item_id] = true
	return problems
