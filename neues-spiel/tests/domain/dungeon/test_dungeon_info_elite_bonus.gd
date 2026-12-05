extends DungeonInfoTestCase

# PRD_Beute_Fortschrittskette 6 und Regel 12: Die Info-Box nennt den Elite-Bonus der Krypta (Eisen-
# Teaser) bei der Beute, mit Chance, Stufe, Menge und Pech-Ausgleich aus den Configs, auch auf einer
# Stufe, auf der er noch nicht gilt. Der Stufen-Zuschlag der Gegner-Drops gilt dort nicht.

const IRON_LINE: String = (
	"Eisenerz – Elite-Bonus: 3 % je Elite ab Stufe 3, 10 Stück,"
	+ " sicher nach 60 Elites ohne Fund"
)


func test_the_crypt_names_its_iron_teaser_on_every_tier() -> void:
	for tier: int in [1, 3, 12]:
		assert_has(_texts_of(_build(tier), "Beute"), IRON_LINE, "Stufe %d" % tier)


func test_the_tier_bonus_of_the_enemy_drops_does_not_change_it() -> void:
	_dungeon.drop_chance_max_percent = 40.0

	assert_has(_texts_of(_build(5), "Beute"), IRON_LINE)


# Wunsch von Daniel, 05.12.2026: „nach 1 Elite“, aber „nach 60 Elites“.
func test_a_pity_after_one_elite_is_singular() -> void:
	_set_pity_after(1)

	assert_has(
		_texts_of(_build(3), "Beute"),
		"Eisenerz – Elite-Bonus: 3 % je Elite ab Stufe 3, 10 Stück, sicher nach 1 Elite ohne Fund"
	)


func test_a_dungeon_without_extra_loot_names_none() -> void:
	_dungeon.loot = null

	assert_false(_any_contains(_texts_of(_build(), "Beute"), "Elite-Bonus"))
