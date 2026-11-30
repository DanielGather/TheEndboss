extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.6, Etappe 7): Vergeben entlang des Wegs (ein Klick vergibt den
# ganzen kürzesten Weg, wenn die Punkte reichen, sonst nichts), die Suche in Namen und Wirkung und
# die Wert-Vorschau. Kleine Test-Config (`PassiveTreeFixture`): Zum großen Knoten "fire:notable"
# führen zwei Wegknoten, drei kleine Knoten und er selbst (6 Punkte).

var _tree: PassiveTree


func before_each() -> void:
	_tree = PassiveTreeFixture.build_tree()


func _plan(allocated: PackedStringArray, target_id: String, points: int) -> Outcome:
	return PassiveAllocation.plan_allocate_path(_tree, allocated, target_id, points)


func test_a_click_allocates_the_whole_way_when_the_points_suffice() -> void:
	var plan := _plan(PackedStringArray(), "fire:notable", 6)

	assert_true(plan.is_ok, plan.message)
	assert_eq(
		(plan as PassiveAllocationPlan).allocated_ids,
		PackedStringArray(
			[
				"way:start:fire:0",
				"way:start:fire:1",
				"fire:small:0",
				"fire:small:1",
				"fire:small:2",
				"fire:notable"
			]
		)
	)


func test_the_way_starts_at_the_allocated_nodes() -> void:
	var allocated := PackedStringArray(["way:start:fire:0", "way:start:fire:1", "fire:small:0"])

	var plan := _plan(allocated, "fire:small:2", 2)

	assert_eq(
		(plan as PassiveAllocationPlan).allocated_ids,
		PackedStringArray(
			["way:start:fire:0", "way:start:fire:1", "fire:small:0", "fire:small:1", "fire:small:2"]
		)
	)


func test_with_too_few_points_nothing_is_allocated_and_the_message_says_how_many() -> void:
	var plan := _plan(PackedStringArray(), "fire:notable", 5)

	assert_eq(plan.code, ErrorCodes.PASSIVE_NO_POINTS)
	assert_eq(plan.message, "Der Weg dorthin braucht 6 Punkte, frei sind 5.")


func test_a_neighbour_still_costs_one_point() -> void:
	assert_true(_plan(PackedStringArray(), "way:start:fire:0", 1).is_ok)
	assert_eq(_plan(PackedStringArray(), "way:start:fire:0", 0).code, ErrorCodes.PASSIVE_NO_POINTS)
	assert_eq(_plan(PackedStringArray(), "way:start:fire:0", 0).message, "Kein Punkt frei.")


func test_unknown_allocated_and_start_nodes_are_refused() -> void:
	var allocated := PackedStringArray(["way:start:fire:0"])

	assert_eq(_plan(allocated, "nope", 9).code, ErrorCodes.PASSIVE_UNKNOWN_NODE)
	assert_eq(
		_plan(allocated, "way:start:fire:0", 9).code, ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED
	)
	assert_eq(_plan(allocated, "start", 9).code, ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED)


# Suche


func test_the_search_finds_nodes_by_name() -> void:
	var hits := PassiveSearch.find(_tree, "glutherz", "{value} {stat}")

	assert_eq(hits, PackedStringArray(["fire:notable"]))


func test_the_search_finds_nodes_by_what_they_give() -> void:
	# Leben geben: die beiden Wegknoten zum Cluster "life", der Wegknoten am Ende des Wegs zwischen
	# den Clustern, die drei kleinen Knoten und der große Knoten von "life".
	var hits := PassiveSearch.find(_tree, "Leben", "{value} {stat}")

	assert_eq(hits.size(), 2 + 1 + 3 + 1)
	assert_true(hits.has("life:notable"))
	assert_false(hits.has("fire:notable"))


func test_the_search_reads_the_description_and_ignores_case() -> void:
	assert_eq(
		PassiveSearch.find(_tree, "GESCHOSS MEHR", "{value} {stat}"),
		PackedStringArray(["keystone:doppelfeuer"])
	)


func test_an_empty_search_finds_nothing() -> void:
	assert_eq(PassiveSearch.find(_tree, "", "{value} {stat}").size(), 0)
	assert_eq(PassiveSearch.find(_tree, "   ", "{value} {stat}").size(), 0)
	assert_eq(PassiveSearch.find(_tree, "xyz", "{value} {stat}").size(), 0)


# Wert-Vorschau


func test_the_preview_compares_two_measurements() -> void:
	var before := PlayerPowerResult.create(100.0, 2.0, 100.0)
	var after := PlayerPowerResult.create(112.0, 2.5, 90.0)

	var preview := PassivePowerPreview.compare(before, after)

	assert_almost_eq(preview.power_change, 12.0, 0.0001)
	assert_almost_eq(preview.dps_change_percent, 25.0, 0.0001)
	assert_almost_eq(preview.ehp_change_percent, -10.0, 0.0001)
	assert_true(preview.has_change())
	assert_false(PassivePowerPreview.compare(before, before).has_change())
