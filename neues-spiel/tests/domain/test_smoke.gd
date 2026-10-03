extends GutTest


func test_add_accumulates_amounts_per_label() -> void:
	var tally := SmokeTally.new()

	tally.add("wood", 3)
	tally.add("wood", 2)
	tally.add("ore", 1)

	assert_eq(tally.counts_by_label["wood"], 5)
	assert_eq(tally.counts_by_label["ore"], 1)
	assert_eq(tally.counts_by_label.size(), 2)


func test_counts_by_label_is_a_typed_dictionary() -> void:
	var tally := SmokeTally.new()

	assert_true(tally.counts_by_label.is_typed_key())
	assert_true(tally.counts_by_label.is_typed_value())
	assert_eq(tally.counts_by_label.get_typed_key_builtin(), TYPE_STRING)
	assert_eq(tally.counts_by_label.get_typed_value_builtin(), TYPE_INT)
