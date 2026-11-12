extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitte 4 und 6): Schaden pro Sekunde und
# maximales Leben der Spielfigur beim Kampfstart, verglichen mit dem Charakter ohne Ausrüstung.
# Schaden/s = Angriff × (1 + Krit-Chance × (Krit-Schaden − 1)) / Abklingzeit in Sekunden.
#
# Grundwerte aus `character_config.tres`: Angriff 1, Krit-Chance 0,05, Krit-Schaden 2,
# Abklingzeit-Verringerung 0, Leben 100; Basis-Abklingzeit des Feuerballs 0,5 s.
# Ohne Ausrüstung: 1 × (1 + 0,05 × 1) / 0,5 = 2,1 Schaden/s.

const FIREBALL_BASE_COOLDOWN_S: float = 0.5

var _character_config: CharacterConfig


func before_all() -> void:
	_character_config = load("res://src/config/character_config.tres") as CharacterConfig


func _final_stats(
	attack_damage: float = 1.0,
	crit_chance: float = 0.05,
	crit_damage: float = 2.0,
	cooldown_reduction: float = 0.0,
	max_hp: float = 100.0
) -> FinalStats:
	var final_stats := FinalStats.new()
	final_stats.attack_damage.total = attack_damage
	final_stats.crit_chance.total = crit_chance
	final_stats.crit_damage.total = crit_damage
	final_stats.cooldown_reduction.total = cooldown_reduction
	final_stats.max_hp.total = max_hp
	return final_stats


func _profile_of(final_stats: FinalStats) -> PlayerCombatProfile:
	return PlayerCombatProfile.from_stats(final_stats, _character_config, FIREBALL_BASE_COOLDOWN_S)


func _range(default_value: float) -> StatRange:
	var stat_range := StatRange.new()
	stat_range.default_value = default_value
	stat_range.max_value = 10.0
	return stat_range


func test_without_equipment_the_ratios_are_one() -> void:
	var profile := _profile_of(_final_stats())

	assert_almost_eq(profile.damage_per_second, 2.1, 0.0001)
	assert_almost_eq(profile.base_damage_per_second, 2.1, 0.0001)
	assert_eq(profile.max_hp, 100.0)
	assert_eq(profile.base_max_hp, 100.0)
	assert_almost_eq(profile.get_damage_ratio(), 1.0, 0.0001)
	assert_almost_eq(profile.get_hp_ratio(), 1.0, 0.0001)


func test_values_below_the_base_values_still_give_ratio_one() -> void:
	var profile := _profile_of(_final_stats(0.5, 0.0, 1.0, 0.0, 80.0))

	assert_eq(profile.get_damage_ratio(), 1.0)
	assert_eq(profile.get_hp_ratio(), 1.0)


func test_double_attack_damage_doubles_the_damage_ratio() -> void:
	var profile := _profile_of(_final_stats(2.0))

	assert_almost_eq(profile.damage_per_second, 4.2, 0.0001)
	assert_almost_eq(profile.get_damage_ratio(), 2.0, 0.0001)


func test_crit_chance_and_crit_damage_count() -> void:
	# 1 × (1 + 1 × (3 − 1)) / 0,5 = 6; 6 / 2,1 = 2,857…
	var profile := _profile_of(_final_stats(1.0, 1.0, 3.0))

	assert_almost_eq(profile.damage_per_second, 6.0, 0.0001)
	assert_almost_eq(profile.get_damage_ratio(), 6.0 / 2.1, 0.0001)


func test_cooldown_reduction_shortens_the_cooldown() -> void:
	# Abklingzeit 0,5 × (1 − 0,5) = 0,25 s: 1,05 / 0,25 = 4,2.
	var profile := _profile_of(_final_stats(1.0, 0.05, 2.0, 0.5))

	assert_almost_eq(profile.damage_per_second, 4.2, 0.0001)


func test_more_life_raises_the_hp_ratio() -> void:
	var profile := _profile_of(_final_stats(1.0, 0.05, 2.0, 0.0, 238.0))

	assert_almost_eq(profile.get_hp_ratio(), 2.38, 0.0001)


func test_the_base_values_come_from_the_character_config() -> void:
	# Grund-Angriff 2 und Grundleben 200: Dieselben Endwerte sind dann der nackte Stand.
	var config := CharacterConfig.new()
	config.attack_damage = _range(2.0)
	config.crit_chance = _range(0.05)
	config.crit_damage = _range(2.0)
	config.cooldown_reduction = _range(0.0)
	config.max_hp = _range(200.0)

	var profile := PlayerCombatProfile.from_stats(
		_final_stats(2.0, 0.05, 2.0, 0.0, 200.0), config, FIREBALL_BASE_COOLDOWN_S
	)

	assert_almost_eq(profile.base_damage_per_second, 4.2, 0.0001)
	assert_eq(profile.base_max_hp, 200.0)
	assert_almost_eq(profile.get_damage_ratio(), 1.0, 0.0001)
	assert_almost_eq(profile.get_hp_ratio(), 1.0, 0.0001)


func test_the_base_cooldown_of_the_fireball_counts() -> void:
	# Basis 1 s: 1,05 Schaden/s.
	var profile := PlayerCombatProfile.from_stats(_final_stats(), _character_config, 1.0)

	assert_almost_eq(profile.damage_per_second, 1.05, 0.0001)


func test_a_profile_can_be_made_from_numbers() -> void:
	var profile := PlayerCombatProfile.create(4.2, 238.0, 2.1, 100.0)

	assert_almost_eq(profile.get_damage_ratio(), 2.0, 0.0001)
	assert_almost_eq(profile.get_hp_ratio(), 2.38, 0.0001)
