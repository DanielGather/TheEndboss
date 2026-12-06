class_name SmeltingFixture
extends RefCounted
## Test-Hilfe für die Schmelz-Tests: Zustände mit Material als Stapel im Lager und dem Fortschritt
## in den Dungeons, der Rezepte freischaltet.

const REAL_CONTENT_PATH: String = "res://src/config/game_content.tres"


## Zustand mit diesen Materialien (als Stapel im Lager des echten Inhalts, `game_content.tres`),
## Zähler null; ohne Fortschritt und Boss-Rekorde ein neuer Charakter.
static func state(
	materials: Dictionary[String, int],
	dungeon_progress: Dictionary[String, DungeonProgressEntry] = {},
	boss_records: Dictionary[String, BossRecord] = {}
) -> CraftingState:
	return state_in(
		materials, load(REAL_CONTENT_PATH) as GameContent, dungeon_progress, boss_records
	)


## Wie `state`, mit einem eigenen Inhalt (z. B. mit einem kleinen Lager).
static func state_in(
	materials: Dictionary[String, int],
	content: GameContent,
	dungeon_progress: Dictionary[String, DungeonProgressEntry] = {},
	boss_records: Dictionary[String, BossRecord] = {}
) -> CraftingState:
	return CraftingState.create(
		SaveFixture.holdings_with(materials, content),
		AccountStats.create_empty(),
		{},
		{},
		{},
		{},
		dungeon_progress,
		boss_records
	)


## Der Fortschritt, in dem die Krypta bis zu dieser Stufe geschafft ist (0 = betreten, nichts
## geschafft).
static func crypt_cleared(tier: int) -> Dictionary[String, DungeonProgressEntry]:
	return {"crypt": DungeonProgressEntry.create(tier, 1)}


## `ContentFixture.build_content()` (Rezept: 2 raw_ore_copper -> 1 ingot_copper) mit einem
## Lager dieser Größe, damit sich "kein Platz" mit wenigen Stapeln herstellen lässt.
static func content_with_storage(storage_size: Vector2i) -> GameContent:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.storage_grid_size = storage_size
	return content


## Item-ID -> Menge der Materialien (Stapel) im ganzen Besitz des Zustands.
static func quantities(state: CraftingState) -> Dictionary[String, int]:
	return SaveFixture.material_quantities(state.holdings, load(REAL_CONTENT_PATH) as GameContent)
