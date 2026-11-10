extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 2.4): `AudioSettings` klemmt auf 0 bis 1 und wird nur an
# der Serialisierungsgrenze zum Dictionary.


func _defaults() -> AudioSettings:
	return AudioSettings.create(0.8, 0.6, 0.8, 0.7)


func test_create_keeps_valid_values() -> void:
	var settings := AudioSettings.create(0.1, 0.2, 0.3, 0.4, true)

	assert_eq(settings.master, 0.1)
	assert_eq(settings.ambience, 0.2)
	assert_eq(settings.sfx, 0.3)
	assert_eq(settings.ui, 0.4)
	assert_true(settings.is_muted)


func test_create_clamps_to_zero_and_one() -> void:
	var settings := AudioSettings.create(1.5, -0.2, 1.0, 0.0)

	assert_eq(settings.master, 1.0)
	assert_eq(settings.ambience, 0.0)
	assert_eq(settings.sfx, 1.0)
	assert_eq(settings.ui, 0.0)


func test_create_turns_nan_into_zero() -> void:
	assert_eq(AudioSettings.create(NAN, 0.5, 0.5, 0.5).master, 0.0)


func test_get_volume_returns_the_value_of_each_bus() -> void:
	var settings := AudioSettings.create(0.1, 0.2, 0.3, 0.4)

	assert_eq(settings.get_volume(AudioBus.Id.MASTER), 0.1)
	assert_eq(settings.get_volume(AudioBus.Id.AMBIENCE), 0.2)
	assert_eq(settings.get_volume(AudioBus.Id.SFX), 0.3)
	assert_eq(settings.get_volume(AudioBus.Id.UI), 0.4)


func test_with_volume_changes_only_that_bus_and_keeps_the_original() -> void:
	var original := AudioSettings.create(0.1, 0.2, 0.3, 0.4, true)

	var changed := original.with_volume(AudioBus.Id.SFX, 0.9)

	assert_eq(changed.sfx, 0.9)
	assert_eq(changed.master, 0.1)
	assert_eq(changed.ambience, 0.2)
	assert_eq(changed.ui, 0.4)
	assert_true(changed.is_muted)
	assert_eq(original.sfx, 0.3)


func test_with_volume_clamps() -> void:
	assert_eq(_defaults().with_volume(AudioBus.Id.UI, 4.0).ui, 1.0)


func test_with_muted_keeps_the_volumes() -> void:
	var muted := _defaults().with_muted(true)

	assert_true(muted.is_muted)
	assert_eq(muted.master, 0.8)


func test_a_dictionary_round_trip_gives_the_same_settings() -> void:
	var original := AudioSettings.create(0.25, 0.5, 0.75, 1.0, true)

	var restored := AudioSettings.from_dict(original.to_dict(), _defaults())

	assert_eq(restored.master, 0.25)
	assert_eq(restored.ambience, 0.5)
	assert_eq(restored.sfx, 0.75)
	assert_eq(restored.ui, 1.0)
	assert_true(restored.is_muted)


func test_missing_keys_become_the_defaults() -> void:
	var restored := AudioSettings.from_dict({}, _defaults())

	assert_eq(restored.master, 0.8)
	assert_eq(restored.ambience, 0.6)
	assert_eq(restored.sfx, 0.8)
	assert_eq(restored.ui, 0.7)
	assert_false(restored.is_muted)


func test_broken_values_become_the_defaults() -> void:
	var broken_settings: Dictionary = {
		"master": "laut", "ambience": NAN, "sfx": INF, "ui": null, "muted": "ja"
	}

	var restored := AudioSettings.from_dict(broken_settings, _defaults())

	assert_eq(restored.master, 0.8)
	assert_eq(restored.ambience, 0.6)
	assert_eq(restored.sfx, 0.8)
	assert_eq(restored.ui, 0.7)
	assert_false(restored.is_muted)


func test_integers_and_out_of_range_numbers_are_accepted_and_clamped() -> void:
	var restored := AudioSettings.from_dict({"master": 1, "ambience": 7, "sfx": -3}, _defaults())

	assert_eq(restored.master, 1.0)
	assert_eq(restored.ambience, 1.0)
	assert_eq(restored.sfx, 0.0)
