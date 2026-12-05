extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Meisterschaft „Zweiter Atem“ am Start-Zauber
# im Dungeon (`DungeonSpellcaster.on_loot_collected`): Jedes neue Level im Lauf heilt 20 % des
# maximalen Lebens. Die Welt ruft es jedes Bild auf (auch ohne Kugel).

const CHAIN_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const TOLERANCE: float = 0.0001


func _caster(vitals: PlayerVitals) -> DungeonSpellcaster:
	var caster := DungeonSpellcaster.new()
	caster.spell = ChainLightningStartSpell.create(load(CHAIN_PATH) as ChainLightningConfig, 0)
	caster._specialization = vitals.get_rules().get_specialization()
	caster._vitals = vitals
	return caster


func _vitals_with_second_wind() -> PlayerVitals:
	var rule := LifeSpecializationRule.new()
	rule.level_up_heal_percent = 20.0
	var vitals := PlayerVitals.create(
		100.0, null, CharacterRules.create([rule] as Array[PassiveRuleDef])
	)
	vitals.take_damage(50.0)
	return vitals


func test_a_level_up_in_the_run_heals() -> void:
	var vitals := _vitals_with_second_wind()
	var caster := _caster(vitals)
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)

	caster.on_loot_collected(0, run)
	assert_almost_eq(vitals.hp, 50.0, TOLERANCE, "ohne neues Level keine Heilung")
	run.get_leveling().gain_xp(run.get_leveling().get_xp_threshold())
	caster.on_loot_collected(1, run)

	assert_eq(run.get_leveling().get_level(), 2)
	assert_almost_eq(vitals.hp, 70.0, TOLERANCE)
