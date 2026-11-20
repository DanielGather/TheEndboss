extends GutTest

# PRD_Relikte_Katalog 6 und 12, Etappe 4: Krone des Schwarms (+30 % Spawnrate, EXP und Material +w),
# Verfluchte Münze (+2 Start-Level-ups, Gegner-Leben +w), Gierige Hand (Material +w, max. Leben
# minus 15 %). Faktoren addieren ihre Boni (Krone 30 % + Hand 25 % Material = × 1,55); ohne Relikte
# bleibt alles neutral; der Nachteil steht als eigener Text.

const CATALOG_PATH: String = "res://src/config/relics/relic_catalog.tres"

var _catalog: RelicCatalog


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as RelicCatalog


func _modifiers_of(relic_ids: Array[String], t: float) -> RunModifiers:
	var candidates: Array[ActiveRelic] = []
	for relic_id in relic_ids:
		var relic := _catalog.get_relic(relic_id)
		var rolls := PackedFloat32Array()
		for roll_def in relic.rolls:
			rolls.append(t)
		candidates.append(ActiveRelic.create(relic, rolls, relic_id, true))
	var modifiers := RunModifiers.create_neutral()
	RelicEffectSet.build(candidates).apply_to(modifiers)
	return modifiers


func test_without_relics_every_factor_is_neutral() -> void:
	var modifiers := RunModifiers.create_neutral()

	assert_eq(
		[
			modifiers.spawn_rate_mult,
			modifiers.exp_mult,
			modifiers.loot_amount_mult,
			modifiers.enemy_hp_mult,
			modifiers.max_hp_mult
		],
		[1.0, 1.0, 1.0, 1.0, 1.0]
	)


func test_factors_add_their_bonuses() -> void:
	# Krone mit Wurf 0,5 = +30 %, Gierige Hand mit Wurf 0,5 = +25 %.
	var modifiers := _modifiers_of(["krone_des_schwarms", "gierige_hand"] as Array[String], 0.5)

	assert_almost_eq(modifiers.loot_amount_mult, 1.55, 0.0001)
	assert_almost_eq(modifiers.spawn_rate_mult, 1.3, 0.0001)
	assert_almost_eq(modifiers.exp_mult, 1.3, 0.0001)
	assert_almost_eq(modifiers.max_hp_mult, 0.85, 0.0001)


func test_the_cursed_coin_gives_level_ups_and_tougher_enemies() -> void:
	var best := _modifiers_of(["verfluchte_muenze"] as Array[String], 1.0)

	assert_eq(best.start_level_ups, 2)
	assert_almost_eq(best.enemy_hp_mult, 1.15, 0.0001, "kleiner ist besser: bester Wurf +15 %")
	assert_eq(
		_catalog.get_relic("verfluchte_muenze").describe_drawback(PackedFloat32Array([0.0])),
		"Gegner haben 25 % mehr Leben."
	)


func test_the_enemy_scaling_applies_the_hp_factor() -> void:
	var content := (load("res://src/config/game_content.tres") as GameContent).dungeon
	var crypt := content.dungeons[0]
	var scaling := RunEnemyScaling.create(content.create_resolver(), crypt, content.enemies, 1)
	var enemy_id := content.enemies[0].id
	var normal := scaling.get_multipliers(enemy_id, 0.0).hp

	scaling.hp_mult = 1.2

	assert_almost_eq(scaling.get_multipliers(enemy_id, 0.0).hp, normal * 1.2, 0.0001)
