extends DungeonWorldTestCase

# Neu (PRD Kettenblitz 4.1): Die Welt zaubert über den `DungeonSpellcaster`; der Start-Zauber ist
# heute immer der Feuerball, und die Kunstwerke hören auf seine Treffer und Kills.


func test_the_start_spell_of_a_run_is_the_fireball() -> void:
	var world := build_world()

	assert_true(world._caster.spell is FireballStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_FIREBALL)
