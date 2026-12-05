extends DungeonWorldTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 9): Im Dungeon erhöht Schmelzpunkt den
# Schaden aller Fähigkeiten auf dasselbe Ziel (+3 % je Treffer), und ein Krit mit Krit-Glut
# verkürzt die Abklingzeit des Feuerballs und der freigeschalteten Fähigkeiten um 150 ms.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _start_with_effect(effect_id: String) -> void:
	var ring := GridItemEntry.create("crafted-0", "copper_ring", 0, 0, 0)
	var entries: Array[GridItemEntry] = [ring]
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid(entries)
	save = save.with_storage_grid([] as Array[GridItemEntry])
	var qualities: Dictionary[String, int] = {"crafted-0": ItemQuality.Tier.ARTWORK}
	var assigned: Dictionary[String, String] = {"crafted-0": effect_id}
	start_game_with(save.with_quality_data(qualities, assigned, save.quality_pity))


func _hit_on(world: DungeonWorld, enemy_id: int, amount: float, is_crit: bool = false) -> void:
	var hits: Array[AbilityHit] = [AbilityHit.create(str(enemy_id), amount, is_crit)]
	world._apply_hits(hits)


func test_without_the_effect_the_damage_stays() -> void:
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0

	_hit_on(world, enemy.id, 100.0)
	_hit_on(world, enemy.id, 100.0)

	assert_almost_eq(enemy.hp, 1000000.0 - 200.0, 0.001)


func test_melting_point_raises_the_damage_on_the_same_enemy() -> void:
	_start_with_effect("melting_point")
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0

	_hit_on(world, enemy.id, 100.0)
	_hit_on(world, enemy.id, 100.0)
	_hit_on(world, enemy.id, 100.0)

	assert_almost_eq(enemy.hp, 1000000.0 - 309.0, 0.001, "100 + 103 + 106")


func test_another_enemy_has_its_own_stacks() -> void:
	_start_with_effect("melting_point")
	var world := build_world()
	var first := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	var second := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	first.hp = 1000000.0
	second.hp = 1000000.0
	_hit_on(world, first.id, 100.0)
	_hit_on(world, first.id, 100.0)

	_hit_on(world, second.id, 100.0)

	assert_almost_eq(second.hp, 1000000.0 - 100.0, 0.001)


func test_a_crit_shortens_the_fireball_cooldown() -> void:
	_start_with_effect("crit_ember")
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0
	world._caster.spell.get_cooldown().start_ms(1000.0)

	_hit_on(world, enemy.id, 100.0, true)

	assert_eq(world._caster.spell.get_cooldown().get_remaining_ms(), 850.0)


# PRD Kettenblitz/Pulsschlag, Etappe 5: Ein Wurf, der viele Gegner auf einmal trifft (Puls, Kette),
# kommt als ein Satz Treffer im selben Bild; Krit-Glut verkürzt dann nur einmal (Sperre
# `internal_cooldown_ms`), nicht je getroffenem Gegner.
func test_crits_of_one_cast_on_many_enemies_shorten_only_once() -> void:
	_start_with_effect("crit_ember")
	var world := build_world()
	var hits: Array[AbilityHit] = []
	for index in 6:
		var enemy := spawn_enemy(world, "skeleton_melee", Vector2(index * 10.0, 0.0))
		enemy.hp = 1000000.0
		hits.append(AbilityHit.create(str(enemy.id), 100.0, true))
	world._caster.spell.get_cooldown().start_ms(1000.0)

	world._apply_hits(hits)

	assert_eq(world._caster.spell.get_cooldown().get_remaining_ms(), 850.0)


func test_a_normal_hit_does_not_shorten_the_cooldown() -> void:
	_start_with_effect("crit_ember")
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0
	world._caster.spell.get_cooldown().start_ms(1000.0)

	_hit_on(world, enemy.id, 100.0)

	assert_eq(world._caster.spell.get_cooldown().get_remaining_ms(), 1000.0)
