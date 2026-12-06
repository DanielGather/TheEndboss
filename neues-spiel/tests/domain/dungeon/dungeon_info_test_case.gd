class_name DungeonInfoTestCase
extends GutTest
## Gemeinsame Hilfen der Tests der Dungeon-Info-Box: die echten Inhalte (Kopien, damit ein Test
## sie ändern darf), der erste Dungeon und das Bauen des Inhalts.

var _game_content: GameContent
var _dungeon: DungeonDef
var _list_ui: AbilityListUiConfig


func before_each() -> void:
	_game_content = SaveFixture.load_content()
	_game_content.dungeon = _game_content.dungeon.duplicate() as DungeonContent
	# Ohne Zuschlag der Stufe auf die Drop-Chancen (Grenze 0 %): Die Tests bauen auf hohen Stufen
	# und prüfen die eingestellten Chancen; den Zuschlag prüft ein eigener Test.
	_dungeon = _game_content.dungeon.get_first_dungeon().duplicate() as DungeonDef
	_dungeon.drop_chance_max_percent = 0.0
	_list_ui = load("res://src/config/dungeon/ability_list_ui_config.tres") as AbilityListUiConfig


func _build(tier: int = 12, geared: bool = true) -> DungeonInfoData:
	var items: Array[GridItemEntry] = []
	if geared:
		items.append(GridItemEntry.create("hat", "gear_head", 0, 0, 0))
	# Der Helm würfelt 9 Leben und 0,04 Lebensregeneration (`SaveFixture.hat_values`).
	var full := CharacterStats.compute_final_stats(
		items,
		{},
		_game_content,
		{},
		null,
		null,
		{},
		{},
		0,
		null,
		SaveFixture.gear_store({"hat": SaveFixture.hat_values()})
	)
	var weighted := DungeonStatCalc.compute_dungeon_stats(full, _game_content)
	return DungeonInfoBuilder.build(_game_content, _dungeon, tier, full, weighted, _list_ui)


## Jeder Pech-Ausgleich greift schon nach `count` Fehlversuchen (Kopien, die echte Config bleibt).
func _set_pity_after(count: int) -> void:
	var pity := PityRulesConfig.new()
	for rule in _game_content.dungeon.pity_rules.rules:
		var copy := rule.duplicate() as PityRuleDef
		copy.guarantee_after = count
		pity.rules.append(copy)
	_game_content.dungeon.pity_rules = pity


func _texts_of(data: DungeonInfoData, heading: String) -> Array[String]:
	var texts: Array[String] = []
	var section := data.find_section(heading)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


## Die Zeilentexte aller Abschnitte einer Seite.
func _texts_in(data: DungeonInfoData, category: InfoSection.Category) -> Array[String]:
	var texts: Array[String] = []
	for section in data.get_sections([category] as Array[InfoSection.Category]):
		for line in section.lines:
			texts.append(line.text)
	return texts


func _any_contains(texts: Array[String], fragment: String) -> bool:
	for text in texts:
		if text.contains(fragment):
			return true
	return false
