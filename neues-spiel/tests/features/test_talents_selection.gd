extends UiStateTestCase

# Neu: Talente auswählen (Linksklick), abwählen (Rechtsklick) und zusammen bestätigen; der Baum
# bleibt dabei stehen.

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"


func _with_fireball(kills: int, chosen: Array[int] = [], gold: int = 10) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, chosen)
	}
	var save := SaveData.create_new(game_content).with_ability_mastery(mastery)
	return save.with_meta_progression(save.meta_progression.with_economy(EconomyState.create(gold)))


func _build_screen(is_debug_build: bool = false) -> TalentsScreen:
	var screen := TalentsScreenScene.instantiate() as TalentsScreen
	screen.is_debug_build = is_debug_build
	return add_child_autofree(screen) as TalentsScreen


func _buttons(screen: TalentsScreen) -> Array[MasteryNodeButton]:
	return (screen.get_node("%Glyph") as MasteryGlyph).get_buttons()


func _confirm_button(screen: TalentsScreen) -> Button:
	return screen.get_node("%ConfirmButton") as Button


func test_several_ranks_are_confirmed_together() -> void:
	start_game_with(_with_fireball(3500))
	var screen := _build_screen()

	screen.select_node(0, 0)
	screen.select_node(1, 0)
	screen.select_node(2, 0)
	screen.select_node(3, 0)
	_confirm_button(screen).pressed.emit()

	assert_eq(
		GameState.get_mastery_progress(FIREBALL).chosen_option_indices, [0, 0, 0, 0] as Array[int]
	)
	assert_eq(repository.saved_documents.size(), 1)


func test_a_right_click_deselects_the_node_and_what_hangs_on_it() -> void:
	start_game_with(_with_fireball(1000))
	var screen := _build_screen()
	screen.select_node(0, 0)
	screen.select_node(1, 0)
	var click := InputEventAction.new()
	click.action = &"talent_deselect"
	click.pressed = true

	_buttons(screen)[0]._gui_input(click)

	assert_eq(_buttons(screen)[0].state, MasteryCalc.NodeState.AVAILABLE)
	assert_eq(_buttons(screen)[2].state, MasteryCalc.NodeState.UNREACHABLE)
	assert_true(_confirm_button(screen).disabled, "wieder wie gespeichert")


func test_clicking_a_node_never_resizes_the_tree() -> void:
	start_game_with(_with_fireball(1000))
	var screen := _build_screen()
	screen.size = Vector2(2000.0, 1100.0)
	await wait_process_frames(3)
	var glyph := screen.get_node("%Glyph") as Control
	var rect_before := glyph.get_global_rect()

	for button in _buttons(screen):
		screen.select_node(button.rank_index, button.option_index)
		await wait_process_frames(3)
		assert_eq(glyph.get_global_rect(), rect_before)


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 5: Steckt ein anderer Zauber im Stab, sagt jedes Talent des
# Feuerballs, dass es nicht wirkt.
func test_with_another_spell_in_the_staff_the_talents_say_they_do_not_work() -> void:
	var save := _with_fireball(2000)
	var staff := GridItemEntry.create("staff-1", "novice_staff", 0, 0, 0)
	var rune_sets: Dictionary[String, StaffRuneSet] = {"staff-1": StaffRuneSet.create(&"pulse")}
	save = save.with_active_grid([staff] as Array[GridItemEntry])
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var screen := _build_screen()

	screen.select_node(0, 0)

	var label := screen.get_node("%DetailElementLabel") as Label
	assert_true(label.visible)
	assert_eq(label.text, "Wirkt nicht mit Pulsschlag: nur mit Feuerball im Stab.")


# Ein Baum ohne eigene Fertigkeits-Rune (später z. B. Feuerwelle) bekommt den Hinweis nie.
func test_a_tree_without_a_skill_rune_gets_no_start_spell_hint() -> void:
	start_game_with(SaveFixture.with_staff(_with_fireball(2000), game_content))

	var ui := MasteryUiConfig.new()

	assert_eq(TalentElementHint.describe_other_start_spell(&"firewave", ui), "")
	assert_eq(TalentElementHint.describe_other_start_spell(FIREBALL, ui), "", "Feuerball im Stab")


## Der Hinweis an den Feuerball-Talenten mit Pulsschlag als Hauptzauber und dem Feuerball im
## Bindungsplatz eines Boss-Stabs, mit oder ohne Auslöser-Rune.
func _hint_with_bound_fireball(with_trigger: bool) -> String:
	var save := _with_fireball(2000)
	var staff := GridItemEntry.create("staff-1", "warlock_staff", 0, 0, 0)
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(&"pulse", no_supports).with_bound_skill(FIREBALL)
	if with_trigger:
		rune_set = rune_set.with_trigger(&"trigger_crit", 1)
	var rune_sets: Dictionary[String, StaffRuneSet] = {"staff-1": rune_set}
	save = save.with_active_grid([staff] as Array[GridItemEntry])
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	return TalentElementHint.describe_other_start_spell(FIREBALL, MasteryUiConfig.new())


# Neu (PRD Talentbäume der Zauber 4, Etappe 1): Steckt der Feuerball als gebundener Zauber im
# Boss-Stab (mit Auslöser), wirken seine Talente im Dungeon; der Hinweis entfällt. Ohne Auslöser
# wirkt der gebundene Zauber nicht, der Hinweis bleibt.
func test_a_bound_fireball_with_a_trigger_gets_no_start_spell_hint() -> void:
	assert_eq(_hint_with_bound_fireball(true), "", "mit Auslöser wirken die Talente")
	assert_ne(_hint_with_bound_fireball(false), "", "ohne Auslöser wirkt er nicht")
