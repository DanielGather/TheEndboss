extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle ist der Skill-Stand `Record<SkillType, { level, xp }>`
# (characterSave.ts). Hier hat jeder Skill ein benanntes Feld in `SkillSet` (wie `StatBlock` für die
# Charakterwerte), damit er weder fehlen noch `null` sein kann (Regel 4).


func test_a_new_character_starts_every_skill_at_level_1_with_0_xp() -> void:
	var skills := SkillSet.create_initial()

	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var progress := skills.get_progress(skill_type)
		assert_eq(progress.level, 1, Skills.get_key_name(skill_type))
		assert_eq(progress.xp, 0, Skills.get_key_name(skill_type))


func test_each_skill_is_found_by_its_type() -> void:
	var skills := SkillSet.create(SkillProgress.create(3, 200), SkillProgress.create(7, 900))

	assert_eq(skills.get_progress(Skills.SkillType.SMELTING).level, 3)
	assert_eq(skills.get_progress(Skills.SkillType.SMELTING).xp, 200)
	assert_eq(skills.get_progress(Skills.SkillType.SMITHING).level, 7)
	assert_eq(skills.get_progress(Skills.SkillType.SMITHING).xp, 900)


func test_replacing_one_skill_keeps_the_other_and_leaves_the_old_set_alone() -> void:
	var skills := SkillSet.create(SkillProgress.create(3, 200), SkillProgress.create(7, 900))

	var replaced := skills.with_progress(Skills.SkillType.SMITHING, SkillProgress.create(8, 1000))

	assert_eq(replaced.get_progress(Skills.SkillType.SMITHING).level, 8)
	assert_eq(replaced.get_progress(Skills.SkillType.SMITHING).xp, 1000)
	assert_eq(replaced.get_progress(Skills.SkillType.SMELTING).level, 3)
	assert_eq(replaced.get_progress(Skills.SkillType.SMELTING).xp, 200)
	assert_eq(skills.get_progress(Skills.SkillType.SMITHING).level, 7)
	assert_eq(skills.get_progress(Skills.SkillType.SMITHING).xp, 900)


func test_replacing_smelting_leaves_smithing_alone() -> void:
	var skills := SkillSet.create_initial()

	var replaced := skills.with_progress(Skills.SkillType.SMELTING, SkillProgress.create(2, 50))

	assert_eq(replaced.get_progress(Skills.SkillType.SMELTING).level, 2)
	assert_eq(replaced.get_progress(Skills.SkillType.SMITHING).level, 1)
	assert_eq(replaced.get_progress(Skills.SkillType.SMITHING).xp, 0)
