extends UiStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Die Waffe des Boss-Kampfs liest beim Einhängen die
# Schlüsselknoten aus dem Spielstand. Echter Inhalt: "Blinkfeuer" macht nach jedem Blink die
# nächsten 2 Schüsse kritisch.

const FireballWeaponScene = preload("res://src/features/boss_arena/fireball_weapon.tscn")


## Alle Knoten vom Start bis zum Schlüsselknoten Blinkfeuer.
func _to_blink_fire() -> PackedStringArray:
	return PassiveTree.build(game_content.passive_tree).path_to(
		PackedStringArray(), "keystone:blinkfeuer"
	)


func _weapon_with(nodes: PackedStringArray) -> FireballWeapon:
	start_game_with(
		SaveFixture.rich_save().with_meta_progression(MetaProgressionState.create(100000, nodes))
	)
	return add_child_autofree(FireballWeaponScene.instantiate()) as FireballWeapon


func test_the_weapon_takes_the_keystone_from_the_save() -> void:
	var weapon := _weapon_with(_to_blink_fire())

	assert_eq(weapon.boost.crit_shots_after_blink, 2)


func test_after_a_blink_the_next_two_fireballs_are_critical() -> void:
	var weapon := _weapon_with(_to_blink_fire())
	var no_crit := FireballCombatStats.create(10.0, 0.0, 2.5, 0.0)

	weapon.launch(Vector2.ZERO, 0.0, no_crit)
	weapon.blink_crits.on_blink()
	for shot in 3:
		weapon.launch(Vector2.ZERO, 0.0, no_crit)

	var rolls: Array[bool] = []
	for projectile in weapon.get_projectiles():
		rolls.append(projectile.flight.damage_roll.is_crit)
	assert_eq(
		rolls, [false, true, true, false] as Array[bool], "vor dem Blink, 2 danach, dann normal"
	)
	# Der Weg zum Schlüsselknoten führt über Knoten mit „Schaden mit Geschossen“; deshalb gegen den
	# Schuss davor gerechnet.
	var plain_damage := weapon.get_projectiles()[0].flight.damage_roll.damage
	assert_almost_eq(
		weapon.get_projectiles()[1].flight.damage_roll.damage,
		plain_damage * 2.5,
		0.0001,
		"Krit-Schaden 250 %"
	)


func test_without_keystones_the_weapon_shoots_as_before() -> void:
	var weapon := _weapon_with(PackedStringArray())

	assert_eq(weapon.boost.projectile_plans.size(), 1)
	assert_eq(weapon.boost.cooldown_multiplier, 1.0)
	assert_eq(weapon.boost.crit_shots_after_blink, 0)
