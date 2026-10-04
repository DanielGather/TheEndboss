extends GutTest

# Portiert aus SkillBadge.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): Name des
# Skills, "Lvl N" oder "MAX", ein XP-Balken (Anteil am Weg zum nächsten Level) und darunter
# "XP im Level / XP bis zum nächsten Level" (die `skill-xp-detail`-Zeile des Schmelz-Fensters).
#
# Erwartete Zahlen aus der Schmelz-Kurve der Config gerechnet (floor(50 * i^1.4)): 50, 131, 232, ...
# Level 2 beginnt bei 50 XP, Level 3 bei 181 XP. Mit 120 XP auf Level 2 sind 70 von 131 XP
# geschafft.

const SkillBadgeScene = preload("res://src/ui/skill_badge.tscn")

var curve: LevelCurve


func before_all() -> void:
	var game_content := load("res://src/config/game_content.tres") as GameContent
	curve = game_content.get_level_curve(Skills.SkillType.SMELTING)


func _build_badge() -> SkillBadge:
	return add_child_autofree(SkillBadgeScene.instantiate()) as SkillBadge


func _label_text(badge: SkillBadge, node_name: String) -> String:
	return (badge.get_node("%" + node_name) as Label).text


func _bar_value(badge: SkillBadge) -> float:
	var bar := badge.get_node("%ProgressBar").get_node("%Bar") as ProgressBar
	return bar.value / bar.max_value


func test_it_shows_name_level_and_the_xp_into_the_level() -> void:
	var badge := _build_badge()

	badge.show_skill("Schmelze", SkillProgress.create(2, 120), curve)

	assert_eq(_label_text(badge, "NameLabel"), "Schmelze")
	assert_eq(_label_text(badge, "LevelLabel"), "Lvl 2")
	assert_eq(_label_text(badge, "XpDetailLabel"), "70 / 131 XP")


func test_the_bar_shows_the_share_of_the_way_to_the_next_level() -> void:
	var badge := _build_badge()

	badge.show_skill("Schmelze", SkillProgress.create(2, 120), curve)

	assert_almost_eq(_bar_value(badge), 70.0 / 131.0, 0.001)


func test_a_new_character_has_an_empty_bar() -> void:
	var badge := _build_badge()

	badge.show_skill("Schmelze", SkillProgress.create_initial(), curve)

	assert_eq(_label_text(badge, "LevelLabel"), "Lvl 1")
	assert_eq(_label_text(badge, "XpDetailLabel"), "0 / 50 XP")
	assert_eq(_bar_value(badge), 0.0)


func test_exactly_at_a_threshold_the_next_level_starts_empty() -> void:
	var badge := _build_badge()

	badge.show_skill("Schmelze", SkillProgress.create(3, 181), curve)

	assert_eq(_label_text(badge, "XpDetailLabel"), "0 / 232 XP")
	assert_eq(_bar_value(badge), 0.0)


func test_at_the_highest_level_it_says_max_and_the_bar_is_full() -> void:
	var badge := _build_badge()
	var max_level := curve.max_level

	badge.show_skill(
		"Schmelze", SkillProgress.create(max_level, curve.xp_to_reach_level(max_level)), curve
	)

	assert_eq(_label_text(badge, "LevelLabel"), "MAX")
	assert_eq(_label_text(badge, "XpDetailLabel"), "MAX")
	assert_eq(_bar_value(badge), 1.0)


func test_showing_another_state_replaces_the_old_one() -> void:
	var badge := _build_badge()
	badge.show_skill("Schmelze", SkillProgress.create(2, 120), curve)

	badge.show_skill("Schmieden", SkillProgress.create(3, 181), curve)

	assert_eq(_label_text(badge, "NameLabel"), "Schmieden")
	assert_eq(_label_text(badge, "LevelLabel"), "Lvl 3")


func test_the_xp_bar_uses_the_xp_look_of_the_theme() -> void:
	var badge := _build_badge()
	var bar := badge.get_node("%ProgressBar").get_node("%Bar") as ProgressBar

	assert_eq(bar.theme_type_variation, &"XpProgressBar")
