extends GutTest

# Neu (PRD Talentbäume der Zauber 7.5 „Namen“ und 9, Etappe 13b): Die Enzyklopädie verdeckt
# Namen von noch nicht gefundenen Gegenständen, gesperrten Berufungen, Dungeons und Bossen
# (`InfoMask`, Teilwort-Ersetzung). Kein solcher Name steckt in einem Talent oder einer
# Meisterkarte der vier Bäume aus Block B – sonst stünde dort z. B. „Geister???“. Die zwei Fälle
# aus dem PRD: „Schwarm“ (Dungeon-Modifikator, in Geisterschwarm) und „Quell“ (großer Knoten des
# Passivbaums, in Wärmequelle) sind keine verdeckbaren Namen; Geisterschwarm und Wärmequelle
# bleiben ganz.

const TREE_IDS: Array[StringName] = [&"frost_lance", &"ember_beam", &"ember_spirits", &"rune_mine"]
## Die Geltungen der Meisterkarten von Block B (Scope 12 bis 15).
const CARD_SCOPES: Array[AbilityUpgradeOption.Scope] = [
	AbilityUpgradeOption.Scope.FROST_LANCE,
	AbilityUpgradeOption.Scope.EMBER_BEAM,
	AbilityUpgradeOption.Scope.EMBER_SPIRITS,
	AbilityUpgradeOption.Scope.RUNE_MINE,
]

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Alles, was die Enzyklopädie bei einem neuen Spielstand verdecken kann (ohne Dungeons und Bosse,
## die mit ihren Titeln dazukommen).
func _hideable_names() -> Array[String]:
	var names := FoundItems.get_hidden_names(SaveData.create_new(_content), _content)
	names.append_array(VocationInfoBuilder.get_hidden_names(_content, false))
	return names


func _new_names() -> Array[String]:
	var names: Array[String] = []
	for tree_id in TREE_IDS:
		for rank in _content.mastery.get_tree(tree_id).ranks:
			for node in rank.options:
				names.append(node.display_name)
	for option in _content.dungeon.abilities.upgrades:
		if CARD_SCOPES.has(option.scope):
			names.append(option.label)
	return names


func test_block_b_has_all_talents_and_cards() -> void:
	# 4 Bäume × 20 Talente, dazu 4 × 3 Meisterkarten (Zauberkarten und Entwicklungen aus Phase B der
	# Karten-PRD prüft der Namens-Test unten mit, sie zählen hier nicht).
	var masters := _content.dungeon.abilities.upgrades.filter(
		func(option: AbilityUpgradeOption) -> bool:
			return CARD_SCOPES.has(option.scope) and not option.required_mastery_nodes.is_empty()
	)
	assert_eq(masters.size(), 4 * 3)
	var talents := 0
	for tree_id in TREE_IDS:
		for rank in _content.mastery.get_tree(tree_id).ranks:
			talents += rank.options.size()
	assert_eq(talents, 4 * 20)


func test_no_hideable_name_is_inside_a_new_talent_or_card() -> void:
	var hideable := _hideable_names()
	assert_gt(hideable.size(), 0)
	for new_name in _new_names():
		for hidden in hideable:
			assert_false(new_name.contains(hidden), "%s enthält %s" % [new_name, hidden])


func test_swarm_and_source_are_never_hidden() -> void:
	var hideable := _hideable_names()

	assert_false(hideable.has("Schwarm"))
	assert_false(hideable.has("Quell"))
	var masked := InfoMask.apply(_info_with(["Geisterschwarm", "Wärmequelle"]), hideable, "???", [])
	assert_eq(masked.sections[0].lines[0].text, "Geisterschwarm")
	assert_eq(masked.sections[0].lines[1].text, "Wärmequelle")


func _info_with(texts: Array[String]) -> DungeonInfoData:
	var section := InfoSection.create("Test", InfoSection.Category.TALENTS)
	for text in texts:
		section.add(InfoLine.create(text))
	var info := DungeonInfoData.new()
	info.add_section(section)
	return info
