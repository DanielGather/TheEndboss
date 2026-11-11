class_name SmelterFixture
extends RefCounted
## Test-Hilfe für den Schmelzofen: ein Zustand mit dem Schmelzofen "smelter-1" im Lager des echten
## Inhalts (`game_content.tres`), dessen Fächer mit Stapeln gefüllt sind.

const REAL_CONTENT_PATH: String = "res://src/config/game_content.tres"
const STATION_ID: String = "smelter-1"
const INPUT_ID: String = "smelter-1/input"
const ADDITIVE_ID: String = "smelter-1/additive"
const OUTPUT_ID: String = "smelter-1/output"


static func content() -> GameContent:
	return load(REAL_CONTENT_PATH) as GameContent


## Der Besitz: der Ofen oben links im Lager, dazu `input`, `additive` und `output` als Liste von
## Stapeln ([Item-ID, Menge], Stapel liegen nebeneinander von oben links) und `loose` als Material,
## das lose im Lager liegt.
static func holdings(
	input: Array = [], additive: Array = [], output: Array = [], loose: Dictionary[String, int] = {}
) -> ItemHoldings:
	var station := GridItemEntry.create(STATION_ID, "station_smelter", 0, 0, 0)
	var storage: Array[GridItemEntry] = [station]
	var base := ItemHoldings.create([], storage)
	base = base.with_container_entries(INPUT_ID, _stacks("in", input, 3))
	base = base.with_container_entries(ADDITIVE_ID, _stacks("add", additive, 2))
	base = base.with_container_entries(OUTPUT_ID, _stacks("out", output, 3))
	return SaveFixture.holdings_with(loose, content(), base)


static func state(
	input: Array = [],
	additive: Array = [],
	output: Array = [],
	loose: Dictionary[String, int] = {},
	smelting_level: int = 1
) -> CraftingState:
	var level_xp := content().get_level_curve(Skills.SkillType.SMELTING).xp_to_reach_level(
		smelting_level
	)
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(smelting_level, level_xp)
	)
	return CraftingState.create(
		skills, holdings(input, additive, output, loose), AccountStats.create_empty()
	)


## Die Menge dieses Materials in einem Fach.
static func count_in(holdings_to_read: ItemHoldings, container_id: String, item_id: String) -> int:
	var total := 0
	for container_entry in holdings_to_read.get_container_entries(container_id):
		if container_entry.item_id == item_id:
			total += container_entry.count
	return total


static func _stacks(prefix: String, stacks: Array, columns: int) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = []
	for stack_index in stacks.size():
		entries.append(
			GridItemEntry.create(
				"%s-%d" % [prefix, stack_index],
				stacks[stack_index][0],
				stack_index % columns,
				stack_index / columns,
				0,
				false,
				stacks[stack_index][1]
			)
		)
	return entries
