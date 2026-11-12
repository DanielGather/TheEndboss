extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitte 4.1 und 4.2): Leben der Ziele wächst
# mit dem Schaden der Spielfigur, Schaden der Mechaniken mit ihrem Leben, jeweils um einen Anteil:
# Wert = Grundwert × (1 + Anteil × (Verhältnis − 1)). Bewusst ohne Rundung (Daniel, 12.11.2026):
# Alle Zahlen bleiben genau.
#
# Profil der Tests: Schaden × 2 (4,2 statt 2,1), Leben × 2,38 (238 statt 100).

var _strong: PlayerCombatProfile = PlayerCombatProfile.create(4.2, 238.0, 2.1, 100.0)
var _naked: PlayerCombatProfile = PlayerCombatProfile.create(2.1, 100.0, 2.1, 100.0)


func test_share_zero_keeps_the_base_values() -> void:
	assert_almost_eq(EncounterScaling.scale_target_hp(8.0, _strong, 0.0), 8.0, 0.0001)
	assert_almost_eq(EncounterScaling.scale_damage(35.0, _strong, 0.0), 35.0, 0.0001)


func test_share_one_multiplies_by_the_full_ratio() -> void:
	assert_almost_eq(EncounterScaling.scale_target_hp(8.0, _strong, 1.0), 16.0, 0.0001)
	assert_almost_eq(EncounterScaling.scale_damage(35.0, _strong, 1.0), 83.3, 0.0001)


func test_share_point_seven_at_ratio_two_gives_one_point_seven() -> void:
	assert_almost_eq(EncounterScaling.scale_target_hp(10.0, _strong, 0.7), 17.0, 0.0001)
	assert_almost_eq(EncounterScaling.scale_target_hp(6.0, _strong, 0.7), 10.2, 0.0001)


func test_target_life_is_not_rounded() -> void:
	# 8 × 1,7 = 13,6, nicht 14.
	assert_almost_eq(EncounterScaling.scale_target_hp(8.0, _strong, 0.7), 13.6, 0.0001)


func test_damage_grows_with_the_hp_ratio_and_is_not_rounded() -> void:
	# 35 × (1 + 0,7 × 1,38) = 35 × 1,966 = 68,81.
	assert_almost_eq(EncounterScaling.scale_damage(35.0, _strong, 0.7), 68.81, 0.0001)


func test_target_life_follows_the_damage_ratio_not_the_hp_ratio() -> void:
	var tough_but_weak := PlayerCombatProfile.create(2.1, 238.0, 2.1, 100.0)

	assert_almost_eq(EncounterScaling.scale_target_hp(8.0, tough_but_weak, 0.7), 8.0, 0.0001)
	assert_almost_eq(EncounterScaling.scale_damage(35.0, tough_but_weak, 0.7), 68.81, 0.0001)


func test_without_equipment_every_value_is_the_base_value() -> void:
	assert_almost_eq(EncounterScaling.scale_target_hp(8.0, _naked, 0.7), 8.0, 0.0001)
	assert_almost_eq(EncounterScaling.scale_damage(35.0, _naked, 0.7), 35.0, 0.0001)
