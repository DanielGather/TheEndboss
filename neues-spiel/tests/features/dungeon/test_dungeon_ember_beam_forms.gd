extends DungeonWorldTestCase

# Neu (PRD Talentbäume der Zauber 7.2, Etappe 10 Teil 2): die späten Glutstrahl-Talente auf dem Weg
# durch den `DungeonSpellcaster` (Hitzeschild im Schadensfaktor der Figur, Heilung der
# Wärmequelle) und den `DungeonBoundCaster` (der gebundene Strahl sieht alle Gegner: Prisma). Die
# Rechenregeln prüft test_ember_beam_forms.gd.

const STAFF: String = "staff-beam-forms"
const FRAME_MS: float = 16.0
const WORLD_SIZE: Vector2 = Vector2(3000.0, 3000.0)

var _world: DungeonWorld = null


func before_each() -> void:
	super.before_each()
	without_waves()


## Ein Boss-Stab mit `main` als Hauptzauber und `bound` im Bindungsplatz hinter dem Krit-Auslöser;
## die Glutstrahl-Talente mit `kills` und den gewählten Optionen `chosen`.
func _start_with(main: StringName, bound: StringName, kills: int, chosen: Array[int]) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(main, no_supports).with_bound_skill(bound).with_trigger(
		&"trigger_crit", 1
	)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"ember_beam": AbilityMasteryProgress.create(&"ember_beam", kills, chosen)
	}
	start_game_with(
		(
			save
			. with_meta_progression(
				save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
			)
			. with_ability_mastery(mastery)
		)
	)
	_world = build_world()
	_world.run_frame(FRAME_S)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return game_content.mastery.get_tree(&"ember_beam").ranks[rank_index].options[option_index]


## Hitzeschild und Wärmequelle am Hauptzauber: Nach 330 Bildern (5,3 s) auf einem Ziel ist die
## Hitze voll, die Figur nimmt weniger Schaden und ist um vier Sekunden mit 0,5 % und eine mit
## voller Hitze geheilt.
func test_heat_shield_and_heat_source_reach_the_figure() -> void:
	_start_with(
		AbilityHit.SOURCE_EMBER_BEAM, AbilityHit.SOURCE_FIREBALL, 15000, [0, 0, 0, 0, 0, 0, -1, 1]
	)
	var shield := _option(5, 0).effects[0] as HeatShieldEffect
	var source := _option(7, 1).effects[0] as HeatSourceEffect
	var vitals := _world._vitals
	vitals.hp = vitals.max_hp / 2.0
	var before := vitals.hp
	var figure := _world.get_player().position
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("target", figure + Vector2(100.0, 0.0), 0.0)
	]

	for _frame in 330:
		_world._caster.cast(FRAME_MS, targets, _world._ability_character_stats, vitals, false)

	assert_almost_eq(vitals.damage_taken_factor, 1.0 - shield.percent / 100.0, 0.0001)
	var healed := 4.0 * source.heal_percent + source.full_heat_heal_percent
	assert_almost_eq(vitals.hp - before, vitals.max_hp * healed / 100.0, 0.001)


## Der gebundene Strahl mit Prisma: Er brennt auf dem Gegner, auf den er ausgelöst wurde, und seine
## Nebenstrahlen treffen den Gegner daneben (er sieht alle Gegner, nicht nur sein Ziel).
func test_a_bound_ember_beam_gets_its_prism() -> void:
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_EMBER_BEAM, 3500, [0, 0, 0, 0])
	var bound := _world._caster.get_bound()
	var figure := _world.get_player().position
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("near", figure + Vector2(60.0, 20.0), 10.0),
		TargetCandidate.create("aim", figure + Vector2(150.0, 0.0), 10.0),
	]
	bound.fire(targets[1].position, "aim")
	var hits: Array[AbilityHit] = []
	for _frame in 20:
		bound.cast(FRAME_MS, targets, _world._ability_character_stats)
		hits.append_array(bound.advance(FRAME_MS, targets, WORLD_SIZE, false))

	assert_false(hits.is_empty())
	assert_eq(hits[0].target_id, "aim", "das Ziel des Auslösers, nicht der nächste Gegner")
	var side_hits := hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "near")
	assert_false(side_hits.is_empty())
	assert_true((side_hits[0] as AbilityHit).is_minor_tick)
	assert_eq((side_hits[0] as AbilityHit).source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)
