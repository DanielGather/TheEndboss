extends UiStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Die Waffe des Boss-Kampfs liest beim Einhängen die
# Schlüsselknoten aus dem Spielstand. Echter Inhalt: "Blinkfeuer" (glut:keystone) macht nach jedem
# Blink die nächsten 2 Feuerbälle kritisch.

const FireballWeaponScene = preload("res://src/features/boss_arena/fireball_weapon.tscn")
const GLUT_TO_KEYSTONE: Array[String] = [
	"glut:path:0", "glut:path:1", "glut:ring:0", "glut:notable", "glut:keystone"
]


func _weapon_with(nodes: PackedStringArray) -> FireballWeapon:
	start_game_with(
		SaveFixture.rich_save().with_meta_progression(MetaProgressionState.create(1000, nodes))
	)
	return add_child_autofree(FireballWeaponScene.instantiate()) as FireballWeapon


func test_the_weapon_takes_the_keystone_from_the_save() -> void:
	var weapon := _weapon_with(PackedStringArray(GLUT_TO_KEYSTONE))

	assert_eq(weapon.boost.crit_shots_after_blink, 2)


func test_after_a_blink_the_next_two_fireballs_are_critical() -> void:
	var weapon := _weapon_with(PackedStringArray(GLUT_TO_KEYSTONE))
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
	assert_eq(weapon.get_projectiles()[1].flight.damage_roll.damage, 25.0, "Krit-Schaden 250 %")


func test_without_keystones_the_weapon_shoots_as_before() -> void:
	var weapon := _weapon_with(PackedStringArray())

	assert_eq(weapon.boost.projectile_plans.size(), 1)
	assert_eq(weapon.boost.cooldown_multiplier, 1.0)
	assert_eq(weapon.boost.crit_shots_after_blink, 0)
