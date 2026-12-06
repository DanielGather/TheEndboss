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


func test_a_success_plays_only_the_craft_done_event() -> void:
	# Kein Rezept würfelt mehr eine Qualität (PRD Item-Affixe 5) und die Stationen haben kein Level:
	# Die drei übrigen Ereignisse bleiben nur im Enum.
	CraftingSounds.play_success()

	assert_eq(_voices(SoundEvent.Id.CRAFT_DONE), 1)
	assert_eq(_voices(SoundEvent.Id.CRAFT_QUALITY_HIGH), 0)
	assert_eq(_voices(SoundEvent.Id.CRAFT_MASTERPIECE_ART), 0)
	assert_eq(_voices(SoundEvent.Id.CRAFT_LEVEL_UP), 0)


func test_a_failure_plays_the_deny_event_only() -> void:
	CraftingSounds.play_failure()

	assert_eq(_voices(SoundEvent.Id.UI_DENY), 1)
	assert_eq(_voices(SoundEvent.Id.CRAFT_DONE), 0)
