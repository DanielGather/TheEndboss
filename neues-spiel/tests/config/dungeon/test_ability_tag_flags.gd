extends GutTest

# Neu (PRD Elemente und Zustände 4.1, Etappe 1): Die Liste `@export_flags` der Tags steht wörtlich
# in fünf Klassen. Jede muss genau die Werte von `AbilityTag.Tag` nennen, sonst zeigt der Inspector
# ein Tag nicht oder ein falsches.


## Die Werte der Flag-Liste dieser Eigenschaft (`"Projektil:1,AOE:2,…"` → [1, 2, …]).
func _flag_values(resource: Object, property_name: String) -> Array[int]:
	var values: Array[int] = []
	for property in resource.get_property_list():
		if property["name"] != property_name:
			continue
		assert_eq(property["hint"], PROPERTY_HINT_FLAGS, property_name)
		for entry: String in String(property["hint_string"]).split(","):
			values.append(int(entry.get_slice(":", 1)))
	values.sort()
	return values


func test_every_tag_list_names_exactly_the_tags() -> void:
	var expected: Array[int] = []
	for tag: int in AbilityTag.Tag.values():
		expected.append(tag)
	expected.sort()
	var lists: Dictionary[String, Object] = {
		"AbilityTraits.tags": AbilityTraits.new(),
		"AbilityUpgradeOption.required_tags": AbilityUpgradeOption.new(),
		"AreaBonusEffect.affected_tags": AreaBonusEffect.new(),
		"DamageBonusEffect.affected_tags": DamageBonusEffect.new(),
		"SupportRuneDef.required_tags": SupportRuneDef.new(),
	}

	for label: String in lists:
		var property_name := label.get_slice(".", 1)
		assert_eq(_flag_values(lists[label], property_name), expected, label)
