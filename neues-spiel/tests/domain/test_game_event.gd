extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle ist `ResolveEvent` (resolveActions.ts) ein Record mit den Arten
# "gathered", "processed", "level_up" und "processing_stopped". Hier gibt es nur noch `CRAFTED`
# (Ersatz für "processed"); "gathered" und "processing_stopped" entfallen mit Gathering und Tick,
# "level_up" und die XP im Text mit den Stations-Leveln (Daniel, 06.12.2026).


func test_create_keeps_kind_skill_and_message() -> void:
	var event := GameEvent.create(GameEvent.Kind.CRAFTED, Skills.SkillType.SMELTING, "Meldung")

	assert_eq(event.kind, GameEvent.Kind.CRAFTED)
	assert_eq(event.skill_type, Skills.SkillType.SMELTING)
	assert_eq(event.message, "Meldung")


func test_a_crafted_event_names_the_item_and_the_quantity_but_no_xp() -> void:
	var event := GameEvent.crafted(Skills.SkillType.JEWELCRAFTING, "copper_bar_frame", 1)

	assert_eq(event.kind, GameEvent.Kind.CRAFTED)
	assert_eq(event.skill_type, Skills.SkillType.JEWELCRAFTING)
	assert_eq(event.message, "+1x copper_bar_frame")


func test_a_crafted_event_shows_the_whole_output_quantity() -> void:
	var event := GameEvent.crafted(Skills.SkillType.SMELTING, "ingot_copper", 3)

	assert_eq(event.skill_type, Skills.SkillType.SMELTING)
	assert_eq(event.message, "+3x ingot_copper")


func test_there_is_no_level_up_event_any_more() -> void:
	assert_eq(GameEvent.Kind.keys(), ["CRAFTED"])
