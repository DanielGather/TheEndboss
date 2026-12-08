extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 11, Etappe A5, Nachtrag): In der echten Welt wird der
# Flammenmantel eines Kettenblitz-Laufs zum Statikfeld: Er trifft, legt keinen Brand, zeigt die
# Blitzfarbe und heißt im Schadensmesser Statikfeld. Ein Feuerball-Lauf bleibt beim Flammenmantel.

const STAFF: String = "staff-forms"
const FRAMES: int = 120


func before_each() -> void:
	super.before_each()
	without_waves()


## Startet mit dem Kettenblitz als Start-Zauber (Fertigkeits-Rune im Stab) ohne Stützrunen.
func _start_with_chain_lightning() -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_CHAIN_LIGHTNING, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


## Wählt den Mantel, stellt einen zähen Gegner hinein und lässt die Welt laufen.
func _run_with_cloak(world: DungeonWorld) -> DungeonEnemy:
	var option := world._content.abilities.get_upgrade("flame_cloak")
	world._apply_chosen_option(option)
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(40, 0))
	enemy.hp = 1000000.0
	play_frames(world, FRAMES)
	return enemy


func _cloak_damage(world: DungeonWorld) -> float:
	var meter := world.get_run().damage_meter
	for row in meter.get_rows(1000.0):
		if row.owner_id == &"flame_cloak":
			return row.total_effective
	return 0.0


func test_a_chain_lightning_run_turns_the_cloak_into_the_static_field() -> void:
	_start_with_chain_lightning()
	var world := build_world()

	var enemy := _run_with_cloak(world)

	var meter := world.get_run().damage_meter
	assert_gt(_cloak_damage(world), 0.0, "das Statikfeld trifft")
	assert_false(enemy.conditions.burn.is_burning(), "Blitz legt keinen Brand")
	assert_eq(meter.get_owner_name(&"flame_cloak", world.damage_meter_config), "Statikfeld")
	var look := world._content.abilities.get_form_variant(Element.Kind.LIGHTNING).look
	var cloak_view := world.get_node("%FlameCloak") as FlameCloakView
	assert_eq(cloak_view.get_fill_color(), Color(look.cloak_color, look.cloak_alpha))


func test_a_fireball_run_keeps_the_flame_cloak() -> void:
	var world := build_world()

	var enemy := _run_with_cloak(world)

	var meter := world.get_run().damage_meter
	assert_gt(_cloak_damage(world), 0.0)
	assert_true(enemy.conditions.burn.is_burning(), "Feuer legt Brand")
	assert_eq(meter.get_owner_name(&"flame_cloak", world.damage_meter_config), "Flammenmantel")
