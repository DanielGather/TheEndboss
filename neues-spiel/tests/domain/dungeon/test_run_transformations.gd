extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 3): die Buchführung der Wandlungen eines Laufs.


func test_a_choice_and_a_decline_are_both_decided_but_only_the_choice_transforms() -> void:
	var log := RunTransformations.new()
	log.record_choice(UpgradeRollFixture.transformation("wave_t0", "wave"))
	log.decline("meteor")

	assert_true(log.is_transformed("wave"))
	assert_eq(log.get_chosen("wave"), "wave_t0")
	assert_true(log.is_decided("meteor"))
	assert_false(log.is_transformed("meteor"))
	assert_eq(log.get_chosen("meteor"), "")
	assert_false(log.is_decided("cloak"))
