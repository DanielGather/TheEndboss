class_name DungeonLootDevTools
extends RefCounted
## Führt die Wünsche des Beute-Teils des Dev-Panels aus (PRD_Beute_Fortschrittskette 15, nur im
## Debug-Build): Goblin, Truhen und Eisen erscheinen neben der Figur, der Pech-Ausgleich des Laufs
## wird angezeigt und auf 0 gesetzt, der Dummy-Dungeon geschaltet, die Beute-Simulation in die
## Konsole geschrieben. Aus der Welt herausgelöst, damit die Welt Platz behält.

## Abstand der Dev-Beute zur Figur (Pixel), damit sie nicht sofort eingesammelt wird.
const DROP_OFFSET: Vector2 = Vector2(120.0, 0.0)

var _section: DevLootSection
var _loot: DungeonRunLoot
var _goblin: DungeonTreasureGoblin
var _player: Node2D
var _content: DungeonContent
var _dungeon: DungeonDef
var _tier: int
var _upgrades: RunUpgradeState


## Verbindet den Abschnitt mit Beute, Goblin und Figur des Laufs.
static func create(
	section: DevLootSection,
	loot: DungeonRunLoot,
	goblin: DungeonTreasureGoblin,
	player: Node2D,
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	upgrades: RunUpgradeState
) -> DungeonLootDevTools:
	var tools := DungeonLootDevTools.new()
	tools._section = section
	tools._loot = loot
	tools._goblin = goblin
	tools._player = player
	tools._content = content
	tools._dungeon = dungeon
	tools._tier = tier
	tools._upgrades = upgrades
	section.setup(content.dev_config)
	section.goblin_requested.connect(func() -> void: goblin.spawn_now(player.position))
	section.chest_requested.connect(tools._drop_chest)
	section.iron_requested.connect(tools._drop_iron)
	section.gear_requested.connect(
		func() -> void: loot.drop_dev_gear(player.position + DROP_OFFSET)
	)
	section.pity_reset_requested.connect(tools._reset_pity)
	section.dummy_toggled.connect(tools._toggle_dummy)
	section.simulation_requested.connect(tools._simulate)
	section.consumables_give_requested.connect(
		func() -> void: GameState.give_dev_consumables(content.dev_config.dev_consumable_amount)
	)
	section.consumables_clear_requested.connect(func() -> void: GameState.give_dev_consumables(0))
	section.banish_give_requested.connect(tools._give_banish)
	section.visibility_changed.connect(tools.refresh_pity)
	tools.refresh_pity()
	return tools


## Zeigt die Zähler des Pech-Ausgleichs dieses Laufs („crypt_iron_elite 12 · chest_gold 3“).
func refresh_pity() -> void:
	var counters := PackedStringArray()
	for rule in _content.pity_rules.rules:
		counters.append("%s %d" % [rule.key, _loot.get_pity().get_misses(rule.key)])
	_section.show_pity(
		_content.dev_config.loot_pity_format.format({"counters": " · ".join(counters)})
	)


func _drop_chest(tier: ChestTier.Tier) -> void:
	_loot.drop_dev_chest(tier, _player.position + DROP_OFFSET)
	refresh_pity()


func _drop_iron() -> void:
	var dev := _content.dev_config
	_loot.drop_dev_items(
		(
			{"raw_ore_iron": dev.dev_iron_ore, "ingot_iron": dev.dev_iron_ingots}
			as Dictionary[String, int]
		),
		_player.position + DROP_OFFSET
	)


func _reset_pity() -> void:
	_loot.get_pity().reset_all()
	refresh_pity()


func _give_banish() -> void:
	_upgrades.extra_banishes += 1


func _toggle_dummy(is_shown: bool) -> void:
	_content.dev_config.show_dummy_dungeon = is_shown


func _simulate() -> void:
	var dev := _content.dev_config
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var totals := LootSimulation.simulate(
		_content,
		_dungeon,
		_tier,
		dev.simulation_kills,
		dev.simulation_elite_share,
		rng,
		_loot.run_modifiers
	)
	print(
		(
			"Beute-Simulation: %s Stufe %d, %d Kills, %d %% Elites"
			% [
				_dungeon.display_name,
				_tier,
				dev.simulation_kills,
				roundi(dev.simulation_elite_share * 100)
			]
		)
	)
	for line in LootSimulation.describe(totals, dev.simulation_kills):
		print(line)
