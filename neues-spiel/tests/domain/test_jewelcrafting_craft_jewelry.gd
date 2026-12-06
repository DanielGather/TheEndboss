extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 6): der Hinweis der Level-up-Meldung auf die
# Rezepte, die das neue Level freischaltet, nach dem Muster von test_jewelcrafting_craft.gd. Seit
# dem Abbau des Schmucks (06.12.2026) stellt der Juwelier nur noch Rahmen her.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(
	inventory: Dictionary[String, int], skills: SkillSet = SkillSet.create_initial()
) -> CraftingState:
	return CraftingState.create(
		skills, SaveFixture.holdings_with(inventory, _game_content), AccountStats.create_empty()
	)


func _plan(recipe_id: String, state: CraftingState) -> Outcome:
	return JewelcraftingCraft.plan_jewelcrafting_craft(state, recipe_id, _game_content)


# Level-up-Hinweis (PRD Juwelier v2, Abschnitt 6): Schaltet ein Level-up Rezepte frei, nennt die
# Meldung sie. Nach der Tabelle in Abschnitt 4 sind das bei Level 3: Doppelfassung und Zickzack.


func test_a_level_up_names_the_recipes_it_unlocks() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(2, 100)
	)
	var state := _state({"ingot_copper": 20}, skills)
	var plan := _plan("craft_copper_wedge_frame", state)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, plan as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.skills.jewelcrafting.level, 3)
	assert_eq(
		result.events[1].message, "jewelcrafting ist jetzt Level 3! Neu: Doppelfassung, Zickzack"
	)


func test_a_level_up_that_unlocks_nothing_has_no_hint() -> void:
	# Level 6 (ab 600 XP) schaltet kein Rezept frei, kein Rahmen braucht es.
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(5, 540)
	)
	var state := _state({"ingot_copper": 20}, skills)
	var plan := _plan("craft_copper_wedge_frame", state)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, plan as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.skills.jewelcrafting.level, 6)
	assert_eq(result.events[1].message, "jewelcrafting ist jetzt Level 6!")
