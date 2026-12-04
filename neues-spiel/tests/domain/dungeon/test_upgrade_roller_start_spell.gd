extends GutTest

# Neu (PRD Kettenblitz 4.1): Karten für den Start-Zauber (`Scope.START_SPELL`) kommen mit jedem
# Start-Zauber, Karten für den Feuerball nur, wenn er der Start-Zauber ist.

var _pool: UpgradePoolConfig = UpgradePoolConfig.new()


func _roll(options: Array[AbilityUpgradeOption], state: RunUpgradeState) -> Array[String]:
	var rng := UpgradeRollFixture.seeded(1)
	return UpgradeRollFixture.ids_of(UpgradeRoller.roll(state, options, _pool, rng))


func _scoped(option_id: String, scope: AbilityUpgradeOption.Scope) -> AbilityUpgradeOption:
	var made := UpgradeRollFixture.option(option_id)
	made.scope = scope
	return made


func test_with_the_fireball_as_start_spell_both_start_spell_and_fireball_cards_come() -> void:
	var options: Array[AbilityUpgradeOption] = [
		_scoped("start_power", AbilityUpgradeOption.Scope.START_SPELL),
		_scoped("fireball_only", AbilityUpgradeOption.Scope.FIREBALL),
	]

	var cards := _roll(options, UpgradeRollFixture.state_for(options))

	assert_true(cards.has("start_power"))
	assert_true(cards.has("fireball_only"))


func test_with_another_start_spell_only_the_start_spell_card_comes() -> void:
	# Der Kettenblitz (PRD Kettenblitz/Pulsschlag, Etappe 3) ist ein anderer Start-Zauber.
	var options: Array[AbilityUpgradeOption] = [
		_scoped("start_power", AbilityUpgradeOption.Scope.START_SPELL),
		_scoped("fireball_only", AbilityUpgradeOption.Scope.FIREBALL),
	]
	var state := RunUpgradeState.new()
	state.configure(
		options, UpgradeRollFixture.tags_of_the_abilities(), DungeonAbility.Id.CHAIN_LIGHTNING
	)

	assert_eq(_roll(options, state), ["start_power"] as Array[String])
