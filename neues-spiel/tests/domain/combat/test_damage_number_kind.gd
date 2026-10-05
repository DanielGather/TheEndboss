extends GutTest

# Portiert aus damageNumberKind.test.ts (TheIdle, features/combat-boss-minigame/game/), 2 Tests in
# der Reihenfolge der Referenz: Welche Schadenszahl-Art (Stil) ein Feuerball-Treffer im Boss-Kampf
# bekommt. Eine eigene, reine Funktion, damit die Regel "Krit sieht anders aus als ein normaler
# Treffer" ohne Szene testbar bleibt. Die Referenz kennt noch Arten für den Dungeon (`normal`,
# `crit`, `player`, `heal`); sie kommen mit Phase 8 dazu.


func test_it_shows_a_critical_hit_in_the_crit_style() -> void:
	assert_eq(
		DamageNumberKind.for_hit(DamageRoll.create(20.0, true)), DamageNumberKind.Kind.BOSS_CRIT
	)


func test_it_shows_a_normal_hit_in_the_normal_boss_style() -> void:
	assert_eq(
		DamageNumberKind.for_hit(DamageRoll.create(10.0, false)), DamageNumberKind.Kind.BOSS_NORMAL
	)


# Zusatz: Nur das Krit-Merkmal entscheidet, nicht die Höhe des Schadens


func test_the_style_depends_on_the_crit_flag_not_on_the_amount() -> void:
	assert_eq(
		DamageNumberKind.for_hit(DamageRoll.create(9999.0, false)),
		DamageNumberKind.Kind.BOSS_NORMAL
	)
	assert_eq(
		DamageNumberKind.for_hit(DamageRoll.create(0.5, true)), DamageNumberKind.Kind.BOSS_CRIT
	)
