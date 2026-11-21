extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 6): das Standardverhalten der
# Funktionen, die ein Boss mit mehreren Zielen überschreibt. Ein Boss, der nichts davon
# überschreibt (Warlock, Deathknight), verhält sich wie vorher: Er ist sein einziges Ziel und sein
# einziger Kontaktkreis, die Figur läuft frei, ein Fehlschuss heilt ihn, ihre Heilung wirkt voll.

const START: Vector2 = Vector2(900.0, 506.5)
const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const WarlockBossScene = preload("res://src/features/boss_arena/warlock_boss.tscn")


func _build_boss() -> MinimalTestBoss:
	var boss := MinimalTestBoss.new()
	add_child_autofree(boss)
	boss.begin(START)
	return boss


func test_the_boss_is_its_only_target() -> void:
	var boss := _build_boss()

	var targets := boss.get_targets()

	assert_eq(targets.size(), 1)
	assert_eq(targets[0].target_id, BossCharacter.BOSS_TARGET_ID)
	assert_eq(targets[0].kind, CombatTarget.Kind.BOSS)
	assert_same(targets[0].hitbox, boss.get_hitbox())


func test_a_defeated_boss_is_no_target() -> void:
	var boss := _build_boss()
	boss.has_been_defeated = true

	assert_eq(boss.get_targets().size(), 0)


func test_a_hidden_boss_is_no_target() -> void:
	var boss := _build_boss()
	boss.is_hidden = true

	assert_eq(boss.get_targets().size(), 0)


func test_damage_on_a_target_goes_to_the_boss() -> void:
	var boss := _build_boss()

	boss.take_damage_on(BossCharacter.BOSS_TARGET_ID, 3.5)

	assert_eq(boss.damage_taken, 3.5)


func test_the_player_moves_freely() -> void:
	assert_null(_build_boss().get_player_constraint())


func test_the_boss_is_its_only_contact_circle() -> void:
	var boss := _build_boss()

	var circles := boss.get_contact_hitboxes()

	assert_eq(circles.size(), 1)
	assert_same(circles[0], boss.get_hitbox())


func test_a_defeated_or_hidden_boss_has_no_contact_circle() -> void:
	var defeated := _build_boss()
	defeated.has_been_defeated = true
	var hidden := _build_boss()
	hidden.is_hidden = true

	assert_eq(defeated.get_contact_hitboxes().size(), 0)
	assert_eq(hidden.get_contact_hitboxes().size(), 0)


func test_a_miss_heals_the_boss() -> void:
	assert_true(_build_boss().heals_on_player_miss())


func test_the_player_profile_changes_nothing() -> void:
	var boss := _build_boss()

	boss.set_player_profile(PlayerCombatProfile.create(4.2, 238.0, 2.1, 100.0))

	assert_eq(boss.get_targets().size(), 1)
	assert_eq(boss.get_player_healing_multiplier(), 1.0)


func test_no_hit_is_deflected() -> void:
	assert_eq(_build_boss().deflect_hit(BossCharacter.BOSS_TARGET_ID, Vector2.ZERO), "")


func test_the_healing_of_the_player_is_full() -> void:
	assert_eq(_build_boss().get_player_healing_multiplier(), 1.0)


func test_the_warlock_keeps_the_standard_behaviour() -> void:
	var boss := WarlockBossScene.instantiate() as WarlockBoss
	boss.gameplay_config = WarlockFixture.build_gameplay_config()
	boss.visual_config = WarlockFixture.build_visual_config()
	add_child_autofree(boss)
	boss.begin(START)

	assert_eq(boss.get_player_healing_multiplier(), 1.0)
	assert_true(boss.heals_on_player_miss())
	assert_null(boss.get_player_constraint())
	assert_eq(boss.get_targets().size(), 1)


func test_the_deathknight_keeps_the_standard_behaviour() -> void:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	add_child_autofree(boss)
	boss.begin(START)

	assert_eq(boss.get_player_healing_multiplier(), 1.0)
	assert_true(boss.heals_on_player_miss())
	assert_null(boss.get_player_constraint())
	assert_eq(boss.get_targets().size(), 1)


func test_a_blink_is_never_caught() -> void:
	# Nur die Fessel des Deathknight hält eine Figur beim Blink fest (Wunsch vom 21.11.2026).
	assert_false(_build_boss().catch_blink())
