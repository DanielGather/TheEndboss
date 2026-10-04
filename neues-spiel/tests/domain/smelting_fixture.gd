class_name SmeltingFixture
extends RefCounted
## Test-Hilfe für die Schmelz-Tests: Zustände mit Mengen-Inventar und Skill-Level sowie ein kleiner
## Inhalt mit vielen Rohstoffen für die 16-Slot-Regel (es gibt nur 6 echte Rohstoffe).


## Zustand mit diesem Inventar und Schmelz-Level; Schmieden auf Level 1, leeres Lager, Zähler null.
static func state(inventory: Dictionary[String, int], smelting_level: int = 1) -> CraftingState:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(smelting_level, 0)
	)
	return CraftingState.create(skills, inventory, [], AccountStats.create_empty())


## `ContentFixture.build_content()` (Rezept: 2 raw_ore_copper -> 1 ingot_copper, +10 XP) mit
## `filler_count` zusätzlichen Rohstoffen (filler_0, filler_1, ...). Mit mehr als 16 Rohstoffen
## ist der Inhalt absichtlich ungültig (`GameContent.validate()` meldet es, Beschluss 26): Er dient
## nur dazu, die 16-Slot-Regel von `InventoryStock` zu prüfen, die als Sicherung bleibt.
static func content_with_fillers(filler_count: int) -> GameContent:
	var content := ContentFixture.build_content()
	for filler_index in filler_count:
		content.items.append(ContentFixture.build_stackable("filler_%d" % filler_index))
	return content


## Je 1 von `filler_count` Füllern und `ore_quantity` Kupfererz.
static func inventory_with_fillers(filler_count: int, ore_quantity: int) -> Dictionary[String, int]:
	var inventory: Dictionary[String, int] = {"raw_ore_copper": ore_quantity}
	for filler_index in filler_count:
		inventory["filler_%d" % filler_index] = 1
	return inventory
