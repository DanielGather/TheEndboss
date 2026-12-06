extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Welche Ereignisse nach dem Herstellen erklingen. Der
# echte `AudioService` bekommt dafür eine Probe-Config (`AudioTestHelper`).

const ALL_EVENTS: Array[SoundEvent.Id] = [
	SoundEvent.Id.CRAFT_DONE,
	SoundEvent.Id.CRAFT_QUALITY_HIGH,
	SoundEvent.Id.CRAFT_MASTERPIECE_ART,
	SoundEvent.Id.CRAFT_LEVEL_UP,
	SoundEvent.Id.UI_DENY,
]


func before_each() -> void:
	AudioTestHelper.install_probe(ALL_EVENTS)


func after_each() -> void:
	AudioTestHelper.restore()


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


func test_a_normal_success_plays_only_the_craft_done_event() -> void:
	CraftingSounds.play_success(ItemQuality.Tier.NORMAL, ItemQuality.Tier.FINE)

	assert_eq(_voices(SoundEvent.Id.CRAFT_DONE), 1)
	assert_eq(_voices(SoundEvent.Id.CRAFT_QUALITY_HIGH), 0)
	assert_eq(_voices(SoundEvent.Id.CRAFT_MASTERPIECE_ART), 0)
	assert_eq(_voices(SoundEvent.Id.CRAFT_LEVEL_UP), 0)


func test_a_good_piece_below_the_flash_tier_is_not_high_quality() -> void:
	CraftingSounds.play_success(ItemQuality.Tier.GOOD, ItemQuality.Tier.FINE)

	assert_eq(_voices(SoundEvent.Id.CRAFT_QUALITY_HIGH), 0)


func test_fine_and_masterwork_play_the_high_quality_event() -> void:
	CraftingSounds.play_success(ItemQuality.Tier.FINE, ItemQuality.Tier.FINE)
	CraftingSounds.play_success(ItemQuality.Tier.MASTERWORK, ItemQuality.Tier.FINE)

	assert_eq(_voices(SoundEvent.Id.CRAFT_QUALITY_HIGH), 2)
	assert_eq(_voices(SoundEvent.Id.CRAFT_MASTERPIECE_ART), 0)


func test_an_artwork_plays_the_artwork_event_instead_of_high_quality() -> void:
	CraftingSounds.play_success(ItemQuality.Tier.ARTWORK, ItemQuality.Tier.FINE)

	assert_eq(_voices(SoundEvent.Id.CRAFT_MASTERPIECE_ART), 1)
	assert_eq(_voices(SoundEvent.Id.CRAFT_QUALITY_HIGH), 0)


func test_no_success_plays_the_level_up_event_any_more() -> void:
	# Die Stationen haben kein Level mehr (Daniel, 06.12.2026); das Ereignis bleibt nur im Enum.
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		CraftingSounds.play_success(tier, ItemQuality.Tier.FINE)

	assert_eq(_voices(SoundEvent.Id.CRAFT_LEVEL_UP), 0)


func test_a_failure_plays_the_deny_event_only() -> void:
	CraftingSounds.play_failure()

	assert_eq(_voices(SoundEvent.Id.UI_DENY), 1)
	assert_eq(_voices(SoundEvent.Id.CRAFT_DONE), 0)
