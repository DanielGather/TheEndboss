extends GutTest

# Neu (PRD Balancing-Leiter 8): Das Budget je Quelle wird an der voll ausgebauten Figur gemessen.
# Seit 15.11.2026 sind die Quellen Ausrüstung, Passivbaum (die vergebenen Knoten der Figur) und
# Talente. Eine Quelle über ihrem Anteil wird verständlich gemeldet.

const LIFE_NODES: Array[String] = [
	"way:start:leben:0", "way:start:leben:1", "leben:small:0", "leben:small:1", "leben:notable"
]

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


## Ein eigenes Budget mit einer Figur (die geladene .tres bleibt unverändert).
func _use_budget_figure(
	nodes: PackedStringArray, talent_ids: Array[StringName] = []
) -> BalancingLadderConfig:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Endgear"
	var gear := ReferenceGearDef.new()
	gear.item_id = "warlock_chestplate"
	figure.gear = [gear] as Array[ReferenceGearDef]
	figure.passive_nodes = nodes
	figure.talent_node_ids = talent_ids
	var ladder := BalancingLadderConfig.new()
	ladder.reference_characters = [figure] as Array[ReferenceCharacterDef]
	_content.balancing = ladder
	return ladder


func test_a_source_above_its_share_is_reported() -> void:
	var ladder := _use_budget_figure(PackedStringArray(LIFE_NODES))
	ladder.gear_max_share = 1.0
	ladder.talents_max_share = 1.0
	ladder.passive_tree_max_share = 0.01
	var share := PowerBudget.compute_budget_breakdown(_content).get_share(
		PowerBreakdown.Source.PASSIVE_TREE
	)

	assert_gt(share, 0.01, "die Lebensknoten geben spürbar Stärke")
	assert_eq(
		PowerBudget.check(_content),
		["Passivbaum geben %d %% der Stärke, Budget 1 %%." % roundi(share * 100.0)] as Array[String]
	)


func test_within_the_budget_there_is_no_problem() -> void:
	var ladder := _use_budget_figure(
		PackedStringArray(["way:start:leben:0"]), [&"fireball_glutkraft"] as Array[StringName]
	)
	ladder.gear_max_share = 1.0
	ladder.talents_max_share = 1.0
	ladder.passive_tree_max_share = 1.0

	assert_eq(PowerBudget.check(_content), [] as Array[String])


func test_without_balancing_data_there_is_nothing_to_check() -> void:
	_content.balancing = null

	assert_eq(PowerBudget.check(_content), [] as Array[String])
	assert_null(PowerBudget.compute_budget_breakdown(_content))


func test_the_real_content_keeps_its_budget() -> void:
	var problems := PowerBudget.check(_content)
	var breakdown := PowerBudget.compute_budget_breakdown(_content)
	var shares := (
		"Ausrüstung %.0f %%, Passivbaum %.0f %%, Talente %.0f %%, Grundwerte %.0f %%, Stärke x%.1f"
		% [
			breakdown.get_share(PowerBreakdown.Source.GEAR) * 100.0,
			breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE) * 100.0,
			breakdown.get_share(PowerBreakdown.Source.TALENTS) * 100.0,
			breakdown.get_share(PowerBreakdown.Source.BASE) * 100.0,
			breakdown.get_growth_factor(),
		]
	)
	gut.p("Budget der echten Inhalte: " + shares)

	assert_eq(problems, [] as Array[String], shares)
