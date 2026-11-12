class_name JewelerFixture
extends RefCounted
## Test-Hilfe für die Juwelier-Station: ein Zustand mit der Station "jeweler-1" im Lager des echten
## Inhalts (`game_content.tres`), deren Fächer mit Stapeln gefüllt sind. Fächer: `ingots` (2 x 2),
## `output` (7 x 6); ein Zusatzfach gibt es nicht.

const STATION_ID: String = "jeweler-1"
const INPUT_ID: String = "jeweler-1/ingots"
const OUTPUT_ID: String = "jeweler-1/output"


static func content() -> GameContent:
	return SmelterFixture.content()


## Der Besitz: die Station oben links im Lager, dazu die Fächer als Liste von Stapeln
## ([Item-ID, Menge], nebeneinander von oben links; Ausrüstung mit Menge 1) und `loose` als Material
## lose im Lager.
static func holdings(
	ingots: Array = [], output: Array = [], loose: Dictionary[String, int] = {}
) -> ItemHoldings:
	var station := GridItemEntry.create(STATION_ID, "station_jeweler", 0, 0, 0)
	var storage: Array[GridItemEntry] = [station]
	var base := ItemHoldings.create([], storage)
	base = base.with_container_entries(INPUT_ID, _stacks("in", ingots, 2))
	base = base.with_container_entries(OUTPUT_ID, _stacks("out", output, 7))
	return SaveFixture.holdings_with(loose, content(), base)


static func state(
	ingots: Array = [],
	output: Array = [],
	loose: Dictionary[String, int] = {},
	jewelcrafting_level: int = 1
) -> CraftingState:
	var level_xp := content().get_level_curve(Skills.SkillType.JEWELCRAFTING).xp_to_reach_level(
		jewelcrafting_level
	)
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(jewelcrafting_level, level_xp)
	)
	return CraftingState.create(
		skills, holdings(ingots, output, loose), AccountStats.create_empty()
	)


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
