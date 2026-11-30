extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.3, Etappe 9): die Suche nach der stärksten Belegung des
# Passivbaums. Sie wächst gierig: Von den vergebenen Knoten aus nimmt sie den Weg mit dem größten
# Zuwachs je Punkt, und das von keinem, jedem und jedem Paar von Schlüsselknoten aus. Kleine
# Test-Config (`PassiveTreeFixture`); die Bewertung zählt hier einfach Werte der Knoten.

var _tree: PassiveTree


func before_each() -> void:
	_tree = PassiveTreeFixture.build_tree()


## Bewertung: Angriffsschaden zählt zehnfach, Leben einfach; der Schlüsselknoten zählt `keystone`.
func _score(keystone: float = 0.0) -> Callable:
	return func(allocated: PackedStringArray) -> float:
		var bonus := PassiveAllocation.compute_bonus(_tree, allocated)
		var score := bonus.attack_damage * 10.0 + bonus.max_hp
		if allocated.has("keystone:doppelfeuer"):
			score += keystone
		return score


func test_the_search_spends_every_point_on_a_connected_build() -> void:
	var build := PassiveBuildSearch.find_best(_tree, 5, _score(), 3)

	assert_eq(build.size(), 5)
	assert_eq(PassiveAllocation.keep_connected(_tree, build).size(), 5)


func test_the_search_goes_where_the_gain_per_point_is_highest() -> void:
	# Leben: Wegknoten +1, kleine Knoten +5, großer Knoten +20. Angriff: Wegknoten +0,5, kleine
	# Knoten +1. Mit 6 Punkten ist der Weg zum großen Knoten des Lebens am meisten wert.
	var build := PassiveBuildSearch.find_best(_tree, 6, _score(), 3)

	assert_true(build.has("life:notable"))
	assert_false(build.has("fire:small:0"))


func test_a_far_keystone_is_found_through_its_own_start() -> void:
	# Der Schlüsselknoten liegt 6 Punkte vom Start; Schritt für Schritt lohnt der Weg dorthin nie.
	# Die Suche startet deshalb auch von jedem Schlüsselknoten aus.
	var build := PassiveBuildSearch.find_best(_tree, 6, _score(1000.0), 3)

	assert_true(build.has("keystone:doppelfeuer"))
	assert_eq(build.size(), 6)


func test_a_keystone_that_costs_more_than_the_points_is_left_out() -> void:
	var build := PassiveBuildSearch.find_best(_tree, 4, _score(1000.0), 3)

	assert_false(build.has("keystone:doppelfeuer"))
	assert_eq(build.size(), 4)


func test_growing_keeps_the_start_and_adds_the_best_steps() -> void:
	var start := PackedStringArray(["way:start:fire:0"])

	var build := PassiveBuildSearch.grow(_tree, start, 3, _score(), 3)

	assert_eq(build[0], "way:start:fire:0")
	assert_eq(build.size(), 3)


func test_the_same_search_gives_the_same_build() -> void:
	assert_eq(
		PassiveBuildSearch.find_best(_tree, 8, _score(), 3),
		PassiveBuildSearch.find_best(_tree, 8, _score(), 3)
	)
