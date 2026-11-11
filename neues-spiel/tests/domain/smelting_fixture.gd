class_name SmeltingFixture
extends RefCounted
## Test-Hilfe für die Schmelz-Tests: Zustände mit Material als Stapel im Lager und Skill-Level.

const REAL_CONTENT_PATH: String = "res://src/config/game_content.tres"


## Zustand mit diesen Materialien (als Stapel im Lager des echten Inhalts, `game_content.tres`) und
## Schmelz-Level; Schmieden auf Level 1, Zähler null.
static func state(materials: Dictionary[String, int], smelting_level: int = 1) -> CraftingState:
	return state_in(materials, load(REAL_CONTENT_PATH) as GameContent, smelting_level)


## Wie `state`, mit einem eigenen Inhalt (z. B. mit einem kleinen Lager).
static func state_in(
	materials: Dictionary[String, int], content: GameContent, smelting_level: int = 1
) -> CraftingState:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(smelting_level, 0)
	)
	return CraftingState.create(
		skills, SaveFixture.holdings_with(materials, content), AccountStats.create_empty()
	)


## `ContentFixture.build_content()` (Rezept: 2 raw_ore_copper -> 1 ingot_copper, +10 XP) mit einem
## Lager dieser Größe, damit sich "kein Platz" mit wenigen Stapeln herstellen lässt.
static func content_with_storage(storage_size: Vector2i) -> GameContent:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.storage_grid_size = storage_size
	return content


## Item-ID -> Menge der Materialien (Stapel) im ganzen Besitz des Zustands.
static func quantities(state: CraftingState) -> Dictionary[String, int]:
	return SaveFixture.material_quantities(state.holdings, load(REAL_CONTENT_PATH) as GameContent)
