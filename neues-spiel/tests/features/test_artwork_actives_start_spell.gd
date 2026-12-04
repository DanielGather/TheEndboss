extends GutTest

# Neu (PRD Kettenblitz 4.4, Annahme A7): Glutsprung und Aschenwirbel hängen an Kills und Treffern
# des Start-Zaubers, nicht fest am Feuerball. Ohne Angabe ist der Feuerball der Start-Zauber.

const OTHER_SPELL: StringName = &"chain_lightning"

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/forge_artwork_effect_pool.tres") as ArtworkEffectPool


func _actives(effect_id: String) -> ArtworkActives:
	var grid: Array[GridItemEntry] = [GridItemEntry.create("i0", "copper_gloves", 0, 0, 0)]
	var effects: Dictionary[String, String] = {"i0": effect_id}
	var effect_set := ArtworkEffectSet.from_grid(grid, effects, ArtworkEffectPool.new(), _pool)
	var offense := ArtworkOffense.create(effect_set)
	return add_child_autofree(ArtworkActives.create(effect_set, offense)) as ArtworkActives


func _kill_by(source: StringName) -> Array[EnemyDeath]:
	var death := EnemyDeath.create(Vector2.ZERO, null)
	death.source_ability_id = source
	return [death] as Array[EnemyDeath]


func _hit_by(source: StringName) -> Array[AbilityHit]:
	var hit := AbilityHit.create("hit", 5.0)
	hit.source_ability_id = source
	return [hit] as Array[AbilityHit]


func _vortex_targets() -> Array[TargetCandidate]:
	return (
		[
			TargetCandidate.create("hit", Vector2(300.0, 0.0), 10.0),
			TargetCandidate.create("other", Vector2(400.0, 0.0), 10.0),
		]
		as Array[TargetCandidate]
	)


func test_without_a_setting_the_fireball_is_the_start_spell() -> void:
	assert_eq(_actives("ember_leap").start_spell_source, AbilityHit.SOURCE_FIREBALL)


func test_the_ember_leap_follows_kills_of_the_start_spell() -> void:
	var actives := _actives("ember_leap")
	actives.start_spell_source = OTHER_SPELL
	var targets := (
		[TargetCandidate.create("e", Vector2(100.0, 0.0), 10.0)] as Array[TargetCandidate]
	)

	actives.on_deaths(_kill_by(AbilityHit.SOURCE_FIREBALL))
	assert_eq(
		actives.advance(500.0, Vector2.ZERO, targets, 10.0).size(), 0, "kein Kill des Zaubers"
	)
	actives.on_deaths(_kill_by(OTHER_SPELL))

	assert_eq(actives.advance(500.0, Vector2.ZERO, targets, 10.0).size(), 1)


func test_the_ash_vortex_follows_hits_of_the_start_spell() -> void:
	var actives := _actives("ash_vortex")
	actives.start_spell_source = OTHER_SPELL
	var targets := _vortex_targets()
	actives.advance(0.0, Vector2.ZERO, targets, 10.0)

	actives.on_hits(_hit_by(AbilityHit.SOURCE_FIREBALL))
	assert_eq(actives.advance(100.0, Vector2.ZERO, targets, 10.0).size(), 0, "kein Treffer")
	actives.on_hits(_hit_by(OTHER_SPELL))

	assert_eq(actives.advance(100.0, Vector2.ZERO, targets, 10.0).size(), 1)
