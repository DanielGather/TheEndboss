extends UiStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Die Waffe des Boss-Kampfs liest beim Einhängen die
# Schlüsselknoten aus dem Spielstand. Echter Inhalt: "Zwillingsflamme" (glut:keystone) gibt einen
# Feuerball mehr, 12° versetzt, mit 60 % Schaden.

const FireballWeaponScene = preload("res://src/features/boss_arena/fireball_weapon.tscn")


func test_the_weapon_takes_the_keystone_from_the_save() -> void:
	var nodes := PackedStringArray(
		["glut:path:0", "glut:path:1", "glut:ring:0", "glut:notable", "glut:keystone"]
	)
	start_game_with(
		SaveFixture.rich_save().with_meta_progression(MetaProgressionState.create(1000, nodes))
	)

	var weapon := add_child_autofree(FireballWeaponScene.instantiate()) as FireballWeapon

	assert_eq(weapon.boost.projectile_plans.size(), 2, "ein Feuerball mehr")
	assert_eq(weapon.boost.projectile_plans[1].damage_multiplier, 0.6)


func test_without_keystones_the_weapon_shoots_as_before() -> void:
	start_game_with(SaveFixture.rich_save())

	var weapon := add_child_autofree(FireballWeaponScene.instantiate()) as FireballWeapon

	assert_eq(weapon.boost.projectile_plans.size(), 1)
	assert_eq(weapon.boost.cooldown_multiplier, 1.0)
