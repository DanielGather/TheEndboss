extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.2, Etappe A4): Die Fähigkeitsleiste zeigt den
# Zauberrang des Start-Zaubers als Punkte unter dem Symbol, ab Rang 5 mit Rahmen in der Farbe der
# Entwicklung, ab Rang 10 in der der Vollendung; der Infokasten nennt Rang und nächste Stufe.

const BarScene = preload("res://src/features/dungeon/ui/ability_list_bar.tscn")
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"


func _bar() -> AbilityListBar:
	return add_child_autofree(BarScene.instantiate()) as AbilityListBar


func _info(rank: int) -> AbilityInfo:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		10.0, 500.0, 750.0, 700.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 0.0
	)
	var info := AbilityInfo.from_fireball(stats, AbilityCooldown.new())
	return info.with_spell_rank(rank, load(POOL_PATH) as UpgradePoolConfig)


func test_the_dots_fill_up_to_the_evolution_then_again_up_to_the_completion() -> void:
	var filled: Array[int] = []
	for rank: int in [0, 3, 5, 7, 10, 13]:
		filled.append(_info(rank).get_filled_rank_dots())

	assert_eq(filled, [0, 3, 0, 2, 5, 5] as Array[int])


func test_only_the_start_spell_gets_dots() -> void:
	var bar := _bar()
	var other := AbilityInfo.from_firewave(FirewaveStats.new(), AbilityCooldown.new())

	bar.show_abilities([_info(2), other] as Array[AbilityInfo])

	assert_not_null(bar.get_entries()[0].get_rank_dots())
	assert_eq(bar.get_entries()[0].get_rank_dots().get_filled_count(), 2)
	assert_null(bar.get_entries()[1].get_rank_dots())


func test_the_frame_takes_the_evolution_and_then_the_completion_color() -> void:
	var bar := _bar()
	var config := bar.config

	bar.show_abilities([_info(5)] as Array[AbilityInfo])
	var evolution_frame := bar.get_entries()[0].get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(evolution_frame.border_color, config.rank_evolution_color)

	bar.show_abilities([_info(10)] as Array[AbilityInfo])
	var completion_frame := bar.get_entries()[0].get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(completion_frame.border_color, config.rank_completion_color)


func test_the_tooltip_names_the_rank_and_the_next_step() -> void:
	var config := _bar().config

	assert_eq(
		config.format_spell_rank(_info(3)),
		PackedStringArray(["Zauberrang 3", "Entwicklung ab Rang 5"])
	)
	assert_eq(
		config.format_spell_rank(_info(6)),
		PackedStringArray(["Zauberrang 6", "Vollendung ab Rang 10"])
	)
	assert_eq(config.format_spell_rank(_info(10)), PackedStringArray(["Zauberrang 10"]))
	var other := AbilityInfo.from_firewave(FirewaveStats.new(), AbilityCooldown.new())
	assert_eq(config.format_spell_rank(other), PackedStringArray())
