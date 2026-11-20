extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 10 in der Welt: Ein seltener Drop (hier Eisenerz mit Pech-Ausgleich
# vom Elite-Zusatz) blitzt beim Fallen mit Klang auf, „Eisenerz!“ steht in der Seltenheitsfarbe
# über ihm; nach dem Einsammeln merkt sich der Lauf das Item als selten (für die Beuteliste). Ein
# gewöhnlicher Drop bleibt still. Feuerball aus, keine Wellen, der Test tötet selbst.

const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.RARE_DROP] as Array[SoundEvent.Id])
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _with_elite_bonus(entry: LootEntryDef) -> void:
	var loot := DungeonLootConfig.new()
	loot.elite_bonus_table = LootFixture.table([], [entry])
	dungeon.loot = loot


func _kill_elite(world: DungeonWorld) -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite := EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _hint_texts(world: DungeonWorld) -> Array[String]:
	var texts: Array[String] = []
	for number in world.get_node("%DamageNumbers").get_children():
		texts.append((number.get_node("%Label") as Label).text)
	return texts


func test_a_rare_drop_flashes_with_its_sound_and_is_remembered() -> void:
	var iron := LootFixture.entry("raw_ore_iron", 100.0)
	iron.pity_key = "crypt_iron_elite"
	_with_elite_bonus(iron)
	var world := build_world()

	_kill_elite(world)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RARE_DROP), 1)
	assert_has(_hint_texts(world), "Eisenerz!")
	var drop := world.get_loot().get_item_drops().get_drops()[0]
	play_frames(world, 30)
	world.get_player().place_at(drop.pickup.rest_position)
	play_frames(world, 60)
	assert_eq(
		world.get_loot().get_rare_item_ids(), {"raw_ore_iron": true} as Dictionary[String, bool]
	)


func test_a_common_drop_stays_quiet() -> void:
	_with_elite_bonus(LootFixture.entry("glow_coal", 100.0))
	var world := build_world()

	_kill_elite(world)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RARE_DROP), 0)
	assert_does_not_have(_hint_texts(world), "Glutkohle!")
