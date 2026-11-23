class_name ForgeFixture
extends RefCounted
## Test-Hilfe für die Schmiede: ein Zustand mit der Schmiede "forge-1" im Lager des echten Inhalts
## (`game_content.tres`), deren Fächer mit Stapeln gefüllt sind. Fächer: `ingots` (2 x 2) und
## `output` (4 x 4). Zusätze liegen seit PRD Essenzen 4 lose im Lager.

const STATION_ID: String = "forge-1"
const INPUT_ID: String = "forge-1/ingots"
const OUTPUT_ID: String = "forge-1/output"


static func content() -> GameContent:
	return SmelterFixture.content()


## Ein Inhalt, in dem die Chancen fest sind: ohne Zusatz immer Gut, mit Knochen immer Kunstwerk
## und mit Geisteressenz immer Normal (kein Wurf lässt etwas anderes zu).
static func content_with_fixed_chances() -> GameContent:
	var fixed_content := content().duplicate() as GameContent
	var no_additive := ForgeAdditiveDef.new()
	no_additive.good_chance = 1.0
	var bone_dust := ForgeAdditiveDef.new()
	bone_dust.item_id = "bone_dust"
	bone_dust.artwork_chance = 1.0
	var essence := ForgeAdditiveDef.new()
	essence.item_id = "spirit_essence"
	var fixed_config := ForgeConfig.new()
	fixed_config.additives = [no_additive, bone_dust, essence]
	fixed_content.forge_config = fixed_config
	return fixed_content


## Der Besitz: die Schmiede oben links im Lager, dazu die Fächer als Liste von Stapeln
## ([Item-ID, Menge], nebeneinander von oben links; Ausrüstung mit Menge 1) und `loose` als Material
## lose im Lager. `additive` (Liste wie die Fächer) kommt ebenfalls lose ins Lager.
static func holdings(
	ingots: Array = [],
	additive: Array = [],
	output: Array = [],
	loose: Dictionary[String, int] = {}
) -> ItemHoldings:
	var station := GridItemEntry.create(STATION_ID, "station_forge", 0, 0, 0)
	var storage: Array[GridItemEntry] = [station]
	var base := ItemHoldings.create([], storage)
	base = base.with_container_entries(INPUT_ID, _stacks("in", ingots, 2))
	base = base.with_container_entries(OUTPUT_ID, _stacks("out", output, 4))
	var all_loose: Dictionary[String, int] = loose.duplicate()
	for additive_stack: Array in additive:
		all_loose[additive_stack[0]] = all_loose.get(additive_stack[0], 0) + int(additive_stack[1])
	return SaveFixture.holdings_with(all_loose, content(), base)


static func state(
	ingots: Array = [],
	additive: Array = [],
	output: Array = [],
	loose: Dictionary[String, int] = {},
	smithing_level: int = 1
) -> CraftingState:
	var level_xp := content().get_level_curve(Skills.SkillType.SMITHING).xp_to_reach_level(
		smithing_level
	)
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMITHING, SkillProgress.create(smithing_level, level_xp)
	)
	return CraftingState.create(
		skills, holdings(ingots, additive, output, loose), AccountStats.create_empty()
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
