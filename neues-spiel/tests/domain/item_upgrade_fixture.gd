class_name ItemUpgradeFixture
extends RefCounted
## Test-Hilfe für die Item-Upgrade-Tests. Wie in der Referenz eine Fixture statt der echten Config,
## damit Balancing-Änderungen die Tests nicht brechen:
##   test_hat:    3 Stufen mit steigendem Bonus (5 / 10 / 15 %), steigende Kosten; der letzte
##                Schritt kostet zwei Materialien (6 Kupferbarren und 1 Eisenbarren)
##   test_ring:   3 Stufen mit gleichbleibendem Bonus (je 5 %), je 1 Kupferbarren
##   test_locked: nicht verbesserbar


static func build_upgrade_config() -> ItemUpgradeConfig:
	var hat_last_step := ContentFixture.build_upgrade_step(15.0, "ingot_copper", 6)
	hat_last_step.cost.append(RecipeInput.create("ingot_iron", 1))
	var hat_steps: Array[ItemUpgradeStepDef] = [
		ContentFixture.build_upgrade_step(5.0, "ingot_copper", 2),
		ContentFixture.build_upgrade_step(10.0, "ingot_copper", 4),
		hat_last_step
	]
	var ring_steps: Array[ItemUpgradeStepDef] = [
		ContentFixture.build_upgrade_step(5.0, "ingot_copper", 1),
		ContentFixture.build_upgrade_step(5.0, "ingot_copper", 1),
		ContentFixture.build_upgrade_step(5.0, "ingot_copper", 1)
	]
	var no_steps: Array[ItemUpgradeStepDef] = []

	var config := ItemUpgradeConfig.new()
	config.upgrades = (
		[
			_upgrade_def("test_hat", hat_steps),
			_upgrade_def("test_ring", ring_steps),
			_upgrade_def("test_locked", no_steps)
		]
		as Array[ItemUpgradeDef]
	)
	return config


## hat-1 im aktiven Raster, ring-1 und locked-1 im Lager.
static func state(
	inventory: Dictionary[String, int], item_upgrades: Dictionary[String, int]
) -> ItemUpgradeState:
	var active_entries: Array[GridItemEntry] = [_entry("hat-1", "test_hat")]
	var storage_entries: Array[GridItemEntry] = [
		_entry("ring-1", "test_ring"), _entry("locked-1", "test_locked")
	]
	return ItemUpgradeState.create(inventory, active_entries, storage_entries, item_upgrades)


## 20 Kupferbarren, 5 Eisenbarren, nichts verbessert.
static func base_state() -> ItemUpgradeState:
	return state({"ingot_copper": 20, "ingot_iron": 5}, {})


static func _upgrade_def(item_id: String, steps: Array[ItemUpgradeStepDef]) -> ItemUpgradeDef:
	var upgrade_def := ItemUpgradeDef.new()
	upgrade_def.item_id = item_id
	upgrade_def.steps = steps
	return upgrade_def


static func _entry(instance_id: String, item_id: String) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, 0, 0, 0)
