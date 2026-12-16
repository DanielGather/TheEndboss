extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 8.1 und 8.2): Löst ein Treffer in der echten Welt
# Splittertod oder Thermoschock aus, zeigt die `CardReactionView` der Gegneransicht genau diese
# Reaktion; ohne die Karte zeigt sie nichts.

const OFFSET: Vector2 = Vector2(150.0, 0.0)


func before_each() -> void:
	super.before_each()
	without_waves()


func _choose(world: DungeonWorld, option_id: String) -> void:
	world._apply_chosen_option(world._content.abilities.get_upgrade(option_id))


func _frozen_enemy(world: DungeonWorld, hp: float) -> DungeonEnemy:
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + OFFSET)
	enemy.hp = hp
	var status := StatusParams.create_chill(world._content.status_effects, 1.0)
	enemy.conditions.chill.freeze_now(status, false)
	return enemy


func _strike(world: DungeonWorld, enemy: DungeonEnemy, kind: Element.Kind) -> void:
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = kind
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	world._apply_hits([hit] as Array[AbilityHit])


func test_a_frozen_death_shows_the_shatter_death() -> void:
	var world := build_world()
	_choose(world, "shatter_death")

	_strike(world, _frozen_enemy(world, 1.0), Element.Kind.NONE)

	var view := world._enemies.get_card_reaction_view()
	assert_eq(view.get_shatter_death_count(), 1)
	assert_eq(view.get_thermal_shock_count(), 0)


func test_a_fire_strike_on_a_frozen_enemy_shows_the_thermal_shock() -> void:
	var world := build_world()
	_choose(world, "thermal_shock")

	_strike(world, _frozen_enemy(world, 1000000.0), Element.Kind.FIRE)

	var view := world._enemies.get_card_reaction_view()
	assert_eq(view.get_thermal_shock_count(), 1)
	assert_eq(view.get_shatter_death_count(), 0)


func test_without_the_cards_nothing_shows() -> void:
	var world := build_world()

	_strike(world, _frozen_enemy(world, 1.0), Element.Kind.FIRE)

	var view := world._enemies.get_card_reaction_view()
	assert_eq(view.get_shatter_death_count() + view.get_thermal_shock_count(), 0)
