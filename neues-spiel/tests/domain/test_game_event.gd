extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle ist `ResolveEvent` (resolveActions.ts) ein Record mit den Arten
# "gathered", "processed", "level_up" und "processing_stopped". Hier gibt es nur noch `CRAFTED`
# (Ersatz für "processed") und `LEVEL_UP`; "gathered" und "processing_stopped" entfallen mit
# Gathering und Tick. Die Texte sind die der Referenz (smithingCraft.ts).


func test_create_keeps_kind_skill_and_message() -> void:
	var event := GameEvent.create(GameEvent.Kind.LEVEL_UP, Skills.SkillType.SMELTING, "Meldung")

	assert_eq(event.kind, GameEvent.Kind.LEVEL_UP)
	assert_eq(event.skill_type, Skills.SkillType.SMELTING)
	assert_eq(event.message, "Meldung")


func test_a_crafted_event_names_the_item_the_quantity_and_the_xp() -> void:
	var event := GameEvent.crafted(Skills.SkillType.SMITHING, "iron_hat", 1, 30)

	assert_eq(event.kind, GameEvent.Kind.CRAFTED)
	assert_eq(event.skill_type, Skills.SkillType.SMITHING)
	assert_eq(event.message, "+1x iron_hat (+30 XP)")


func test_a_crafted_event_shows_the_whole_output_quantity() -> void:
	var event := GameEvent.crafted(Skills.SkillType.SMELTING, "ingot_copper", 3, 10)

	assert_eq(event.skill_type, Skills.SkillType.SMELTING)
	assert_eq(event.message, "+3x ingot_copper (+10 XP)")


func test_a_level_up_event_names_the_skill_and_the_new_level() -> void:
	var event := GameEvent.level_up(Skills.SkillType.SMITHING, 2)

	assert_eq(event.kind, GameEvent.Kind.LEVEL_UP)
	assert_eq(event.skill_type, Skills.SkillType.SMITHING)
	assert_eq(event.message, "smithing ist jetzt Level 2!")


func test_every_skill_has_a_level_up_text_with_its_lowercase_key() -> void:
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var event := GameEvent.level_up(skill_type, 5)

		assert_eq(
			event.message, "%s ist jetzt Level 5!" % Skills.get_key_name(skill_type).to_lower()
		)


func test_a_level_up_event_can_name_the_newly_unlocked_content() -> void:
	var event := GameEvent.level_up(
		Skills.SkillType.JEWELCRAFTING, 5, ["Kreuz", "Riegel"] as Array[String]
	)

	assert_eq(event.message, "jewelcrafting ist jetzt Level 5! Neu: Kreuz, Riegel")


func test_a_level_up_event_without_unlocked_content_has_no_hint() -> void:
	var event := GameEvent.level_up(Skills.SkillType.JEWELCRAFTING, 5, [] as Array[String])

	assert_eq(event.message, "jewelcrafting ist jetzt Level 5!")
