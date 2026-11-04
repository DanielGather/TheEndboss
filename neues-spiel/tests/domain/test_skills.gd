extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle ist SkillType ein String-Union mit sechs Skills. Hier gibt es nur
# noch Schmelzen und Schmieden (Umplanung "kein Idle-Spiel", siehe docs/migration/PLAN.md).


func test_there_are_only_the_three_crafting_skills() -> void:
	assert_eq(Skills.SkillType.size(), 3)
	assert_eq(Skills.SkillType.keys(), ["SMELTING", "SMITHING", "JEWELCRAFTING"])


func test_key_name_is_the_enum_name() -> void:
	assert_eq(Skills.get_key_name(Skills.SkillType.SMELTING), "SMELTING")
	assert_eq(Skills.get_key_name(Skills.SkillType.SMITHING), "SMITHING")
